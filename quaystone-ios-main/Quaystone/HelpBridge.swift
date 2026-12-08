import Foundation
import WebKit

final class HelpBridge: NSObject, WKScriptMessageHandlerWithReply {

    static let name = "QuaystoneApp"

    static let script = """
    window.QuaystoneApp = {
      getSessionToken: function () { return window.webkit.messageHandlers.QuaystoneApp.postMessage({ method: "getSessionToken" }); },
      getAppVersion: function () { return window.webkit.messageHandlers.QuaystoneApp.postMessage({ method: "getAppVersion" }); },
      getLocale: function () { return window.webkit.messageHandlers.QuaystoneApp.postMessage({ method: "getLocale" }); }
    };
    """

    private let session = SessionStore()

    func userContentController(
        _ userContentController: WKUserContentController,
        didReceive message: WKScriptMessage,
        replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void
    ) {
        let method = (message.body as? [String: Any])?["method"] as? String ?? message.body as? String
        switch method {
        case "getSessionToken": replyHandler(session.token ?? "", nil)
        case "getAppVersion": replyHandler(AppInfo.versionName, nil)
        case "getLocale": replyHandler(Locale.current.identifier(.bcp47), nil)
        default: replyHandler(nil, "Unknown method")
        }
    }
}
