import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'screen_type.dart';

/// Physical fold state of an adaptable or dual-display device.
enum AdoptivePosture {
  /// Device is flat / fully open, or has no fold seam.
  open,

  /// Device is partially open (e.g., tabletop, book, or tent posture).
  halfOpen,

  /// Device is folded shut.
  closed,

  /// Posture could not be determined from platform display features.
  unknown,
}

/// Axis of a physical hinge or fold seam across the viewport.
enum AdoptiveFoldAxis {
  /// No active seam or fold crease.
  none,

  /// Vertical seam separating left and right panes.
  vertical,

  /// Horizontal seam separating top and bottom panes.
  horizontal,
}

/// Side strip edge where system navigation or camera/status cluster sits.
enum AdoptiveStripEdge {
  /// No side strip detected.
  none,

  /// Side strip is on the leading (left in LTR) edge.
  leading,

  /// Side strip is on the trailing (right in LTR) edge.
  trailing,
}

/// Physical side of the viewport occupied by a navigation strip.
enum AdoptiveStripSide {
  /// Strip runs along the left edge.
  left,

  /// Strip runs along the right edge.
  right,
}

/// Geometry and cutout clearances for a side navigation strip.
@immutable
class AdoptiveStripMetrics {
  /// Which physical edge the strip sits on.
  final AdoptiveStripSide side;

  /// Bounding rectangle of the strip in logical pixels.
  final Rect rect;

  /// Top clearance reserved for camera/status clusters inside the strip.
  final double topClearance;

  /// Bottom clearance reserved inside the strip.
  final double bottomClearance;

  const AdoptiveStripMetrics({
    required this.side,
    required this.rect,
    this.topClearance = 0.0,
    this.bottomClearance = 0.0,
  });

  /// Width of the strip in logical pixels.
  double get width => rect.width;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveStripMetrics &&
        other.side == side &&
        other.rect == rect &&
        other.topClearance == topClearance &&
        other.bottomClearance == bottomClearance;
  }

  @override
  int get hashCode => Object.hash(side, rect, topClearance, bottomClearance);
}

/// Kind of hardware-occupied display zone.
enum AdoptiveZoneKind {
  /// A hinge or fold seam that divides the viewport into distinct panes.
  seam,

  /// A physical cutout such as a camera, notch, or sensor cluster.
  cutout,
}

/// Hardware-occupied zone reported by the underlying display.
@immutable
class AdoptiveHardwareZone {
  /// Bounding rectangle in logical pixels.
  final Rect bounds;

  /// Whether this zone is a dividing seam or an occlusion cutout.
  final AdoptiveZoneKind kind;

  /// Underlying Flutter [DisplayFeatureType].
  final DisplayFeatureType featureType;

  /// Underlying Flutter [DisplayFeatureState].
  final DisplayFeatureState state;

  const AdoptiveHardwareZone({
    required this.bounds,
    required this.kind,
    required this.featureType,
    required this.state,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveHardwareZone &&
        other.bounds == bounds &&
        other.kind == kind &&
        other.featureType == featureType &&
        other.state == state;
  }

  @override
  int get hashCode => Object.hash(bounds, kind, featureType, state);
}

/// Cross-platform span tier for a single viewport axis.
enum AdoptiveSpanTier {
  /// Constrained width or height (e.g., portrait phone or compact split pane).
  narrow,

  /// Expansive width or height (e.g., tablet, desktop, or unfolded display).
  wide,

  /// Span tier could not be determined.
  unknown,
}

/// Horizontal and vertical [AdoptiveSpanTier] pair for the active viewport.
@immutable
class AdoptiveSpanProfile {
  final AdoptiveSpanTier horizontal;
  final AdoptiveSpanTier vertical;

  const AdoptiveSpanProfile({required this.horizontal, required this.vertical});

  bool get isHorizontalNarrow => horizontal == AdoptiveSpanTier.narrow;
  bool get isHorizontalWide => horizontal == AdoptiveSpanTier.wide;
  bool get isVerticalNarrow => vertical == AdoptiveSpanTier.narrow;
  bool get isVerticalWide => vertical == AdoptiveSpanTier.wide;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveSpanProfile &&
        other.horizontal == horizontal &&
        other.vertical == vertical;
  }

  @override
  int get hashCode => Object.hash(horizontal, vertical);
}

/// Computed leading and trailing pane rectangles around an active fold seam.
@immutable
class AdoptiveSplitRegions {
  /// Bounds of the leading pane (left for vertical seam, top for horizontal seam).
  final Rect leading;

  /// Bounds of the trailing pane (right for vertical seam, bottom for horizontal seam).
  final Rect trailing;

  /// Bounds of the dividing seam between the two panes.
  final Rect seam;

  /// Axis of the split.
  final AdoptiveFoldAxis axis;

  const AdoptiveSplitRegions({
    required this.leading,
    required this.trailing,
    required this.seam,
    required this.axis,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveSplitRegions &&
        other.leading == leading &&
        other.trailing == trailing &&
        other.seam == seam &&
        other.axis == axis;
  }

  @override
  int get hashCode => Object.hash(leading, trailing, seam, axis);
}

/// Developer-configurable breakpoints, padding defaults, and strip thresholds
/// for [AdoptiveScope] and [HardwareDetector].
@immutable
class AdoptiveConfig {
  /// Width threshold separating compact phones from medium/tablet layouts.
  final double compactBreakpoint;

  /// Width threshold separating medium from expanded layouts.
  final double mediumBreakpoint;

  /// Width threshold for large desktop/ultra-wide layouts.
  final double expandedBreakpoint;

  /// Default maximum readable width for [AdoptiveContentFrame].
  final double maxContentWidth;

  /// Default width for a side navigation strip when no OS room is reserved.
  final double defaultVerticalBarWidth;

  /// Minimum horizontal `viewPadding` to treat as a side navigation strip.
  final double minStripExtent;

  /// Maximum top `viewPadding` allowed when inferring a side strip.
  final double maxStripTopInset;

  /// Minimum horizontal padding used by `adaptivePadding` and `AdoptiveSafeArea`.
  final double minHorizontalPadding;

  /// Minimum vertical padding used by `adaptivePadding` and `AdoptiveSafeArea`.
  final double minVerticalPadding;

  /// Default gutter width between unfolded panes in [AdoptiveTwoPane].
  final double defaultGutterWidth;

  const AdoptiveConfig({
    this.compactBreakpoint = 600.0,
    this.mediumBreakpoint = 840.0,
    this.expandedBreakpoint = 1200.0,
    this.maxContentWidth = 760.0,
    this.defaultVerticalBarWidth = 84.0,
    this.minStripExtent = 60.0,
    this.maxStripTopInset = 44.0,
    this.minHorizontalPadding = 16.0,
    this.minVerticalPadding = 0.0,
    this.defaultGutterWidth = 16.0,
  });

  AdoptiveConfig copyWith({
    double? compactBreakpoint,
    double? mediumBreakpoint,
    double? expandedBreakpoint,
    double? maxContentWidth,
    double? defaultVerticalBarWidth,
    double? minStripExtent,
    double? maxStripTopInset,
    double? minHorizontalPadding,
    double? minVerticalPadding,
    double? defaultGutterWidth,
  }) {
    return AdoptiveConfig(
      compactBreakpoint: compactBreakpoint ?? this.compactBreakpoint,
      mediumBreakpoint: mediumBreakpoint ?? this.mediumBreakpoint,
      expandedBreakpoint: expandedBreakpoint ?? this.expandedBreakpoint,
      maxContentWidth: maxContentWidth ?? this.maxContentWidth,
      defaultVerticalBarWidth:
          defaultVerticalBarWidth ?? this.defaultVerticalBarWidth,
      minStripExtent: minStripExtent ?? this.minStripExtent,
      maxStripTopInset: maxStripTopInset ?? this.maxStripTopInset,
      minHorizontalPadding: minHorizontalPadding ?? this.minHorizontalPadding,
      minVerticalPadding: minVerticalPadding ?? this.minVerticalPadding,
      defaultGutterWidth: defaultGutterWidth ?? this.defaultGutterWidth,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveConfig &&
        other.compactBreakpoint == compactBreakpoint &&
        other.mediumBreakpoint == mediumBreakpoint &&
        other.expandedBreakpoint == expandedBreakpoint &&
        other.maxContentWidth == maxContentWidth &&
        other.defaultVerticalBarWidth == defaultVerticalBarWidth &&
        other.minStripExtent == minStripExtent &&
        other.maxStripTopInset == maxStripTopInset &&
        other.minHorizontalPadding == minHorizontalPadding &&
        other.minVerticalPadding == minVerticalPadding &&
        other.defaultGutterWidth == defaultGutterWidth;
  }

  @override
  int get hashCode => Object.hash(
    compactBreakpoint,
    mediumBreakpoint,
    expandedBreakpoint,
    maxContentWidth,
    defaultVerticalBarWidth,
    minStripExtent,
    maxStripTopInset,
    minHorizontalPadding,
    minVerticalPadding,
    defaultGutterWidth,
  );
}

/// Immutable snapshot of responsive, fold, posture, and inset metrics.
@immutable
class AdoptiveMetrics {
  /// Active configuration used to compute these metrics.
  final AdoptiveConfig config;

  /// Logical window size.
  final Size size;

  /// Responsive [ScreenType] breakpoint.
  final ScreenType screenType;

  /// Horizontal and vertical span tiers.
  final AdoptiveSpanProfile spanProfile;

  /// Current window orientation.
  final Orientation orientation;

  /// Whether a physical hinge or fold crease is present.
  final bool hasFold;

  /// Whether the app is actively spanned across a hinge or fold.
  final bool isSpanned;

  /// Current [AdoptivePosture].
  final AdoptivePosture posture;

  /// Axis of the active fold seam, if any.
  final AdoptiveFoldAxis foldAxis;

  /// Bounding rectangle of the active hinge/fold, if present.
  final Rect? hingeBounds;

  /// Optional seam angle in degrees (`0.0` to `180.0`) when supplied by a sensor.
  final double? seamAngle;

  /// Computed leading/trailing pane rectangles when spanned across a seam.
  final AdoptiveSplitRegions? splitRegions;

  /// All hardware-occupied zones (hinges, folds, cutouts, cameras).
  final List<AdoptiveHardwareZone> hardwareZones;

  /// Side strip edge where system navigation or a camera/status cluster sits.
  final AdoptiveStripEdge stripEdge;

  /// Geometry and clearances of the active side strip, if present.
  final AdoptiveStripMetrics? stripMetrics;

  /// System safe-area padding (notches, status bar, navigation bar).
  final EdgeInsets padding;

  /// System view insets (e.g., on-screen virtual keyboard).
  final EdgeInsets viewInsets;

  const AdoptiveMetrics({
    this.config = const AdoptiveConfig(),
    required this.size,
    required this.screenType,
    required this.spanProfile,
    required this.orientation,
    required this.hasFold,
    required this.isSpanned,
    required this.posture,
    required this.foldAxis,
    required this.hingeBounds,
    this.seamAngle,
    required this.splitRegions,
    required this.hardwareZones,
    this.stripEdge = AdoptiveStripEdge.none,
    this.stripMetrics,
    required this.padding,
    required this.viewInsets,
  });

  /// Convenience getter for tablet / large-screen detection.
  bool get isTablet => spanProfile.isHorizontalWide;

  /// Convenience getter for compact phone-sized windows.
  bool get isPhone => !isTablet;

  /// Convenience getter for half-open tabletop or book postures.
  bool get isHalfOpen => posture == AdoptivePosture.halfOpen;

  /// Convenience getter for landscape windows.
  bool get isLandscape => orientation == Orientation.landscape;

  /// Convenience getter for portrait windows.
  bool get isPortrait => orientation == Orientation.portrait;

  /// Convenience getter for large desktop/ultra-wide windows.
  bool get isDesktop => size.width >= config.expandedBreakpoint;

  /// Returns a dynamic grid column count based on [size.width] and [config].
  int gridColumns({
    int compact = 1,
    int medium = 2,
    int expanded = 3,
    int desktop = 4,
  }) {
    final w = size.width;
    if (w < config.compactBreakpoint) return compact;
    if (w < config.mediumBreakpoint) return medium;
    if (w < config.expandedBreakpoint) return expanded;
    return desktop;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdoptiveMetrics &&
        other.config == config &&
        other.size == size &&
        other.screenType == screenType &&
        other.spanProfile == spanProfile &&
        other.orientation == orientation &&
        other.hasFold == hasFold &&
        other.isSpanned == isSpanned &&
        other.posture == posture &&
        other.foldAxis == foldAxis &&
        other.hingeBounds == hingeBounds &&
        other.seamAngle == seamAngle &&
        other.splitRegions == splitRegions &&
        listEquals(other.hardwareZones, hardwareZones) &&
        other.stripEdge == stripEdge &&
        other.stripMetrics == stripMetrics &&
        other.padding == padding &&
        other.viewInsets == viewInsets;
  }

  @override
  int get hashCode => Object.hash(
    config,
    size,
    screenType,
    spanProfile,
    orientation,
    hasFold,
    isSpanned,
    posture,
    foldAxis,
    hingeBounds,
    seamAngle,
    splitRegions,
    Object.hashAll(hardwareZones),
    stripEdge,
    stripMetrics,
    padding,
    viewInsets,
  );
}
