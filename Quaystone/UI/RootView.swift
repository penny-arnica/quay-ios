import SwiftUI

struct RootView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        if model.signedIn {
            HomeView()
        } else {
            SignInView()
        }
    }
}

private struct HomeView: View {
    @EnvironmentObject private var model: AppModel

    var body: some View {
        TabView {
            tab("Invoices", systemImage: "list.bullet", refresh: {
                model.refreshInvoices()
                model.loadCustomers(force: true)
            }) { InvoicesView() }
            tab("Customers", systemImage: "person.2", refresh: { model.loadCustomers(force: true) }) { CustomersView() }
            tab("Profile", systemImage: "person.crop.circle", refresh: nil) { ProfileView() }
        }
        .tint(Palette.secondary)
    }

    private func tab<Content: View>(_ title: String, systemImage: String, refresh: (() -> Void)?, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack {
            content()
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Brand.navy, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(.dark, for: .navigationBar)
                .toolbar {
                    if let refresh {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(action: refresh) {
                                Image(systemName: "arrow.clockwise").foregroundStyle(.white)
                            }
                            .accessibilityLabel("Refresh")
                        }
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    Group {
                        switch route {
                        case .invoice(let id): InvoiceDetailView(id: id).navigationTitle("Invoice")
                        case .customer(let id): CustomerDetailView(id: id).navigationTitle("Customer")
                        }
                    }
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbarBackground(Brand.navy, for: .navigationBar)
                    .toolbarBackground(.visible, for: .navigationBar)
                    .toolbarColorScheme(.dark, for: .navigationBar)
                }
        }
        .tabItem { Label(title, systemImage: systemImage) }
    }
}
