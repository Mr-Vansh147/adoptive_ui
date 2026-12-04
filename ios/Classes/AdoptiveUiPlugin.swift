import Flutter
import UIKit

/// Native iOS bridge for reading foldable display features, hinge posture/angle,
/// and side-strip geometry when available on foldable iOS hardware/simulators.
public class AdoptiveUiPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {
  private var eventSink: FlutterEventSink?
  private weak var observedView: UIView?
  private var observerView: _AdoptiveLayoutObserverView?
  private var lastPayloadHash: Int = 0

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
      attachObserverIfNeeded()
      result(collectPayload())
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  public func onListen(
    withArguments arguments: Any?,
    eventSink events: @escaping FlutterEventSink
  ) -> FlutterError? {
    self.eventSink = events
    attachObserverIfNeeded()
    emitIfChanged(force: true)
    return nil
  }

  public func onCancel(withArguments arguments: Any?) -> FlutterError? {
    self.eventSink = nil
    observerView?.removeFromSuperview()
    observerView = nil
    observedView = nil
    return nil
  }

  private func attachObserverIfNeeded() {
    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      guard let rootView = self.findFlutterView() else { return }
      if self.observedView === rootView, self.observerView?.superview != nil {
        return
      }
      self.observerView?.removeFromSuperview()
      let probe = _AdoptiveLayoutObserverView { [weak self] in
        self?.emitIfChanged(force: false)
      }
      probe.frame = rootView.bounds
      probe.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      probe.isUserInteractionEnabled = false
      probe.backgroundColor = .clear
      rootView.addSubview(probe)
      self.observedView = rootView
      self.observerView = probe
      self.emitIfChanged(force: true)
    }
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
    let hash = (payload as NSDictionary).description.hashValue
    if force || hash != lastPayloadHash {
      lastPayloadHash = hash
      sink(payload)
    }
  }

  /// Safely inspects UIKit reserved regions, hinge state, and vertical bar edge
  /// via runtime selectors so this compiles across all iOS SDK versions.
  private func collectPayload() -> [String: Any] {
    var features: [[String: Any]] = []
    var posture = "open"
    var seamAngle: Double?
    var stripEdge = "none"

    guard let view = observedView ?? findFlutterView() else {
      return [
        "features": features,
        "posture": posture,
        "stripEdge": stripEdge,
      ]
    }

    // 1. Inspect traitCollection for vertical bar / strip edge if exposed by SDK
    let traits = view.traitCollection as AnyObject
    let barEdgeSel = NSSelectorFromString("verticalBarEdge")
    if traits.responds(to: barEdgeSel),
       let val = traits.value(forKey: "verticalBarEdge") as? Int {
      // 1 = leading, 2 = trailing
      if val == 1 {
        stripEdge = "leading"
      } else if val == 2 {
        stripEdge = "trailing"
      }
    }

    // 2. Inspect view reserved regions if exposed by foldable UIKit SDK
    let regionsSel = NSSelectorFromString("_reservedRegions")
    let publicRegionsSel = NSSelectorFromString("reservedRegions")
    let rawRegions: Any? =
      view.responds(to: publicRegionsSel)
      ? view.value(forKey: "reservedRegions")
      : (view.responds(to: regionsSel) ? view.value(forKey: "_reservedRegions") : nil)

    if let regionList = rawRegions as? [AnyObject] {
      for region in regionList {
        guard let rectValue = region.value(forKey: "bounds") as? NSValue ??
                region.value(forKey: "frame") as? NSValue else {
          continue
        }
        let rect = rectValue.cgRectValue
        if rect.isEmpty { continue }

        let kindRaw = (region.value(forKey: "type") as? Int) ??
          (region.value(forKey: "kind") as? Int) ?? 0
        let activeFlag = (region.value(forKey: "isActive") as? Bool) ?? true

        // Map division/crease vs camera/status occlusion
        let isDivision = kindRaw == 1 ||
          (rect.width > 0 && rect.height >= view.bounds.height * 0.6) ||
          (rect.height > 0 && rect.width >= view.bounds.width * 0.6)

        if isDivision && activeFlag {
          features.append([
            "left": Double(rect.origin.x),
            "top": Double(rect.origin.y),
            "width": Double(rect.size.width),
            "height": Double(rect.size.height),
            "type": "hinge",
            "state": posture == "halfOpen" ? "halfOpen" : "flat",
          ])
        } else if !isDivision {
          features.append([
            "left": Double(rect.origin.x),
            "top": Double(rect.origin.y),
            "width": Double(rect.size.width),
            "height": Double(rect.size.height),
            "type": "cutout",
            "state": "unknown",
          ])
        }
      }
    }

    // 3. Fallback stripEdge inference from safeAreaInsets when camera cluster sits on left/right
    if stripEdge == "none" {
      let insets = view.safeAreaInsets
      if insets.right >= 44 && insets.top < 44 {
        stripEdge = "trailing"
      } else if insets.left >= 44 && insets.top < 44 {
        stripEdge = "leading"
      }
    }

    var result: [String: Any] = [
      "features": features,
      "posture": posture,
      "stripEdge": stripEdge,
    ]
    if let angle = seamAngle {
      result["seamAngle"] = angle
    }
    return result
  }
}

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

  override func traitCollectionDidChange(_ previousTraitCollection: UITraitCollection?) {
    super.traitCollectionDidChange(previousTraitCollection)
    onLayout()
  }
}
