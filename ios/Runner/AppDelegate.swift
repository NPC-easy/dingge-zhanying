import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  /// 持有通道引用，避免被释放（M0：shanye/keep_awake，与 Android MainActivity.kt 对称）。
  private var keepAwakeChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // 展示态常亮：isIdleTimerDisabled（对应 Android FLAG_KEEP_SCREEN_ON），零权限。
    // Dart 侧见 lib/core/keep_awake.dart：set(bool) / isSet()。
    let channel = FlutterMethodChannel(
      name: "shanye/keep_awake",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "set":
        let enabled = (call.arguments as? Bool) ?? false
        DispatchQueue.main.async {
          UIApplication.shared.isIdleTimerDisabled = enabled
        }
        result(true)
      case "isSet":
        DispatchQueue.main.async {
          result(UIApplication.shared.isIdleTimerDisabled)
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    keepAwakeChannel = channel
  }
}
