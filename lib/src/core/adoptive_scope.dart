import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'adoptive_data.dart';
import 'hardware_detector.dart';

/// Granular dependency aspects for [AdoptiveScope] so widgets only rebuild
/// when the specific layout or fold property they read changes.
enum AdoptiveAspect {
  /// Window logical size (`AdoptiveMetrics.size`).
  size,

  /// Responsive breakpoint (`AdoptiveMetrics.screenType`).
  screenType,

  /// Horizontal/vertical span profile (`AdoptiveMetrics.spanProfile`).
  spanProfile,

  /// Fold presence, hinge bounds, fold axis, split regions, strip, and hardware zones.
  fold,

  /// Fold posture and seam angle (`AdoptiveMetrics.posture`, `AdoptiveMetrics.seamAngle`).
  posture,

  /// Safe-area padding and keyboard view insets (`AdoptiveMetrics.padding`, `AdoptiveMetrics.viewInsets`).
  insets,

  /// Window orientation (`AdoptiveMetrics.orientation`).
  orientation,
}

/// Optional controller for driving or simulating live seam angles, postures,
/// and display features within an [AdoptiveScope].
class AdoptiveLayoutController extends ChangeNotifier {
  double? _seamAngle;
  AdoptivePosture? _posture;
  List<DisplayFeature>? _displayFeatures;

  AdoptiveLayoutController({
    double? initialSeamAngle,
    AdoptivePosture? initialPosture,
    List<DisplayFeature>? initialDisplayFeatures,
  }) : _seamAngle = initialSeamAngle,
       _posture = initialPosture,
       _displayFeatures = initialDisplayFeatures;

  double? get seamAngle => _seamAngle;
  AdoptivePosture? get posture => _posture;
  List<DisplayFeature>? get displayFeatures => _displayFeatures;

  /// Updates the active seam angle (in degrees, `0.0` to `180.0`) and notifies listeners.
  void updateSeamAngle(double? angle) {
    if (_seamAngle == angle) return;
    _seamAngle = angle;
    notifyListeners();
  }

  /// Updates the active [AdoptivePosture] override and notifies listeners.
  void updatePosture(AdoptivePosture? posture) {
    if (_posture == posture) return;
    _posture = posture;
    notifyListeners();
  }

  /// Updates simulated or sensor-provided [DisplayFeature] entries and notifies listeners.
  void updateDisplayFeatures(List<DisplayFeature>? features) {
    if (listEquals(_displayFeatures, features)) return;
    _displayFeatures = features;
    notifyListeners();
  }

  /// Clears all overrides and reverts to platform [MediaQuery] values.
  void reset() {
    if (_seamAngle == null && _posture == null && _displayFeatures == null) {
      return;
    }
    _seamAngle = null;
    _posture = null;
    _displayFeatures = null;
    notifyListeners();
  }
}

/// Decoded native iOS Duo state streamed over `adoptive_ui/display_events`.
@immutable
class AdoptiveNativeState {
  final AdoptivePosture? posture;
  final double? seamAngle;
  final AdoptiveStripEdge stripEdge;
  final List<Rect> occlusions;
  final Rect? division;
  final bool isDivisionActive;

  const AdoptiveNativeState({
    this.posture,
    this.seamAngle,
    this.stripEdge = AdoptiveStripEdge.none,
    this.occlusions = const [],
    this.division,
    this.isDivisionActive = false,
  });

  static const empty = AdoptiveNativeState();

  /// Parses a native payload from `adoptive_ui/display_events`.
  factory AdoptiveNativeState.fromMessage(Map<Object?, Object?> message) {
    AdoptivePosture? posture;
    double? angle;

    final rawHinge = message['hinge'];
    if (rawHinge is Map<Object?, Object?>) {
      posture = switch (rawHinge['status']) {
        'closed' => AdoptivePosture.closed,
        'partiallyOpen' => AdoptivePosture.halfOpen,
        'fullyOpen' => AdoptivePosture.open,
        'unknown' => AdoptivePosture.unknown,
        _ => null,
      };
      final rawAngle = rawHinge['angle'];
      if (rawAngle is num) {
        angle = rawAngle.toDouble();
      }
    }

    final stripEdge = switch (message['verticalBarEdge']) {
      'leading' => AdoptiveStripEdge.leading,
      'trailing' => AdoptiveStripEdge.trailing,
      _ => AdoptiveStripEdge.none,
    };

    final regions = switch (message['regions']) {
      final List<Object?> list => list.whereType<Map<Object?, Object?>>(),
      _ => const <Map<Object?, Object?>>[],
    };

    final occlusions = <Rect>[];
    Rect? division;
    var isDivisionActive = false;

    for (final region in regions) {
      final rect = _readRect(region['rect']);
      if (rect == null || rect.isEmpty) continue;
      final active = region['active'] == true;
      switch (region['kind']) {
        case 'occlusion':
          if (active) occlusions.add(rect);
        case 'division':
          if (division == null) {
            division = rect;
            isDivisionActive = active;
          }
      }
    }

    return AdoptiveNativeState(
      posture: posture,
      seamAngle: angle,
      stripEdge: stripEdge,
      occlusions: List<Rect>.unmodifiable(occlusions),
      division: division,
      isDivisionActive: isDivisionActive,
    );
  }

  /// Whether the hinge is partially open so the fold actively splits the window.
  bool get isHalfOpen => switch (posture) {
    AdoptivePosture.halfOpen => true,
    AdoptivePosture.open || AdoptivePosture.closed => false,
    AdoptivePosture.unknown || null => isDivisionActive,
  };

  /// Converts active occlusions and (only when [isHalfOpen]) the fold division
  /// into Flutter [DisplayFeature] entries for [MediaQueryData.displayFeatures].
  List<DisplayFeature> toDisplayFeatures() => [
    for (final rect in occlusions)
      DisplayFeature(
        bounds: rect,
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      ),
    if (division case final foldRect? when isHalfOpen)
      DisplayFeature(
        bounds: foldRect,
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
  ];

  static Rect? _readRect(Object? raw) {
    if (raw case [
      final num left,
      final num top,
      final num right,
      final num bottom,
    ]) {
      return Rect.fromLTRB(
        left.toDouble(),
        top.toDouble(),
        right.toDouble(),
        bottom.toDouble(),
      );
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is AdoptiveNativeState &&
      other.posture == posture &&
      other.seamAngle == seamAngle &&
      other.stripEdge == stripEdge &&
      listEquals(other.occlusions, occlusions) &&
      other.division == division &&
      other.isDivisionActive == isDivisionActive;

  @override
  int get hashCode => Object.hash(
    posture,
    seamAngle,
    stripEdge,
    Object.hashAll(occlusions),
    division,
    isDivisionActive,
  );
}

/// High-performance [InheritedModel] provider and native iOS Duo bridge that
/// publishes fold/cutout [DisplayFeature]s to [MediaQuery] and caches
/// [AdoptiveMetrics] so dependents only rebuild for the [AdoptiveAspect]s they read.
class AdoptiveScope extends StatefulWidget {
  final Widget child;

  /// Developer-customizable breakpoints, paddings, and strip thresholds.
  final AdoptiveConfig config;

  /// Optional controller for live seam-angle streams or fold simulation.
  final AdoptiveLayoutController? controller;

  /// Optional static override for window size (useful in previews/tests).
  final Size? overrideSize;

  /// Optional static override for display features (useful in previews/tests).
  final List<DisplayFeature>? overrideDisplayFeatures;

  /// Optional static override for fold posture.
  final AdoptivePosture? overridePosture;

  /// Optional static override for seam angle in degrees.
  final double? overrideSeamAngle;

  const AdoptiveScope({
    super.key,
    required this.child,
    this.config = const AdoptiveConfig(),
    this.controller,
    this.overrideSize,
    this.overrideDisplayFeatures,
    this.overridePosture,
    this.overrideSeamAngle,
  });

  /// Returns the active [AdoptiveConfig] from the nearest [AdoptiveScope],
  /// or `const AdoptiveConfig()` if none is present.
  static AdoptiveConfig configOf(BuildContext context) {
    return maybeOf(context, aspect: AdoptiveAspect.screenType)?.config ??
        const AdoptiveConfig();
  }

  /// Subscribes to [AdoptiveScope] for the given [aspect] (or all aspects if null).
  static AdoptiveMetrics of(BuildContext context, {AdoptiveAspect? aspect}) {
    final metrics = maybeOf(context, aspect: aspect);
    if (metrics != null) return metrics;
    return HardwareDetector.resolveMetrics(context);
  }

  /// Subscribes to the nearest [AdoptiveScope] for [aspect], returning `null` if none exists.
  static AdoptiveMetrics? maybeOf(
    BuildContext context, {
    AdoptiveAspect? aspect,
  }) {
    return InheritedModel.inheritFrom<_AdoptiveInheritedModel>(
      context,
      aspect: aspect,
    )?.metrics;
  }

  @override
  State<AdoptiveScope> createState() => _AdoptiveScopeState();
}

class _AdoptiveScopeState extends State<AdoptiveScope> {
  static const EventChannel _iosEventChannel = EventChannel(
    'adoptive_ui/display_events',
  );

  StreamSubscription<dynamic>? _nativeSub;
  AdoptiveNativeState _nativeState = AdoptiveNativeState.empty;

  List<DisplayFeature>? _lastAmbientFeatures;
  List<DisplayFeature>? _lastInjectedFeatures;
  List<DisplayFeature> _cachedDisplayFeatures = const <DisplayFeature>[];

  @override
  void initState() {
    super.initState();
    widget.controller?.addListener(_onControllerChanged);
    _subscribeNativeBridgeIfNeeded();
  }

  void _subscribeNativeBridgeIfNeeded() {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    try {
      _nativeSub = _iosEventChannel.receiveBroadcastStream().listen(
        _handleNativeEvent,
        onError: (_) {},
      );
    } on MissingPluginException {
      // Safe no-op when native bridge is unavailable (e.g., widget tests).
    } catch (_) {}
  }

  void _handleNativeEvent(dynamic raw) {
    if (!mounted || raw is! Map<Object?, Object?>) return;
    final nextState = AdoptiveNativeState.fromMessage(raw);
    if (nextState != _nativeState) {
      setState(() => _nativeState = nextState);
    }
  }

  @override
  void didUpdateWidget(covariant AdoptiveScope oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
    }
  }

  @override
  void dispose() {
    _nativeSub?.cancel();
    widget.controller?.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  List<DisplayFeature> _resolveDisplayFeatures(
    List<DisplayFeature> ambient,
    List<DisplayFeature> injected,
  ) {
    if (identical(ambient, _lastAmbientFeatures) &&
        listEquals(injected, _lastInjectedFeatures)) {
      return _cachedDisplayFeatures;
    }
    _lastAmbientFeatures = ambient;
    _lastInjectedFeatures = injected;
    _cachedDisplayFeatures = List<DisplayFeature>.unmodifiable([
      ...ambient,
      ...injected,
    ]);
    return _cachedDisplayFeatures;
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final mediaQuery = MediaQuery.of(context);

    final injectedFeatures =
        widget.overrideDisplayFeatures ??
        controller?.displayFeatures ??
        _nativeState.toDisplayFeatures();
    final mergedFeatures = _resolveDisplayFeatures(
      mediaQuery.displayFeatures,
      injectedFeatures,
    );

    final metrics = HardwareDetector.resolveMetrics(
      context,
      config: widget.config,
      overrideSize: widget.overrideSize,
      overrideFeatures: mergedFeatures,
      overrideSeamAngle:
          widget.overrideSeamAngle ??
          controller?.seamAngle ??
          _nativeState.seamAngle,
      overridePosture:
          widget.overridePosture ?? controller?.posture ?? _nativeState.posture,
      overrideStripEdge: _nativeState.stripEdge,
    );

    return MediaQuery(
      data: mediaQuery.copyWith(displayFeatures: mergedFeatures),
      child: _AdoptiveInheritedModel(metrics: metrics, child: widget.child),
    );
  }
}

class _AdoptiveInheritedModel extends InheritedModel<AdoptiveAspect> {
  final AdoptiveMetrics metrics;

  const _AdoptiveInheritedModel({required this.metrics, required super.child});

  @override
  bool updateShouldNotify(covariant _AdoptiveInheritedModel oldWidget) {
    return metrics != oldWidget.metrics;
  }

  @override
  bool updateShouldNotifyDependent(
    covariant _AdoptiveInheritedModel oldWidget,
    Set<AdoptiveAspect> dependencies,
  ) {
    final old = oldWidget.metrics;
    if (dependencies.contains(AdoptiveAspect.size) &&
        metrics.size != old.size) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.screenType) &&
        (metrics.screenType != old.screenType ||
            metrics.config != old.config)) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.spanProfile) &&
        metrics.spanProfile != old.spanProfile) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.orientation) &&
        metrics.orientation != old.orientation) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.insets) &&
        (metrics.padding != old.padding ||
            metrics.viewInsets != old.viewInsets)) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.posture) &&
        (metrics.posture != old.posture ||
            metrics.seamAngle != old.seamAngle)) {
      return true;
    }
    if (dependencies.contains(AdoptiveAspect.fold) &&
        (metrics.hasFold != old.hasFold ||
            metrics.isSpanned != old.isSpanned ||
            metrics.foldAxis != old.foldAxis ||
            metrics.hingeBounds != old.hingeBounds ||
            metrics.splitRegions != old.splitRegions ||
            metrics.stripEdge != old.stripEdge ||
            metrics.stripMetrics != old.stripMetrics ||
            !listEquals(metrics.hardwareZones, old.hardwareZones))) {
      return true;
    }
    return false;
  }
}
