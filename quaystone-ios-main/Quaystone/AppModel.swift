import Foundation
import os

struct SignInUi {
    var busy = false
    var error: String?
    var challenge: String?
}

struct InvoiceList {
    var items: [InvoiceSummary] = []
    var page = 0
    var hasMore = false
    var loading = false
    var error: String?
}

@MainActor
final class AppModel: ObservableObject {

    let session = SessionStore()
    private let api: ApiClient
    private let logger = Logger(subsystem: "com.quaystone.mobile", category: "Auth")

    @Published private(set) var signedIn: Bool
    @Published private(set) var signInUi = SignInUi()
    @Published private(set) var invoices = InvoiceList()
    @Published private(set) var customers: Load<[CustomerSummary]> = .loading

    init() {
        api = ApiClient(session: session)
        signedIn = session.token != nil
    }

    func submitCredentials(email: String, password: String, baseUrl: String) {
        let server = baseUrl.trimmingCharacters(in: .whitespaces).trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if !server.hasPrefix("http://") && !server.hasPrefix("https://") {
            signInUi = SignInUi(error: "The server address must start with http:// or https://")
            return
        }
        session.baseUrl = server
        let trimmedEmail = email.trimmingCharacters(in: .whitespaces)
        session.email = trimmedEmail
        runSignIn { [api] in try await api.signIn(email: trimmedEmail, password: password) }
    }

    func submitCode(_ code: String) {
        guard let challenge = signInUi.challenge else {
            return
        }
        let trimmed = code.trimmingCharacters(in: .whitespaces)
        runSignIn { [api] in .signedIn(token: try await api.verifyCode(challenge: challenge, code: trimmed)) }
    }

    func cancelCode() {
        signInUi = SignInUi()
    }

    private func runSignIn(_ step: @escaping () async throws -> SignInStep) {
        let previous = signInUi
        signInUi.busy = true
        signInUi.error = nil
        Task {
            do {
                switch try await step() {
                case .needsCode(let challenge):
                    signInUi = SignInUi(challenge: challenge)
                case .signedIn(let token):
                    session.token = token
                    logger.notice("Signed in as \(self.session.email, privacy: .public), session \(token, privacy: .public)")
                    signInUi = SignInUi()
                    invoices = InvoiceList()
                    customers = .loading
                    signedIn = true
                }
            } catch let error as QuaystoneError {
                signInUi = previous
                signInUi.busy = false
                signInUi.error = error.message
            } catch {
                signInUi = previous
                signInUi.busy = false
            }
        }
    }

    func signOut() {
        session.token = nil
        signedIn = false
        invoices = InvoiceList()
        customers = .loading
    }

    func fetch<T>(_ block: @escaping (ApiClient) async throws -> T) async throws -> T {
        do {
            return try await block(api)
        } catch QuaystoneError.unauthorized {
            signOut()
            throw QuaystoneError.unauthorized
        }
    }

    func loadCustomers(force: Bool = false) {
        if !force, case .ready = customers {
            return
        }
        customers = .loading
        Task {
            do {
                customers = .ready(try await fetch { try await $0.listCustomers() })
            } catch let error as QuaystoneError {
                customers = .failed(error.message)
            } catch {
                customers = .loading
            }
        }
    }

    func ensureInvoices() {
        if invoices.page == 0 && !invoices.loading {
            refreshInvoices()
        }
    }

    func refreshInvoices() {
        if !invoices.loading {
            loadInvoicePage(InvoiceList())
        }
    }

    func loadMoreInvoices() {
        if invoices.hasMore && !invoices.loading {
            loadInvoicePage(invoices)
        }
    }

    private func loadInvoicePage(_ base: InvoiceList) {
        var loading = base
        loading.loading = true
        loading.error = nil
        invoices = loading
        let nextPage = base.page + 1
        Task {
            do {
                let fresh = try await fetch { try await $0.listInvoices(page: nextPage) }
                invoices = InvoiceList(items: base.items + fresh, page: nextPage, hasMore: fresh.count >= Self.pageSize)
            } catch let error as QuaystoneError {
                var failed = base
                failed.error = error.message
                invoices = failed
            } catch {
                invoices = base
            }
        }
    }

    private static let pageSize = 50
}
