import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let appGroupId = "group.com.example.flutterApplication1.finesse"
  private static let tokenKey = "finesse_auth_token"
  private static let apiBaseKey = "finesse_api_base_url"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    guard let messenger = engineBridge.applicationRegistrar.messenger() else { return }
    let channel = FlutterMethodChannel(
      name: "com.finesse/watch_session",
      binaryMessenger: messenger
    )
    channel.setMethodCallHandler { call, result in
      if call.method == "sync" {
        let args = call.arguments as? [String: Any]
        let token = args?["token"] as? String ?? ""
        let apiBase = args?["apiBase"] as? String ?? ""
        let defaults = UserDefaults(suiteName: AppDelegate.appGroupId)
        defaults?.set(token, forKey: AppDelegate.tokenKey)
        defaults?.set(apiBase, forKey: AppDelegate.apiBaseKey)
        defaults?.synchronize()
        result(nil)
      } else {
        result(FlutterMethodNotImplemented)
      }
    }
  }
}