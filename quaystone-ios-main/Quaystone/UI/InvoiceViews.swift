import SwiftUI

struct InvoicesView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        let list = model.invoices
        let names = customerNames(model.customers)
        Group {
            if list.items.isEmpty && list.error != nil {
                ErrorView(message: list.error ?? "", onRetry: model.refreshInvoices)
            } else if list.items.isEmpty && list.page > 0 && !list.loading {
                EmptyState(message: "No invoices yet.")
            } else if list.items.isEmpty {
                LoadingView()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(list.items) { invoice in
                            NavigationLink(value: Route.invoice(invoice.id)) {
                                InvoiceRow(invoice: invoice, customerName: names[invoice.customerId])
                            }
                            .buttonStyle(.plain)
                            ListDivider()
                        }
                        footer(list)
                    }
                }
            }
        }
        .background(Palette.background)
        .task {
            model.ensureInvoices()
            model.loadCustomers()
        }
    }

    @ViewBuilder
    private func footer(_ list: InvoiceList) -> some View {
        VStack {
            if list.loading {
                ProgressView().tint(Palette.secondary)
            } else if let error = list.error {
                Button("\(error) Tap to retry.", action: model.loadMoreInvoices)
            } else if list.hasMore {
                Button("Load more", action: model.loadMoreInvoices)
            }
        }
        .font(.subheadline.weight(.medium))
        .tint(Palette.secondary)
        .frame(maxWidth: .infinity)
        .padding(16)
    }
}

func customerNames(_ customers: Load<[CustomerSummary]>) -> [Int: String] {
    guard case .ready(let value) = customers else {
        return [:]
    }
    return Dictionary(value.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
}

private struct InvoiceRow: View {
    let invoice: InvoiceSummary
    let customerName: String?

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                Text(invoice.number).font(.headline).foregroundStyle(Palette.onSurface)
                Text(customerName ?? "Customer #\(invoice.customerId)")
                    .font(.subheadline)
                    .foregroundStyle(Palette.onSurfaceVariant)
                    .lineLimit(1)
                Text("Due \(formatDate(invoice.dueDate))")
                    .font(.caption)
                    .foregroundStyle(Palette.outline)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 6) {
                Text(formatMoney(invoice.totalCents, invoice.currency)).font(.headline).foregroundStyle(Palette.onSurface)
                StatusChip(status: invoice.status)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

struct InvoiceDetailView: View {
    @EnvironmentObject private var model: AppModel
    let id: Int

    var body: some View {
        AsyncContent(load: { try await model.fetch { try await $0.getInvoice(id: id) } }) { detail in
            InvoiceDetailContent(detail: detail, customerName: customerNames(model.customers)[detail.summary.customerId])
        }
        .background(Palette.background)
        .task { model.loadCustomers() }
    }
}

private struct InvoiceDetailContent: View {
    let detail: InvoiceDetail
    let customerName: String?

    var body: some View {
        let invoice = detail.summary
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(invoice.number).font(.title2).foregroundStyle(Palette.onSurface)
                        Spacer()
                        StatusChip(status: invoice.status)
                    }
                    NavigationLink(value: Route.customer(invoice.customerId)) {
                        Text(customerName ?? "Customer #\(invoice.customerId)")
                            .font(.headline)
                            .foregroundStyle(Palette.secondary)
                    }
                    Text(formatMoney(invoice.totalCents, invoice.currency))
                        .font(.largeTitle)
                        .foregroundStyle(Palette.onSurface)
                }
                .padding(16)
                ListDivider()
                DetailRow(label: "Issued", value: formatDate(invoice.issueDate))
                DetailRow(label: "Due", value: formatDate(invoice.dueDate))
                SectionLabel(text: "Lines")
                ForEach(Array(detail.lines.enumerated()), id: \.offset) { _, line in
                    InvoiceLineRow(line: line, currency: invoice.currency)
                }
                ListDivider()
                AmountRow(label: "Subtotal", amount: formatMoney(detail.subtotalCents, invoice.currency))
                AmountRow(label: "Tax", amount: formatMoney(detail.taxCents, invoice.currency))
                AmountRow(label: "Total", amount: formatMoney(invoice.totalCents, invoice.currency), emphasized: true)
                if let notes = detail.notes, !notes.trimmingCharacters(in: .whitespaces).isEmpty {
                    SectionLabel(text: "Notes")
                    Text(notes)
                        .font(.subheadline)
                        .foregroundStyle(Palette.onSurface)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 4)
                }
                Spacer().frame(height: 24)
            }
        }
    }
}

private struct InvoiceLineRow: View {
    let line: InvoiceLine
    let currency: String

    var body: some View {
        let quantity = line.quantity.truncatingRemainder(dividingBy: 1) == 0 ? String(Int64(line.quantity)) : String(line.quantity)
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(line.description).font(.body).foregroundStyle(Palette.onSurface)
                Text("\(quantity) x \(formatMoney(line.unitPriceCents, currency))")
                    .font(.caption)
                    .foregroundStyle(Palette.onSurfaceVariant)
            }
            Spacer(minLength: 12)
            Text(formatMoney(Int64((line.quantity * Double(line.unitPriceCents)).rounded()), currency))
                .font(.body)
                .foregroundStyle(Palette.onSurface)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
}
