import SwiftUI

struct CustomersView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        Group {
            switch model.customers {
            case .loading:
                LoadingView()
            case .failed(let message):
                ErrorView(message: message) { model.loadCustomers(force: true) }
            case .ready(let customers):
                if customers.isEmpty {
                    EmptyState(message: "No customers yet.")
                } else {
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            ForEach(customers) { customer in
                                NavigationLink(value: Route.customer(customer.id)) {
                                    CustomerRow(customer: customer)
                                }
                                .buttonStyle(.plain)
                                ListDivider()
                            }
                        }
                    }
                }
            }
        }
        .background(Palette.background)
        .task { model.loadCustomers() }
    }
}

private struct CustomerRow: View {
    let customer: CustomerSummary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(customer.name).font(.headline).foregroundStyle(Palette.onSurface)
            if let email = customer.email, !email.isEmpty {
                Text(email).font(.subheadline).foregroundStyle(Palette.onSurfaceVariant)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

struct CustomerDetailView: View {
    @EnvironmentObject private var model: AppModel
    let id: Int

    var body: some View {
        AsyncContent(load: { try await model.fetch { try await $0.getCustomer(id: id) } }) { customer in
            CustomerDetailContent(customer: customer)
        }
        .background(Palette.background)
    }
}

private struct CustomerDetailContent: View {
    let customer: CustomerDetail

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(customer.name)
                    .font(.title2)
                    .foregroundStyle(Palette.onSurface)
                    .padding(16)
                ListDivider()
                DetailRow(label: "Email", value: customer.email)
                DetailRow(label: "Address", value: customer.address)
                DetailRow(label: "Tax ID", value: customer.taxId)
                SectionLabel(text: "Invoices")
                if customer.invoices.isEmpty {
                    Text("No invoices for this customer.")
                        .font(.subheadline)
                        .foregroundStyle(Palette.onSurfaceVariant)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                }
                ForEach(customer.invoices) { invoice in
                    NavigationLink(value: Route.invoice(invoice.id)) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(invoice.number).font(.headline).foregroundStyle(Palette.onSurface)
                                StatusChip(status: invoice.status)
                            }
                            Spacer()
                            Text(formatMoney(invoice.totalCents, invoice.currency)).font(.headline).foregroundStyle(Palette.onSurface)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    ListDivider()
                }
                Spacer().frame(height: 24)
            }
        }
    }
}
