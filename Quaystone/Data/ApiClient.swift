import Foundation

enum QuaystoneError: Error {
    case network(String)
    case api(status: Int, message: String)
    case unauthorized

    var message: String {
        switch self {
        case .network(let message): return message
        case .api(_, let message): return message
        case .unauthorized: return "Your session has expired. Sign in again."
        }
    }
}

enum SignInStep {
    case signedIn(token: String)
    case needsCode(challenge: String)
}

private let unexpectedReply = "The server sent a reply the app does not understand."

/// Thin wrapper over a decoded JSON object. Numbers may arrive as JSON numbers or numeric strings.
struct JSONObject {
    let raw: [String: Any]

    func object(_ name: String) throws -> JSONObject {
        guard let value = raw[name] as? [String: Any] else {
            throw QuaystoneError.api(status: 0, message: unexpectedReply)
        }
        return JSONObject(raw: value)
    }

    func array(_ name: String) throws -> [JSONObject] {
        guard let values = raw[name] as? [[String: Any]] else {
            throw QuaystoneError.api(status: 0, message: unexpectedReply)
        }
        return values.map(JSONObject.init)
    }

    func optArray(_ name: String) -> [JSONObject] {
        (raw[name] as? [[String: Any]])?.map(JSONObject.init) ?? []
    }

    func int(_ name: String) throws -> Int {
        guard let value = number(name) else {
            throw QuaystoneError.api(status: 0, message: unexpectedReply)
        }
        return Int(value)
    }

    func optInt(_ name: String) -> Int { Int(number(name) ?? 0) }

    func optInt64(_ name: String) -> Int64 { Int64(number(name) ?? 0) }

    func optDouble(_ name: String) -> Double { number(name) ?? 0 }

    func optString(_ name: String, default fallback: String = "") -> String {
        switch raw[name] {
        case let value as String: return value
        case let value as NSNumber: return value.stringValue
        default: return fallback
        }
    }

    func text(_ name: String) -> String? {
        let value = optString(name)
        return value.isEmpty ? nil : value
    }

    func optBool(_ name: String) -> Bool { (raw[name] as? Bool) ?? false }

    private func number(_ name: String) -> Double? {
        switch raw[name] {
        case let value as NSNumber: return value.doubleValue
        case let value as String: return Double(value)
        default: return nil
        }
    }
}

final class ApiClient {

    private struct Reply {
        let status: Int
        let body: JSONObject
        let setCookie: String
    }

    private let session: SessionStore
    private let urlSession: URLSession

    init(session: SessionStore) {
        self.session = session
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 20
        urlSession = URLSession(configuration: configuration)
    }

    func signIn(email: String, password: String) async throws -> SignInStep {
        let reply = try await call("POST", "/api/auth/login", payload: ["email": email, "password": password], authorized: false)
        if reply.body.optBool("mfaRequired") {
            return .needsCode(challenge: reply.body.optString("challenge"))
        }
        return .signedIn(token: try sessionToken(from: reply))
    }

    func verifyCode(challenge: String, code: String) async throws -> String {
        let reply = try await call("POST", "/api/auth/mfa", payload: ["challenge": challenge, "code": code], authorized: false)
        return try sessionToken(from: reply)
    }

    func getProfile() async throws -> UserProfile {
        let data = try await call("GET", "/api/v1/me").body.object("data")
        return UserProfile(
            id: try data.int("id"),
            companyId: data.optInt("companyId"),
            email: data.optString("email"),
            name: data.optString("name"),
            role: data.optString("role")
        )
    }

    func listInvoices(page: Int) async throws -> [InvoiceSummary] {
        let data = try await call("GET", "/api/v1/invoices?page=\(page)").body.array("data")
        return try data.map(invoiceSummary)
    }

    func getInvoice(id: Int) async throws -> InvoiceDetail {
        let data = try await call("GET", "/api/v1/invoices/\(id)").body.object("data")
        let lines = data.optArray("lines").map {
            InvoiceLine(description: $0.optString("description"), quantity: $0.optDouble("quantity"), unitPriceCents: $0.optInt64("unit_price_cents"))
        }
        return InvoiceDetail(
            summary: try invoiceSummary(data),
            subtotalCents: data.optInt64("subtotal_cents"),
            taxCents: data.optInt64("tax_cents"),
            notes: data.text("notes"),
            lines: lines
        )
    }

    func listCustomers() async throws -> [CustomerSummary] {
        let data = try await call("GET", "/api/v1/customers").body.array("data")
        return try data.map { CustomerSummary(id: try $0.int("id"), name: $0.optString("name"), email: $0.text("email")) }
    }

    func getCustomer(id: Int) async throws -> CustomerDetail {
        let data = try await call("GET", "/api/v1/customers/\(id)").body.object("data")
        let invoices = try data.optArray("invoices").map {
            CustomerInvoice(
                id: try $0.int("id"),
                number: $0.optString("number"),
                status: $0.optString("status"),
                totalCents: $0.optInt64("total_cents"),
                currency: $0.optString("currency", default: "USD")
            )
        }
        return CustomerDetail(
            id: try data.int("id"),
            name: data.optString("name"),
            email: data.text("email"),
            address: data.text("address"),
            taxId: data.text("tax_id"),
            invoices: invoices
        )
    }

    private func invoiceSummary(_ json: JSONObject) throws -> InvoiceSummary {
        InvoiceSummary(
            id: try json.int("id"),
            number: json.optString("number"),
            status: json.optString("status"),
            issueDate: json.optString("issue_date"),
            dueDate: json.optString("due_date"),
            totalCents: json.optInt64("total_cents"),
            currency: json.optString("currency", default: "USD"),
            customerId: json.optInt("customer_id")
        )
    }

    private func sessionToken(from reply: Reply) throws -> String {
        var token = ""
        if let start = reply.setCookie.range(of: "\(Self.sessionCookie)=") {
            token = String(reply.setCookie[start.upperBound...].prefix { $0 != ";" && $0 != "," })
        }
        if token.isEmpty {
            throw QuaystoneError.api(status: reply.status, message: "The server did not start a session. Try again.")
        }
        return token
    }

    private func call(_ method: String, _ path: String, payload: [String: String]? = nil, authorized: Bool = true) async throws -> Reply {
        let base = session.baseUrl.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + path) else {
            throw QuaystoneError.network("The server address looks wrong. Check it under Advanced.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Quaystone-iOS/\(AppInfo.versionName)", forHTTPHeaderField: "User-Agent")
        if authorized, let token = session.token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        if let payload {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization.data(withJSONObject: payload)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await urlSession.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw QuaystoneError.network("Can't reach the server at \(session.baseUrl).")
        }
        guard let http = response as? HTTPURLResponse else {
            throw QuaystoneError.network("Can't reach the server at \(session.baseUrl).")
        }

        let status = http.statusCode
        let parsed = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        if parsed == nil && (200...299).contains(status) {
            throw QuaystoneError.api(status: status, message: unexpectedReply)
        }
        let body = JSONObject(raw: parsed ?? [:])
        if status == 401 && authorized {
            throw QuaystoneError.unauthorized
        }
        if status >= 400 {
            let message = body.optString("error").isEmpty ? body.optString("message") : body.optString("error")
            throw QuaystoneError.api(status: status, message: message.isEmpty ? "The server answered with an error (\(status))." : message)
        }
        let setCookie = http.value(forHTTPHeaderField: "Set-Cookie") ?? ""
        return Reply(status: status, body: body, setCookie: setCookie)
    }

    private static let sessionCookie = "qs_session"
}
