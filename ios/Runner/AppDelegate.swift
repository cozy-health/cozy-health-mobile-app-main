import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var captureChannel: FlutterMethodChannel?
  private var captureObserver: NSObjectProtocol?
  // Ordinary iPhones stay upright. Only iPad and the iPhone Duo, whose screens
  // are at least 450 points on the short side, may rotate.
  override func application(
    _ application: UIApplication,
    supportedInterfaceOrientationsFor window: UIWindow?
  ) -> UIInterfaceOrientationMask {
    let screen = (window?.windowScene?.screen ?? UIScreen.main).bounds
    if UIDevice.current.userInterfaceIdiom == .pad || min(screen.width, screen.height) >= 450 {
      return .all
    }
    return .portrait
  }

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "CozyNativeTabs") {
      registrar.register(
        CozyNativeTabsFactory(messenger: registrar.messenger()), withId: "cozy_health/native_tabs")
      registrar.register(CozySymbolFactory(), withId: "cozy_health/system_symbol")
      if #available(iOS 26.0, *) {
        registrar.register(
          CozyGlassShortcutFactory(messenger: registrar.messenger()),
          withId: "cozy_health/glass_shortcut")
      }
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

@available(iOS 26.0, *)
private final class CozyGlassShortcutFactory: NSObject, FlutterPlatformViewFactory {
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
    CozyGlassShortcutView(
      frame: frame, id: viewId, arguments: args as? [String: Any] ?? [:], messenger: messenger)
  }
}

@available(iOS 26.0, *)
private final class CozyGlassShortcutView: NSObject, FlutterPlatformView {
  private let button: UIButton
  private let channel: FlutterMethodChannel

  init(frame: CGRect, id: Int64, arguments: [String: Any], messenger: FlutterBinaryMessenger) {
    let events = FlutterMethodChannel(
      name: "cozy_health/glass_shortcut/\(id)", binaryMessenger: messenger)
    channel = events
    let label = arguments["label"] as? String ?? "Actions"
    let secondaryLabel = arguments["secondaryLabel"] as? String
    var configuration = UIButton.Configuration.glass()
    configuration.image = UIImage(systemName: arguments["symbol"] as? String ?? "square.grid.2x2")
    configuration.cornerStyle = .capsule
    button = UIButton(configuration: configuration, primaryAction: UIAction { _ in
      events.invokeMethod("activate", arguments: nil)
    })
    super.init()
    button.frame = frame
    button.accessibilityLabel = label
    button.overrideUserInterfaceStyle = (arguments["dark"] as? Bool ?? false) ? .dark : .light
    if let secondaryLabel {
      button.addGestureRecognizer(
        UILongPressGestureRecognizer(target: self, action: #selector(secondaryAction(_:))))
      button.accessibilityCustomActions = [
        UIAccessibilityCustomAction(name: secondaryLabel) { _ in
          events.invokeMethod("secondary", arguments: nil)
          return true
        }
      ]
    }
  }

  func view() -> UIView { button }

  @objc private func secondaryAction(_ gesture: UILongPressGestureRecognizer) {
    if gesture.state == .began {
      channel.invokeMethod("secondary", arguments: nil)
    }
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

private final class CozyTabContainer: UIView {
  var boundsDidChange: (() -> Void)?
  private var previousSize: CGSize = .zero

  override func layoutSubviews() {
    super.layoutSubviews()
    guard bounds.size != previousSize else { return }
    previousSize = bounds.size
    boundsDidChange?()
  }
}

/// Hosts the platform's tabs only. Flutter keeps a single view and owns the
/// destination content, focus, and route stack throughout tab changes.
private final class CozyNativeTabs: NSObject, FlutterPlatformView, UITabBarDelegate {
  private let container = CozyTabContainer()
  private let material = UIVisualEffectView()
  private let selection = UIView()
  private let bar = UITabBar()
  private let channel: FlutterMethodChannel
  private let destinations: [Int]
  private var transparencyObserver: NSObjectProtocol?
  private var reducedTransparency: Bool?
  private static let labels = ["Home", "Activity", "Provider", "Community", "Journal"]
  private static let symbols = ["house", "chart.bar", "cross.case", "person.2", "book"]
  private static let selectedSymbols = [
    "house.fill", "chart.bar.fill", "cross.case.fill", "person.2.fill", "book.fill"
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
    selection.layer.cornerCurve = .continuous
    selection.isUserInteractionEnabled = false
    container.addSubview(selection)
    bar.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(bar)
    NSLayoutConstraint.activate([
      bar.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4),
      bar.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -4),
      bar.topAnchor.constraint(equalTo: container.topAnchor),
      bar.bottomAnchor.constraint(equalTo: container.bottomAnchor)
    ])
    bar.delegate = self
    bar.itemPositioning = .fill
    let appearance = UITabBarAppearance()
    appearance.configureWithTransparentBackground()
    bar.standardAppearance = appearance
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
    container.layoutIfNeeded()
    update(arguments)
    container.boundsDidChange = { [weak self] in self?.placeSelection(animated: false) }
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
    let reduce = UIAccessibility.isReduceTransparencyEnabled
    // The native effect already draws a capsule. Let its edge render without
    // a second clipping mask over the Home dock.
    let usesSystemCapsule = !reduce
      && UIDevice.current.userInterfaceIdiom == .phone
      && bar.selectedItem?.tag == 0
    material.layer.cornerRadius = usesSystemCapsule ? 0 : 30
    material.clipsToBounds = !usesSystemCapsule
    if reducedTransparency != reduce {
      reducedTransparency = reduce
      if #available(iOS 26.0, *), !reduce {
        material.backgroundColor = .clear
        material.effect = UIGlassEffect(style: .regular)
      } else {
        material.effect = nil
        material.backgroundColor = .secondarySystemBackground
      }
    }
    let dark = container.overrideUserInterfaceStyle == .dark
    selection.backgroundColor = (dark ? UIColor.white : UIColor.black)
      .withAlphaComponent(reduce ? 0.18 : 0.10)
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
    let previous = bar.selectedItem?.tag
    bar.selectedItem = bar.items?.first(where: { $0.tag == selected }) ?? bar.items?.first
    updateMaterial()
    placeSelection(animated: previous != nil && previous != bar.selectedItem?.tag)
  }

  func tabBar(_ tabBar: UITabBar, didSelect item: UITabBarItem) {
    placeSelection(animated: true)
    channel.invokeMethod("select", arguments: item.tag)
  }

  private func placeSelection(animated: Bool) {
    guard let tag = bar.selectedItem?.tag, let index = destinations.firstIndex(of: tag) else {
      selection.isHidden = true
      return
    }
    selection.isHidden = false
    let slot = bar.effectiveUserInterfaceLayoutDirection == .rightToLeft
      ? destinations.count - 1 - index : index
    let width = max(0, container.bounds.width - 8) / CGFloat(destinations.count)
    let height = max(0, container.bounds.height - 8)
    let layout = {
      self.selection.frame = CGRect(x: 4 + CGFloat(slot) * width, y: 4, width: width, height: height)
      self.selection.layer.cornerRadius = min(width, height) / 2
    }
    if animated && !UIAccessibility.isReduceMotionEnabled && !selection.frame.isEmpty {
      UIView.animate(withDuration: 0.24, delay: 0, options: [.beginFromCurrentState, .allowUserInteraction], animations: layout)
    } else {
      layout()
    }
  }

  deinit {
    if let transparencyObserver { NotificationCenter.default.removeObserver(transparencyObserver) }
    channel.setMethodCallHandler(nil)
  }
}
