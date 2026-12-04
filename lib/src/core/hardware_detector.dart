import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'adoptive_data.dart';
import 'screen_type.dart';

/// Fold, hinge, posture, hardware-zone, and span-profile detector built on
/// Flutter's native [DisplayFeature] and [MediaQuery] APIs.
class HardwareDetector {
  /// Default width threshold separating compact and medium screens.
  static const double compactBreakpoint = 600.0;

  /// Default width threshold separating medium and expanded screens.
  static const double expandedBreakpoint = 840.0;

  /// Returns `true` if [bounds] splits [size] into two non-empty panes rather
  /// than sitting flush against a Split View or window edge.
  static bool _splitsWindow(Rect bounds, Size size) {
    if (size.isEmpty) return true;
    final isVertical = bounds.height >= bounds.width;
    if (isVertical) {
      return bounds.left > 1.0 && bounds.right < size.width - 1.0;
    }
    return bounds.top > 1.0 && bounds.bottom < size.height - 1.0;
  }

  /// Detects if the device has an active physical hinge or fold crease.
  static bool hasFoldOrHinge(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
    Size? overrideSize,
  }) {
    return getPrimaryFoldFeature(
          context,
          overrideFeatures: overrideFeatures,
          overrideSize: overrideSize,
        ) !=
        null;
  }

  /// Returns the pixel boundary ([Rect]) of the physical hinge or fold crease.
  static Rect? getHingeBounds(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
    Size? overrideSize,
  }) {
    return getPrimaryFoldFeature(
      context,
      overrideFeatures: overrideFeatures,
      overrideSize: overrideSize,
    )?.bounds;
  }

  /// Returns the primary hinge/fold [DisplayFeature], if it splits the window.
  static DisplayFeature? getPrimaryFoldFeature(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
    Size? overrideSize,
  }) {
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    final size = overrideSize ?? MediaQuery.sizeOf(context);
    for (final feature in features) {
      if ((feature.type == DisplayFeatureType.hinge ||
              feature.type == DisplayFeatureType.fold) &&
          _splitsWindow(feature.bounds, size)) {
        return feature;
      }
    }
    return null;
  }

  /// Determines the [AdoptiveFoldAxis] of the physical hinge or fold crease.
  static AdoptiveFoldAxis getFoldAxis(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final bounds = getHingeBounds(context, overrideFeatures: overrideFeatures);
    if (bounds == null) return AdoptiveFoldAxis.none;

    if (bounds.height >= bounds.width) {
      return AdoptiveFoldAxis.vertical;
    }
    return AdoptiveFoldAxis.horizontal;
  }

  /// Whether the app is currently spanned across a physical hinge or fold.
  static bool isSpanned(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final bounds = getHingeBounds(context, overrideFeatures: overrideFeatures);
    if (bounds == null) return false;
    return bounds.width > 0 || bounds.height > 0;
  }

  /// Resolves the current [AdoptivePosture] from display features or an optional [seamAngle].
  static AdoptivePosture getPosture(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
    double? seamAngle,
  }) {
    if (seamAngle != null) {
      if (seamAngle <= 10.0) return AdoptivePosture.closed;
      if (seamAngle < 165.0) return AdoptivePosture.halfOpen;
      return AdoptivePosture.open;
    }

    final feature = getPrimaryFoldFeature(
      context,
      overrideFeatures: overrideFeatures,
    );
    if (feature == null) return AdoptivePosture.open;

    switch (feature.state) {
      case DisplayFeatureState.postureFlat:
        return AdoptivePosture.open;
      case DisplayFeatureState.postureHalfOpened:
        return AdoptivePosture.halfOpen;
      case DisplayFeatureState.unknown:
        return AdoptivePosture.unknown;
    }
  }

  /// Maps all [DisplayFeature] entries into classified [AdoptiveHardwareZone] items.
  static List<AdoptiveHardwareZone> getHardwareZones(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    return features
        .map((feature) {
          final isSeam =
              feature.type == DisplayFeatureType.hinge ||
              feature.type == DisplayFeatureType.fold;
          return AdoptiveHardwareZone(
            bounds: feature.bounds,
            kind: isSeam ? AdoptiveZoneKind.seam : AdoptiveZoneKind.cutout,
            featureType: feature.type,
            state: feature.state,
          );
        })
        .toList(growable: false);
  }

  /// Computes leading and trailing pane [Rect] bounds around an active seam.
  static AdoptiveSplitRegions? getSplitRegions(
    BuildContext context, {
    Size? overrideSize,
    List<DisplayFeature>? overrideFeatures,
  }) {
    final bounds = getHingeBounds(context, overrideFeatures: overrideFeatures);
    if (bounds == null) return null;

    final size = overrideSize ?? MediaQuery.sizeOf(context);
    final axis = getFoldAxis(context, overrideFeatures: overrideFeatures);

    if (axis == AdoptiveFoldAxis.vertical) {
      return AdoptiveSplitRegions(
        leading: Rect.fromLTWH(
          0,
          0,
          bounds.left.clamp(0.0, size.width),
          size.height,
        ),
        trailing: Rect.fromLTWH(
          bounds.right.clamp(0.0, size.width),
          0,
          (size.width - bounds.right).clamp(0.0, size.width),
          size.height,
        ),
        seam: bounds,
        axis: axis,
      );
    }

    if (axis == AdoptiveFoldAxis.horizontal) {
      return AdoptiveSplitRegions(
        leading: Rect.fromLTWH(
          0,
          0,
          size.width,
          bounds.top.clamp(0.0, size.height),
        ),
        trailing: Rect.fromLTWH(
          0,
          bounds.bottom.clamp(0.0, size.height),
          size.width,
          (size.height - bounds.bottom).clamp(0.0, size.height),
        ),
        seam: bounds,
        axis: axis,
      );
    }

    return null;
  }

  /// Computes horizontal and vertical [AdoptiveSpanProfile] from window [size].
  static AdoptiveSpanProfile getSpanProfile(
    Size size, {
    AdoptiveConfig config = const AdoptiveConfig(),
  }) {
    if (size.isEmpty) {
      return const AdoptiveSpanProfile(
        horizontal: AdoptiveSpanTier.unknown,
        vertical: AdoptiveSpanTier.unknown,
      );
    }

    final horizontal = size.width < config.compactBreakpoint
        ? AdoptiveSpanTier.narrow
        : AdoptiveSpanTier.wide;
    final vertical = size.height < config.compactBreakpoint
        ? AdoptiveSpanTier.narrow
        : AdoptiveSpanTier.wide;

    return AdoptiveSpanProfile(horizontal: horizontal, vertical: vertical);
  }

  /// Detects if a side navigation/camera strip is present along the left or right edge.
  static AdoptiveStripEdge getStripEdge(
    BuildContext context, {
    AdoptiveStripEdge? overrideStripEdge,
    AdoptiveConfig config = const AdoptiveConfig(),
  }) {
    if (overrideStripEdge != null &&
        overrideStripEdge != AdoptiveStripEdge.none) {
      return overrideStripEdge;
    }
    final viewPadding = MediaQuery.viewPaddingOf(context);
    if (viewPadding.right >= config.minStripExtent &&
        viewPadding.top < config.maxStripTopInset) {
      return AdoptiveStripEdge.trailing;
    }
    if (viewPadding.left >= config.minStripExtent &&
        viewPadding.top < config.maxStripTopInset) {
      return AdoptiveStripEdge.leading;
    }
    return AdoptiveStripEdge.none;
  }

  /// Computes [AdoptiveStripMetrics] from [viewPadding] and overlapping cutouts, if present.
  static AdoptiveStripMetrics? getStripMetrics(
    BuildContext context, {
    Size? overrideSize,
    List<AdoptiveHardwareZone>? hardwareZones,
    bool detectStrip = true,
    AdoptiveConfig config = const AdoptiveConfig(),
  }) {
    if (!detectStrip) return null;

    final size = overrideSize ?? MediaQuery.sizeOf(context);
    final viewPadding = MediaQuery.viewPaddingOf(context);
    if (viewPadding.top >= config.maxStripTopInset) return null;

    final AdoptiveStripSide side;
    final Rect rect;
    if (viewPadding.right >= config.minStripExtent) {
      side = AdoptiveStripSide.right;
      rect = Rect.fromLTWH(
        size.width - viewPadding.right,
        0,
        viewPadding.right,
        size.height,
      );
    } else if (viewPadding.left >= config.minStripExtent) {
      side = AdoptiveStripSide.left;
      rect = Rect.fromLTWH(0, 0, viewPadding.left, size.height);
    } else {
      return null;
    }

    final zones = hardwareZones ?? getHardwareZones(context);
    var topClearance = 0.0;
    var bottomClearance = 0.0;
    final midY = size.height / 2;

    for (final zone in zones) {
      if (zone.kind != AdoptiveZoneKind.cutout) continue;
      if (!zone.bounds.overlaps(rect)) continue;
      if (zone.bounds.center.dy <= midY) {
        topClearance = math.max(topClearance, zone.bounds.bottom);
      } else {
        bottomClearance = math.max(
          bottomClearance,
          size.height - zone.bounds.top,
        );
      }
    }

    return AdoptiveStripMetrics(
      side: side,
      rect: rect,
      topClearance: topClearance,
      bottomClearance: bottomClearance,
    );
  }

  /// Resolves [ScreenType] from a logical width, fold state, and [config].
  static ScreenType resolveScreenType(
    double width, {
    bool hasFold = false,
    AdoptiveConfig config = const AdoptiveConfig(),
  }) {
    if (width < config.compactBreakpoint) {
      return ScreenType.compact;
    }
    if (width < config.mediumBreakpoint) {
      return hasFold ? ScreenType.foldable : ScreenType.medium;
    }
    return hasFold ? ScreenType.foldable : ScreenType.expanded;
  }

  /// Builds a complete [AdoptiveMetrics] snapshot from [BuildContext] and optional overrides.
  static AdoptiveMetrics resolveMetrics(
    BuildContext context, {
    AdoptiveConfig config = const AdoptiveConfig(),
    Size? overrideSize,
    List<DisplayFeature>? overrideFeatures,
    double? overrideSeamAngle,
    AdoptivePosture? overridePosture,
    AdoptiveStripEdge? overrideStripEdge,
  }) {
    final size = overrideSize ?? MediaQuery.sizeOf(context);
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    final padding = MediaQuery.paddingOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final orientation = size.width >= size.height
        ? Orientation.landscape
        : Orientation.portrait;

    final hasFold = hasFoldOrHinge(context, overrideFeatures: features);
    final hingeBounds = getHingeBounds(context, overrideFeatures: features);
    final foldAxis = getFoldAxis(context, overrideFeatures: features);
    final spanned = isSpanned(context, overrideFeatures: features);
    final posture =
        overridePosture ??
        getPosture(
          context,
          overrideFeatures: features,
          seamAngle: overrideSeamAngle,
        );
    final splitRegions = getSplitRegions(
      context,
      overrideSize: size,
      overrideFeatures: features,
    );
    final hardwareZones = getHardwareZones(context, overrideFeatures: features);
    final stripEdge = getStripEdge(
      context,
      overrideStripEdge: overrideStripEdge,
      config: config,
    );
    final stripMetrics = getStripMetrics(
      context,
      overrideSize: size,
      hardwareZones: hardwareZones,
      config: config,
    );
    final spanProfile = getSpanProfile(size, config: config);
    final screenType = resolveScreenType(
      size.width,
      hasFold: hasFold,
      config: config,
    );

    return AdoptiveMetrics(
      config: config,
      size: size,
      screenType: screenType,
      spanProfile: spanProfile,
      orientation: orientation,
      hasFold: hasFold,
      isSpanned: spanned,
      posture: posture,
      foldAxis: foldAxis,
      hingeBounds: hingeBounds,
      seamAngle: overrideSeamAngle,
      splitRegions: splitRegions,
      hardwareZones: hardwareZones,
      stripEdge: stripEdge,
      stripMetrics: stripMetrics,
      padding: padding,
      viewInsets: viewInsets,
    );
  }
}
