import Flutter
import UIKit

/// Native iOS bridge for reading iPhone Duo hinge state, reserved regions,
/// and vertical bar edge, streaming updates over `adoptive_ui/display_events`.
public final class AdoptiveUiPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private weak var observedView: UIView?
  private var observerView: _AdoptiveLayoutObserverView?
  private var attachRetryWorkItem: DispatchWorkItem?
  private var lastPayloadKey: String = ""

  #if compiler(>=6.4)
  private var hingeInteractionStorage: AnyObject?
  private var currentHingeStatus: String = "unknown"
  private var currentHingeAngle: Double?
  #endif

  public static func register(with registrar: FlutterPluginRegistrar) {
    let instance = AdoptiveUiPlugin()

    let methodChannel = FlutterMethodChannel(
      name: "adoptive_ui/display_methods",
      binaryMessenger: registrar.messenger()
    )
    registrar.addMethodCallDelegate(instance, channel: methodChannel)

    let eventChannel = FlutterEventChannel(
      name: "adoptive_ui/display_events",
      binaryMessenger: registrar.messenger()
    )
    eventChannel.setStreamHandler(instance)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getDisplayMetrics":
      attachObserverIfNeeded(attempt: 0)
      result(collectPayload())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  public func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    eventSink = events
    attachObserverIfNeeded(attempt: 0)
    emitIfChanged(force: true)
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    attachRetryWorkItem?.cancel()
    attachRetryWorkItem = nil
    eventSink = nil
    detachObserver()
    return nil
  }

  private func attachObserverIfNeeded(attempt: Int) {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      guard let rootView = self.findFlutterView() else {
        if attempt < 20 {
          self.attachRetryWorkItem?.cancel()
          let item = DispatchWorkItem { [weak self] in
            self?.attachObserverIfNeeded(attempt: attempt + 1)
          }
          self.attachRetryWorkItem = item
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.05, execute: item)
        }
        return
      }

      if self.observedView === rootView, self.observerView?.superview != nil {
        return
      }

      self.detachObserver()

      let probe = _AdoptiveLayoutObserverView { [weak self] in
        self?.emitIfChanged(force: false)
      }
      probe.frame = rootView.bounds
      probe.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      probe.isUserInteractionEnabled = false
      probe.backgroundColor = .clear
      rootView.addSubview(probe)

      #if compiler(>=6.4)
      if #available(iOS 27.1, *) {
        let interaction = UIHingeInteraction(delegate: self)
        rootView.addInteraction(interaction)
        self.hingeInteractionStorage = interaction
        if let hinge = interaction.hinge {
          self.updateHinge(hinge)
        }
      }
      #endif

      self.observedView = rootView
      self.observerView = probe
      self.emitIfChanged(force: true)
    }
  }

  private func detachObserver() {
    #if compiler(>=6.4)
    if #available(iOS 27.1, *),
       let view = observedView,
       let interaction = hingeInteractionStorage as? UIInteraction {
      view.removeInteraction(interaction)
    }
    hingeInteractionStorage = nil
    #endif

    observerView?.removeFromSuperview()
    observerView = nil
    observedView = nil
  }

  private func findFlutterView() -> UIView? {
    let scenes = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
    for scene in scenes {
      for window in scene.windows where window.isKeyWindow {
        if let root = window.rootViewController?.view {
          return root
        }
      }
    }
    for scene in scenes {
      if let root = scene.windows.first?.rootViewController?.view {
        return root
      }
    }
    return nil
  }

  private func emitIfChanged(force: Bool) {
    guard let sink = eventSink else { return }
    let payload = collectPayload()
    let key = (payload as NSDictionary).description
    if force || key != lastPayloadKey {
      lastPayloadKey = key
      sink(payload)
    }
  }

  private func collectPayload() -> [String: Any] {
    var verticalBarEdge = "unspecified"
    var regions: [[String: Any]] = []
    var hingePayload: [String: Any]?

    #if compiler(>=6.4)
    if #available(iOS 27.1, *), let view = observedView ?? findFlutterView() {
      switch view.traitCollection.verticalBarEdge {
      case .leading:
        verticalBarEdge = "leading"
      case .trailing:
        verticalBarEdge = "trailing"
      default:
        verticalBarEdge = "unspecified"
      }

      for region in view.reservedRegions {
        let rect = region.rect
        if rect.isEmpty { continue }
        let kind: String
        switch region.kind {
        case .division:
          kind = "division"
        case .occlusion:
          kind = "occlusion"
        @unknown default:
          continue
        }
        regions.append([
          "kind": kind,
          "rect": [
            Double(rect.minX),
            Double(rect.minY),
            Double(rect.maxX),
            Double(rect.maxY),
          ],
          "active": region.isActive,
        ])
      }

      if let angle = currentHingeAngle {
        hingePayload = [
          "status": currentHingeStatus,
          "angle": angle,
        ]
      }
    }
    #endif

    var result: [String: Any] = [
      "verticalBarEdge": verticalBarEdge,
      "regions": regions,
    ]
    if let hinge = hingePayload {
      result["hinge"] = hinge
    }
    return result
  }
}

#if compiler(>=6.4)
@available(iOS 27.1, *)
extension AdoptiveUiPlugin: UIHingeInteractionDelegate {
  public func hingeInteraction(
    _ interaction: UIHingeInteraction,
    didUpdate hinge: UIHinge
  ) {
    updateHinge(hinge)
    emitIfChanged(force: false)
  }

  private func updateHinge(_ hinge: UIHinge) {
    switch hinge.status {
    case .closed:
      currentHingeStatus = "closed"
    case .partiallyOpen:
      currentHingeStatus = "partiallyOpen"
    case .fullyOpen:
      currentHingeStatus = "fullyOpen"
    @unknown default:
      currentHingeStatus = "unknown"
    }
    currentHingeAngle = Double(hinge.angle)
  }
}
#endif

private final class _AdoptiveLayoutObserverView: UIView {
  private let onLayout: () -> Void

  init(onLayout: @escaping () -> Void) {
    self.onLayout = onLayout
    super.init(frame: .zero)
  }

  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    onLayout()
  }

  override func safeAreaInsetsDidChange() {
    super.safeAreaInsetsDidChange()
    onLayout()
  }

  override func traitCollectionDidChange(
    _ previousTraitCollection: UITraitCollection?
  ) {
    super.traitCollectionDidChange(previousTraitCollection)
    onLayout()
  }
}
