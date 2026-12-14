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
    if let registrar = registrar(forPlugin: "CozyNativeTabs") {
      registrar.register(
        CozyNativeTabsFactory(messenger: registrar.messenger()), withId: "cozy_health/native_tabs")
      registrar.register(CozySymbolFactory(), withId: "cozy_health/system_symbol")
      let capabilities = FlutterMethodChannel(
        name: "cozy_health/navigation", binaryMessenger: registrar.messenger())
      capabilities.setMethodCallHandler { call, result in
        guard call.method == "supportsNativeTabs" else {
          result(FlutterMethodNotImplemented)
          return
        }
        if #available(iOS 26.0, *) {
          result(UIDevice.current.userInterfaceIdiom == .pad ? "pad" : "phone")
        } else {
          result(nil)
        }
      }
    }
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

private final class CozySymbolFactory: NSObject, FlutterPlatformViewFactory {
  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    CozySymbolView(frame: frame, arguments: args as? [String: Any] ?? [:])
  }
}

private final class CozySymbolView: NSObject, FlutterPlatformView {
  private let imageView: UIImageView

  init(frame: CGRect, arguments: [String: Any]) {
    let size = arguments["size"] as? Double ?? 22
    let name = arguments["name"] as? String ?? "circle"
    let color = arguments["color"] as? Int ?? 0xff000000
    let configuration = UIImage.SymbolConfiguration(pointSize: CGFloat(size), weight: .regular)
    imageView = UIImageView(image: UIImage(systemName: name, withConfiguration: configuration))
    super.init()
    imageView.frame = frame
    imageView.contentMode = .center
    imageView.isUserInteractionEnabled = false
    imageView.isAccessibilityElement = false
    imageView.tintColor = UIColor(
      red: CGFloat((color >> 16) & 255) / 255,
      green: CGFloat((color >> 8) & 255) / 255,
      blue: CGFloat(color & 255) / 255, alpha: CGFloat((color >> 24) & 255) / 255)
  }

  func view() -> UIView { imageView }
}

private final class CozyNativeTabsFactory: NSObject, FlutterPlatformViewFactory {
  private let messenger: FlutterBinaryMessenger

  init(messenger: FlutterBinaryMessenger) {
    self.messenger = messenger
  }

  func createArgsCodec() -> FlutterMessageCodec & NSObjectProtocol {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(
    withFrame frame: CGRect, viewIdentifier viewId: Int64, arguments args: Any?
  ) -> FlutterPlatformView {
    let arguments = args as? [String: Any] ?? [:]
    return CozyNativeTabs(frame: frame, id: viewId, arguments: arguments, messenger: messenger)
  }
}

/// Hosts the platform's tabs only. Flutter keeps a single view and owns the
/// destination content, focus, and route stack throughout tab changes.
private final class CozyNativeTabs: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container = UIView()
  private let material = UIVisualEffectView()
  private let bar = UITabBar()
  private let channel: FlutterMethodChannel
  private let destinations: [Int]
  private var transparencyObserver: NSObjectProtocol?
  private static let labels = ["Home", "Activity", "Provider", "Community", "Settings"]
  private static let symbols = ["house", "chart.bar", "cross.case", "person.2", "gearshape"]
  private static let selectedSymbols = [
    "house.fill", "chart.bar.fill", "cross.case.fill", "person.2.fill", "gearshape.fill"
  ]

  init(frame: CGRect, id: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(
      name: "cozy_health/native_tabs/\(id)", binaryMessenger: messenger)
    destinations = arguments["destinations"] as? [Int] ?? [0, 1, 2, 3, 4]
    super.init()
    container.frame = frame
    material.frame = container.bounds
    material.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    material.layer.cornerRadius = 30
    material.layer.cornerCurve = .continuous
    material.clipsToBounds = true
    material.isUserInteractionEnabled = false
    container.addSubview(material)
    bar.frame = container.bounds
    bar.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    container.addSubview(bar)
    bar.delegate = self
    bar.itemPositioning = .fill
    let appearance = UITabBarAppearance()
    appearance.configureWithTransparentBackground()
    bar.standardAppearance = appearance
    bar.scrollEdgeAppearance = appearance
    bar.items = destinations.compactMap { destination in
      guard Self.labels.indices.contains(destination) else { return nil }
      let symbol = Self.symbols[destination]
      let item = UITabBarItem(
        title: Self.labels[destination], image: UIImage(systemName: symbol),
        selectedImage: UIImage(systemName: Self.selectedSymbols[destination])
          ?? UIImage(systemName: symbol))
      item.tag = destination
      return item
    }
    update(arguments)
    updateMaterial()
    transparencyObserver = NotificationCenter.default.addObserver(
      forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
      object: nil, queue: .main
    ) { [weak self] _ in
      self?.updateMaterial()
    }
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update", let arguments = call.arguments as? [String: Any] else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.update(arguments)
      result(nil)
    }
  }

  func view() -> UIView { container }

  private func updateMaterial() {
    if #available(iOS 26.0, *), !UIAccessibility.isReduceTransparencyEnabled {
      material.backgroundColor = .clear
      material.effect = UIGlassEffect(style: .regular)
    } else {
      material.effect = nil
      material.backgroundColor = .secondarySystemBackground
    }
  }

  private func update(_ arguments: [String: Any]) {
    container.overrideUserInterfaceStyle = (arguments["dark"] as? Bool ?? false) ? .dark : .light
    if let color = arguments["accent"] as? Int {
      bar.tintColor = UIColor(
        red: CGFloat((color >> 16) & 255) / 255,
        green: CGFloat((color >> 8) & 255) / 255,
        blue: CGFloat(color & 255) / 255, alpha: 1)
    }
    let selected = arguments["selected"] as? Int ?? 0
    bar.selectedItem = bar.items?.first(where: { $0.tag == selected }) ?? bar.items?.first
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    channel.invokeMethod("select", arguments: item.tag)
  }

  deinit {
    if let transparencyObserver { NotificationCenter.default.removeObserver(transparencyObserver) }
    channel.setMethodCallHandler(nil)
  }
}
