import SwiftUI
import WebKit

let helpCenterUrl = URL(string: "https://help.quaystone.io/")!

struct HelpRequest: Identifiable {
    let id = UUID()
    let url: URL

    /// Handles quaystone://help?url=... and returns nil for anything else.
    init?(deepLink: URL) {
        guard deepLink.scheme == "quaystone", deepLink.host == "help" else {
            return nil
        }
        let page = URLComponents(url: deepLink, resolvingAgainstBaseURL: false)?
            .queryItems?.first { $0.name == "url" }?.value ?? ""
        url = page.isEmpty ? helpCenterUrl : URL(string: page) ?? helpCenterUrl
    }
}

struct HelpView: View {
    @Environment(\.dismiss) private var dismiss
    let url: URL

    var body: some View {
        NavigationStack {
            HelpWebView(url: url)
                .ignoresSafeArea(edges: .bottom)
                .navigationTitle("Help center")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(Brand.navy, for: .navigationBar)
                .toolbarBackground(.visible, for: .navigationBar)
                .toolbarColorScheme(.dark, for: .navigationBar)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "chevron.left").foregroundStyle(.white)
                        }
                        .accessibilityLabel("Back")
                    }
                }
        }
    }
}

struct HelpWebView: UIViewRepresentable {
    let url: URL

    func makeCoordinator() -> HelpBridge {
        HelpBridge()
    }

    func makeUIView(context: Context) -> WKWebView {
        let controller = WKUserContentController()
        controller.addScriptMessageHandler(context.coordinator, contentWorld: .page, name: HelpBridge.name)
        controller.addUserScript(WKUserScript(source: HelpBridge.script, injectionTime: .atDocumentStart, forMainFrameOnly: false))
        let configuration = WKWebViewConfiguration()
        configuration.userContentController = controller
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.load(URLRequest(url: url))
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: HelpBridge) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: HelpBridge.name, contentWorld: .page)
    }
}
