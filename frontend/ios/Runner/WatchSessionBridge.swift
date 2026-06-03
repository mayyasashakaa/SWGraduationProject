import Flutter
import Foundation
import WatchConnectivity

private enum WatchSharedKeys {
    static let appGroupId = "group.com.example.flutterApplication1.finesse"
    static let tokenKey = "finesse_auth_token"
    static let apiBaseKey = "finesse_api_base_url"
}

final class WatchSessionBridge: NSObject, FlutterPlugin, WCSessionDelegate {
    private static let channelName = "com.finesse/watch_session"

    static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: channelName,
            binaryMessenger: registrar.messenger()
        )
        let instance = WatchSessionBridge()
        registrar.addMethodCallDelegate(instance, channel: channel)
        if WCSession.isSupported() {
            let session = WCSession.default
            session.delegate = instance
            session.activate()
        }
    }

    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "sync":
            guard let args = call.arguments as? [String: Any] else {
                result(FlutterError(code: "bad_args", message: nil, details: nil))
                return
            }
            let token = (args["token"] as? String) ?? ""
            let apiBase = (args["apiBase"] as? String) ?? ""
            persistSession(token: token, apiBase: apiBase)
            result(nil)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func persistSession(token: String, apiBase: String) {
        let defaults = UserDefaults(suiteName: WatchSharedKeys.appGroupId)
        defaults?.set(token, forKey: WatchSharedKeys.tokenKey)
        defaults?.set(apiBase, forKey: WatchSharedKeys.apiBaseKey)

        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        let payload: [String: Any] = [
            WatchSharedKeys.tokenKey: token,
            WatchSharedKeys.apiBaseKey: apiBase,
        ]
        try? session.updateApplicationContext(payload)
        if session.isReachable {
            session.sendMessage(payload, replyHandler: nil, errorHandler: nil)
        }
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
