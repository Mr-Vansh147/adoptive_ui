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

  /// Fold presence, hinge bounds, fold axis, split regions, and hardware zones.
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

/// High-performance [InheritedModel] provider that caches [AdoptiveMetrics] and
/// notifies dependents only for the [AdoptiveAspect]s they subscribe to.
///
/// Wrap your app (or a subtree) in [AdoptiveScope] for optimal rebuild
/// performance across fold/unfold transitions, rotations, and keyboard animations.
class AdoptiveScope extends StatefulWidget {
  final Widget child;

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
    this.controller,
    this.overrideSize,
    this.overrideDisplayFeatures,
    this.overridePosture,
    this.overrideSeamAngle,
  });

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
  List<DisplayFeature>? _nativeFeatures;
  AdoptivePosture? _nativePosture;
  double? _nativeSeamAngle;
  AdoptiveStripEdge? _nativeStripEdge;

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
    if (!mounted || raw is! Map) return;

    final rawFeatures = raw['features'];
    List<DisplayFeature>? parsedFeatures;
    if (rawFeatures is List) {
      parsedFeatures = <DisplayFeature>[];
      for (final item in rawFeatures) {
        if (item is! Map) continue;
        final left = (item['left'] as num?)?.toDouble() ?? 0.0;
        final top = (item['top'] as num?)?.toDouble() ?? 0.0;
        final width = (item['width'] as num?)?.toDouble() ?? 0.0;
        final height = (item['height'] as num?)?.toDouble() ?? 0.0;
        final typeStr = item['type'] as String? ?? 'unknown';
        final stateStr = item['state'] as String? ?? 'unknown';

        final type = switch (typeStr) {
          'hinge' => DisplayFeatureType.hinge,
          'fold' => DisplayFeatureType.fold,
          'cutout' => DisplayFeatureType.cutout,
          _ => DisplayFeatureType.unknown,
        };
        final state = switch (stateStr) {
          'flat' => DisplayFeatureState.postureFlat,
          'halfOpen' => DisplayFeatureState.postureHalfOpened,
          _ => DisplayFeatureState.unknown,
        };

        parsedFeatures.add(
          DisplayFeature(
            bounds: Rect.fromLTWH(left, top, width, height),
            type: type,
            state: state,
          ),
        );
      }
    }

    final postureStr = raw['posture'] as String?;
    final parsedPosture = switch (postureStr) {
      'open' => AdoptivePosture.open,
      'halfOpen' => AdoptivePosture.halfOpen,
      'closed' => AdoptivePosture.closed,
      'unknown' => AdoptivePosture.unknown,
      _ => null,
    };

    final parsedAngle = (raw['seamAngle'] as num?)?.toDouble();

    final stripStr = raw['stripEdge'] as String?;
    final parsedStrip = switch (stripStr) {
      'leading' => AdoptiveStripEdge.leading,
      'trailing' => AdoptiveStripEdge.trailing,
      'none' => AdoptiveStripEdge.none,
      _ => null,
    };

    setState(() {
      _nativeFeatures = parsedFeatures;
      _nativePosture = parsedPosture;
      _nativeSeamAngle = parsedAngle;
      _nativeStripEdge = parsedStrip;
    });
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

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final metrics = HardwareDetector.resolveMetrics(
      context,
      overrideSize: widget.overrideSize,
      overrideFeatures:
          widget.overrideDisplayFeatures ??
          controller?.displayFeatures ??
          _nativeFeatures,
      overrideSeamAngle:
          widget.overrideSeamAngle ?? controller?.seamAngle ?? _nativeSeamAngle,
      overridePosture:
          widget.overridePosture ?? controller?.posture ?? _nativePosture,
      overrideStripEdge: _nativeStripEdge,
    );

    return _AdoptiveInheritedModel(metrics: metrics, child: widget.child);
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
        metrics.screenType != old.screenType) {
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
