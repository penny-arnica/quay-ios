import Foundation

final class SessionStore {

    private let defaults = UserDefaults.standard

    var token: String? {
        get { defaults.string(forKey: Key.token) }
        set {
            if let newValue {
                defaults.set(newValue, forKey: Key.token)
            } else {
                defaults.removeObject(forKey: Key.token)
            }
        }
    }

    var email: String {
        get { defaults.string(forKey: Key.email) ?? "" }
        set { defaults.set(newValue, forKey: Key.email) }
    }

    var baseUrl: String {
        get { defaults.string(forKey: Key.baseUrl) ?? AppInfo.defaultBaseUrl }
        set { defaults.set(newValue, forKey: Key.baseUrl) }
    }

    private enum Key {
        static let token = "session_token"
        static let email = "last_email"
        static let baseUrl = "base_url"
    }
}

enum AppInfo {
    static let versionName = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0"

    static let defaultBaseUrl = Bundle.main.object(forInfoDictionaryKey: "QuaystoneDefaultBaseURL") as? String ?? "https://app.quaystone.io"
}
