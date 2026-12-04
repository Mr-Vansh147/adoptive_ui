import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'adoptive_data.dart';
import 'adoptive_scaler.dart';
import 'screen_type.dart';

/// Fold, hinge, posture, hardware-zone, and span-profile detector built on
/// Flutter's native [DisplayFeature] and [MediaQuery] APIs.
class HardwareDetector {
  /// Detects if the device has an active physical hinge or fold crease.
  static bool hasFoldOrHinge(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    return features.any(
      (f) =>
          f.type == DisplayFeatureType.hinge ||
          f.type == DisplayFeatureType.fold,
    );
  }

  /// Returns the pixel boundary ([Rect]) of the physical hinge or fold crease.
  static Rect? getHingeBounds(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    for (final feature in features) {
      if (feature.type == DisplayFeatureType.hinge ||
          feature.type == DisplayFeatureType.fold) {
        return feature.bounds;
      }
    }
    return null;
  }

  /// Returns the primary hinge/fold [DisplayFeature], if present.
  static DisplayFeature? getPrimaryFoldFeature(
    BuildContext context, {
    List<DisplayFeature>? overrideFeatures,
  }) {
    final features = overrideFeatures ?? MediaQuery.displayFeaturesOf(context);
    for (final feature in features) {
      if (feature.type == DisplayFeatureType.hinge ||
          feature.type == DisplayFeatureType.fold) {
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
  static AdoptiveSpanProfile getSpanProfile(Size size) {
    if (size.isEmpty) {
      return const AdoptiveSpanProfile(
        horizontal: AdoptiveSpanTier.unknown,
        vertical: AdoptiveSpanTier.unknown,
      );
    }

    final horizontal = size.width < AdoptiveScaler.compactBreakpoint
        ? AdoptiveSpanTier.narrow
        : AdoptiveSpanTier.wide;
    final vertical = size.height < AdoptiveScaler.compactBreakpoint
        ? AdoptiveSpanTier.narrow
        : AdoptiveSpanTier.wide;

    return AdoptiveSpanProfile(horizontal: horizontal, vertical: vertical);
  }

  /// Detects if a side navigation/camera strip is present along the left or right edge.
  static AdoptiveStripEdge getStripEdge(
    BuildContext context, {
    AdoptiveStripEdge? overrideStripEdge,
  }) {
    if (overrideStripEdge != null &&
        overrideStripEdge != AdoptiveStripEdge.none) {
      return overrideStripEdge;
    }
    final viewPadding = MediaQuery.viewPaddingOf(context);
    if (viewPadding.right >= 44.0 && viewPadding.top < 44.0) {
      return AdoptiveStripEdge.trailing;
    }
    if (viewPadding.left >= 44.0 && viewPadding.top < 44.0) {
      return AdoptiveStripEdge.leading;
    }
    return AdoptiveStripEdge.none;
  }

  /// Resolves [ScreenType] from a logical width and fold state.
  static ScreenType resolveScreenType(double width, {bool hasFold = false}) {
    if (width < AdoptiveScaler.compactBreakpoint) {
      return ScreenType.compact;
    }
    if (width < AdoptiveScaler.expandedBreakpoint) {
      return hasFold ? ScreenType.foldable : ScreenType.medium;
    }
    return hasFold ? ScreenType.foldable : ScreenType.expanded;
  }

  /// Builds a complete [AdoptiveMetrics] snapshot from [BuildContext] and optional overrides.
  static AdoptiveMetrics resolveMetrics(
    BuildContext context, {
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
    );
    final spanProfile = getSpanProfile(size);
    final screenType = resolveScreenType(size.width, hasFold: hasFold);

    return AdoptiveMetrics(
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
      padding: padding,
      viewInsets: viewInsets,
    );
  }
}
