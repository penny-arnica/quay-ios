import Foundation

struct UserProfile {
    let id: Int
    let companyId: Int
    let email: String
    let name: String
    let role: String
}

struct InvoiceSummary: Identifiable {
    let id: Int
    let number: String
    let status: String
    let issueDate: String
    let dueDate: String
    let totalCents: Int64
    let currency: String
    let customerId: Int
}

struct InvoiceLine {
    let description: String
    let quantity: Double
    let unitPriceCents: Int64
}

struct InvoiceDetail {
    let summary: InvoiceSummary
    let subtotalCents: Int64
    let taxCents: Int64
    let notes: String?
    let lines: [InvoiceLine]
}

struct CustomerSummary: Identifiable {
    let id: Int
    let name: String
    let email: String?
}

struct CustomerInvoice: Identifiable {
    let id: Int
    let number: String
    let status: String
    let totalCents: Int64
    let currency: String
}

struct CustomerDetail {
    let id: Int
    let name: String
    let email: String?
    let address: String?
    let taxId: String?
    let invoices: [CustomerInvoice]
}

enum Load<Value> {
    case loading
    case ready(Value)
    case failed(String)
}

enum Route: Hashable {
    case invoice(Int)
    case customer(Int)
}
