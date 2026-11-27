import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/adoptive_scaler.dart';
import '../core/hardware_detector.dart';
import '../core/screen_type.dart';

/// Extension methods on [BuildContext] for dynamic queries, adaptive insets, and responsive value selectors.
extension AdoptiveContext on BuildContext {
  /// Screen width
  double get screenWidth => MediaQuery.sizeOf(this).width;

  /// Screen height
  double get screenHeight => MediaQuery.sizeOf(this).height;

  /// Current [ScreenType] breakpoint (uses dynamic threshold values)
  ScreenType get screenType {
    final width = screenWidth;
    if (width < AdoptiveScaler.compactBreakpoint) {
      return ScreenType.compact;
    } else if (width < AdoptiveScaler.expandedBreakpoint) {
      return ScreenType.medium;
    } else {
      return ScreenType.expanded;
    }
  }

  /// Whether current screen qualifies as a tablet / large screen
  bool get isTablet => screenWidth >= AdoptiveScaler.compactBreakpoint;

  /// Whether current screen is a compact phone screen
  bool get isPhone => screenWidth < AdoptiveScaler.compactBreakpoint;

  /// Whether device has an active physical hinge or fold crease
  bool get hasFold => HardwareDetector.hasFoldOrHinge(this);

  /// Boundary of hinge/fold if present
  Rect? get hingeBounds => HardwareDetector.getHingeBounds(this);

  /// Whether the app is spanned across dual screens or fold line
  bool get isSpanned => HardwareDetector.isSpanned(this);

  /// Adaptive edge padding with optional dynamic overrides
  EdgeInsets adaptivePadding({
    double? minHorizontal,
    double? minVertical,
  }) {
    final media = MediaQuery.of(this);
    final minH = minHorizontal ?? AdoptiveScaler.minHorizontalPadding;
    final minV = minVertical ?? AdoptiveScaler.minVerticalPadding;

    return EdgeInsets.only(
      left: math.max(media.padding.left, minH),
      right: math.max(media.padding.right, minH),
      top: math.max(media.padding.top, minV),
      bottom: math.max(media.padding.bottom, minV),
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
  T responsive<T>({
    required T compact,
    T? medium,
    T? expanded,
    T? foldable,
  }) {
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
