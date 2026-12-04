import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scope.dart';
import '../core/hardware_detector.dart';
import '../core/screen_type.dart';

/// Extension methods on [BuildContext] for granular [AdoptiveScope] queries,
/// fold/posture inspection, span profiles, adaptive insets, and responsive value selectors.
extension AdoptiveContext on BuildContext {
  /// Full [AdoptiveMetrics] snapshot (subscribes to all aspects when inside [AdoptiveScope]).
  AdoptiveMetrics get adoptiveMetrics => AdoptiveScope.of(this);

  /// Screen width (subscribes only to [AdoptiveAspect.size] when inside [AdoptiveScope]).
  double get screenWidth =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.size)?.size.width ??
      MediaQuery.sizeOf(this).width;

  /// Screen height (subscribes only to [AdoptiveAspect.size] when inside [AdoptiveScope]).
  double get screenHeight =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.size)?.size.height ??
      MediaQuery.sizeOf(this).height;

  /// Current [ScreenType] breakpoint (subscribes only to [AdoptiveAspect.screenType]).
  ScreenType get screenType {
    final scoped = AdoptiveScope.maybeOf(
      this,
      aspect: AdoptiveAspect.screenType,
    );
    if (scoped != null) return scoped.screenType;

    final width = MediaQuery.sizeOf(this).width;
    return HardwareDetector.resolveScreenType(
      width,
      hasFold: HardwareDetector.hasFoldOrHinge(this),
    );
  }

  /// Horizontal and vertical [AdoptiveSpanProfile].
  AdoptiveSpanProfile get spanProfile {
    final scoped = AdoptiveScope.maybeOf(
      this,
      aspect: AdoptiveAspect.spanProfile,
    );
    if (scoped != null) return scoped.spanProfile;
    return HardwareDetector.getSpanProfile(MediaQuery.sizeOf(this));
  }

  /// Horizontal [AdoptiveSpanTier] (`narrow`, `wide`, or `unknown`).
  AdoptiveSpanTier get horizontalSpan => spanProfile.horizontal;

  /// Vertical [AdoptiveSpanTier] (`narrow`, `wide`, or `unknown`).
  AdoptiveSpanTier get verticalSpan => spanProfile.vertical;

  /// Whether horizontal span tier is [AdoptiveSpanTier.narrow].
  bool get isHorizontalNarrow => spanProfile.isHorizontalNarrow;

  /// Whether horizontal span tier is [AdoptiveSpanTier.wide].
  bool get isHorizontalWide => spanProfile.isHorizontalWide;

  /// Current [AdoptiveConfig] from the nearest [AdoptiveScope] (or defaults).
  AdoptiveConfig get adoptiveConfig => AdoptiveScope.configOf(this);

  /// Whether current screen qualifies as a tablet / large screen.
  bool get isTablet => screenWidth >= adoptiveConfig.compactBreakpoint;

  /// Whether current screen is a compact phone screen.
  bool get isPhone => screenWidth < adoptiveConfig.compactBreakpoint;

  /// Whether current screen qualifies as a desktop / ultra-wide screen.
  bool get isDesktop => screenWidth >= adoptiveConfig.expandedBreakpoint;

  /// Whether the viewport is currently in landscape orientation.
  bool get isLandscape =>
      (AdoptiveScope.maybeOf(
            this,
            aspect: AdoptiveAspect.orientation,
          )?.orientation ??
          MediaQuery.orientationOf(this)) ==
      Orientation.landscape;

  /// Whether the viewport is currently in portrait orientation.
  bool get isPortrait => !isLandscape;

  /// Returns a dynamic grid column count based on the current width and [adoptiveConfig].
  int gridColumns({
    int compact = 1,
    int medium = 2,
    int expanded = 3,
    int desktop = 4,
  }) {
    final config = adoptiveConfig;
    final w = screenWidth;
    if (w < config.compactBreakpoint) return compact;
    if (w < config.mediumBreakpoint) return medium;
    if (w < config.expandedBreakpoint) return expanded;
    return desktop;
  }

  /// Whether device has an active physical hinge or fold crease.
  bool get hasFold =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.hasFold ??
      HardwareDetector.hasFoldOrHinge(this);

  /// Boundary of hinge/fold if present.
  Rect? get hingeBounds =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.hingeBounds ??
      HardwareDetector.getHingeBounds(this);

  /// Whether the app is spanned across dual screens or fold line.
  bool get isSpanned =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.isSpanned ??
      HardwareDetector.isSpanned(this);

  /// Axis of the active fold seam (`none`, `vertical`, or `horizontal`).
  AdoptiveFoldAxis get foldAxis =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.foldAxis ??
      HardwareDetector.getFoldAxis(this);

  /// Current [AdoptivePosture] (`open`, `halfOpen`, `closed`, `unknown`).
  AdoptivePosture get foldPosture =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.posture)?.posture ??
      HardwareDetector.getPosture(this);

  /// Optional seam angle in degrees (`0.0` to `180.0`) when provided by [AdoptiveScope].
  double? get seamAngle =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.posture)?.seamAngle;

  /// Computed leading/trailing split regions around the active seam, if spanned.
  AdoptiveSplitRegions? get splitRegions =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.splitRegions ??
      HardwareDetector.getSplitRegions(this);

  /// All hardware-occupied zones (hinges, folds, cutouts, cameras).
  List<AdoptiveHardwareZone> get hardwareZones =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.hardwareZones ??
      HardwareDetector.getHardwareZones(this);

  /// Side strip edge where system navigation or a camera/status cluster sits.
  AdoptiveStripEdge get stripEdge =>
      AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.fold)?.stripEdge ??
      HardwareDetector.getStripEdge(this);

  /// Adaptive edge padding with optional dynamic overrides.
  EdgeInsets adaptivePadding({double? minHorizontal, double? minVertical}) {
    final padding =
        AdoptiveScope.maybeOf(this, aspect: AdoptiveAspect.insets)?.padding ??
        MediaQuery.paddingOf(this);
    final config = adoptiveConfig;
    final minH = minHorizontal ?? config.minHorizontalPadding;
    final minV = minVertical ?? config.minVerticalPadding;

    return EdgeInsets.only(
      left: math.max(padding.left, minH),
      right: math.max(padding.right, minH),
      top: math.max(padding.top, minV),
      bottom: math.max(padding.bottom, minV),
    );
  }

  /// Clean responsive value selector matching the current [ScreenType].
  ///
  /// Falls back to [compact] if a specific larger size is not provided.
  ///
  /// Example:
  /// ```dart
  /// final columns = context.responsive<int>(
  ///   compact: 1,
  ///   medium: 2,
  ///   expanded: 3,
  /// );
  /// ```
  T responsive<T>({required T compact, T? medium, T? expanded, T? foldable}) {
    if (hasFold && foldable != null) {
      return foldable;
    }

    switch (screenType) {
      case ScreenType.compact:
        return compact;
      case ScreenType.medium:
        return medium ?? compact;
      case ScreenType.expanded:
        return expanded ?? medium ?? compact;
      case ScreenType.foldable:
        return foldable ?? expanded ?? medium ?? compact;
    }
  }
}
