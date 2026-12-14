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
    let didLaunch = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    #if DEBUG && targetEnvironment(simulator)
    if #available(iOS 26.0, *),
       UIDevice.current.userInterfaceIdiom == .phone,
       ProcessInfo.processInfo.arguments.contains("--cozy-home-glass-preview"),
       let flutter = window?.rootViewController as? FlutterViewController {
      window?.rootViewController = CozyHomeGlassPreviewController(home: flutter)
    }
    #endif
    return didLaunch
  }

  deinit {
    if let observer = captureObserver { NotificationCenter.default.removeObserver(observer) }
  }
}

#if DEBUG && targetEnvironment(simulator)
@available(iOS 26.0, *)
private final class CozyHomeGlassPreviewController: UITabBarController, UITabBarControllerDelegate {
  private let home: FlutterViewController
  private let previewChannel: FlutterMethodChannel

  init(home: FlutterViewController) {
    self.home = home
    previewChannel = FlutterMethodChannel(
      name: "cozy_health/home_glass_preview", binaryMessenger: home.binaryMessenger)
    super.init(nibName: nil, bundle: nil)
  }

  required init?(coder: NSCoder) {
    fatalError("The Home glass preview is created programmatically.")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    delegate = self
    tabBarMinimizeBehavior = .never
    tabBar.tintColor = .systemBlue
    home.tabBarItem = UITabBarItem(
      title: "Home", image: UIImage(systemName: "house"),
      selectedImage: UIImage(systemName: "house.fill"))
    let tabs = [
      ("Activity", "chart.bar"), ("Provider", "cross.case"),
      ("Community", "person.2"), ("Settings", "gearshape"),
    ].map { title, symbol in
      let controller = UIViewController()
      controller.tabBarItem = UITabBarItem(
        title: title, image: UIImage(systemName: symbol), selectedImage: nil)
      return controller
    }
    viewControllers = [home] + tabs

    let actions = shortcut("Actions", symbol: "square.grid.2x2", command: "actions")
    let support = shortcut("Contact next of kin", symbol: "heart", command: "contact")
    support.addGestureRecognizer(
      UILongPressGestureRecognizer(target: self, action: #selector(openQuickCalm(_:))))
    support.accessibilityCustomActions = [
      UIAccessibilityCustomAction(name: "Quick calm") { [weak self] _ in
        self?.previewChannel.invokeMethod("quickCalm", arguments: nil)
        return self != nil
      }
    ]
    let shortcuts = UIStackView(arrangedSubviews: [support, actions])
    shortcuts.spacing = 8
    shortcuts.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(shortcuts)
    NSLayoutConstraint.activate([
      shortcuts.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
      shortcuts.bottomAnchor.constraint(equalTo: contentLayoutGuide.bottomAnchor, constant: -8),
    ])

    previewChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "active" else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(self?.selectedViewController === self?.home && self?.home.view.window != nil)
    }
  }

  func tabBarController(
    _ tabBarController: UITabBarController, shouldSelect viewController: UIViewController
  ) -> Bool {
    viewController === home
  }

  private func shortcut(_ label: String, symbol: String, command: String) -> UIButton {
    var configuration = UIButton.Configuration.glass()
    configuration.image = UIImage(systemName: symbol)
    configuration.cornerStyle = .capsule
    let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in
      self?.previewChannel.invokeMethod(command, arguments: nil)
    })
    button.accessibilityLabel = label
    NSLayoutConstraint.activate([
      button.widthAnchor.constraint(equalToConstant: 48),
      button.heightAnchor.constraint(equalToConstant: 48),
    ])
    return button
  }

  @objc private func openQuickCalm(_ gesture: UILongPressGestureRecognizer) {
    if gesture.state == .began {
      previewChannel.invokeMethod("quickCalm", arguments: nil)
    }
  }
}
#endif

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
