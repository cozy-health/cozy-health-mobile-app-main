import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var captureChannel: FlutterMethodChannel?
  private var captureObserver: NSObjectProtocol?
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    registrar(forPlugin: "CozyTabBarSurface")?.register(
      CozyTabBarSurfaceFactory(), withId: "cozy_health/tab_bar_surface")
    UNUserNotificationCenter.current().delegate = self
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "cozy_health/screen_capture", binaryMessenger: controller.binaryMessenger)
      captureChannel = channel
      channel.setMethodCallHandler { call, result in
        if call.method == "setProtected" {
          // Screenshot protection disabled app-wide.
          // result(self?.window?.screen.isCaptured ?? UIScreen.main.isCaptured)
          result(false)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      /* Screenshot capture monitoring disabled app-wide.
      captureObserver = NotificationCenter.default.addObserver(
        forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
      ) { [weak self] _ in
        let captured = self?.window?.screen.isCaptured ?? UIScreen.main.isCaptured
        self?.captureChannel?.invokeMethod("captureChanged", arguments: captured)
      }
      */
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  deinit {
    if let observer = captureObserver { NotificationCenter.default.removeObserver(observer) }
  }
}

private final class CozyTabBarSurfaceFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    let dark = (args as? [String: Any])?["dark"] as? Bool ?? false
    return CozyTabBarSurface(frame: frame, dark: dark)
  }
}

private final class CozyTabBarSurface: NSObject, FlutterPlatformView {
  private let surface = UIVisualEffectView()
  private var observer: NSObjectProtocol?

  init(frame: CGRect, dark: Bool) {
    super.init()
    surface.frame = frame
    surface.overrideUserInterfaceStyle = dark ? .dark : .light
    surface.isUserInteractionEnabled = false
    updateMaterial()
    observer = NotificationCenter.default.addObserver(
      forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      object: nil, queue: .main
    ) { [weak self] _ in
      self?.updateMaterial()
    }
  }

  func view() -> UIView { surface }

  private func updateMaterial() {
    surface.effect = nil
    if #available(iOS 26.0, *), !UIAccessibility.isReduceTransparencyEnabled {
      surface.effect = UIGlassEffect(style: .regular)
    }
  }

  deinit {
    if let observer { NotificationCenter.default.removeObserver(observer) }
  }
}
