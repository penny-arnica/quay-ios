import SwiftUI
import UIKit

@main
struct QuaystoneApp: App {
    @StateObject private var model = AppModel()
    @State private var help: HelpRequest?

    init() {
        UINavigationBar.appearance().tintColor = .white
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .tint(Palette.secondary)
                .fullScreenCover(item: $help) { request in
                    HelpView(url: request.url).id(request.id)
                }
                .onOpenURL { url in
                    if let request = HelpRequest(deepLink: url) {
                        help = request
                    }
                }
        }
    }
}
