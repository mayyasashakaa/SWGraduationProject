import Foundation

enum WatchSharedConfig {
    static let appGroupId = "group.com.example.flutterApplication1.finesse"
    static let tokenKey = "finesse_auth_token"
    static let apiBaseKey = "finesse_api_base_url"

    static var defaults: UserDefaults? {
        UserDefaults(suiteName: appGroupId)
    }

    static var authToken: String {
        defaults?.string(forKey: tokenKey) ?? ""
    }

    static var apiBaseURL: String {
        let stored = defaults?.string(forKey: apiBaseKey) ?? ""
        if !stored.isEmpty { return stored }
        return "http://127.0.0.1:5000"
    }
}
