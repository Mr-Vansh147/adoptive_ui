import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Fully dynamic configuration for adaptive design canvas, margins, padding, and clamps.
class AdoptiveScaler {
  static Size designSize = const Size(428, 926);

  // Dynamic global margin defaults
  static double minMargin = 16.0;
  static double minHorizontalPadding = 16.0;
  static double minVerticalPadding = 0.0;

  // Dynamic global clamp limits (configurable by user)
  static double minHeightScale = 0.85;
  static double maxHeightScale = 1.25;

  static double minWidthScale = 0.85;
  static double maxWidthScale = 1.25;

  static double minFontScale = 0.85;
  static double maxFontScale = 1.20;

  // Dynamic tablet / foldable breakpoints & constraints
  static double compactBreakpoint = 600.0;
  static double expandedBreakpoint = 840.0;
  static double maxContentWidth = 580.0;

  /// Global initializer allowing developers to fully customize every parameter.
  static void init({
    Size design = const Size(428, 926),
    double defaultMinMargin = 16.0,
    double defaultMinHorizontalPadding = 16.0,
    double defaultMinVerticalPadding = 0.0,
    double defaultMinHeightScale = 0.85,
    double defaultMaxHeightScale = 1.25,
    double defaultMinWidthScale = 0.85,
    double defaultMaxWidthScale = 1.25,
    double defaultMinFontScale = 0.85,
    double defaultMaxFontScale = 1.20,
    double defaultCompactBreakpoint = 600.0,
    double defaultExpandedBreakpoint = 840.0,
    double defaultMaxContentWidth = 580.0,
  }) {
    designSize = design;
    minMargin = defaultMinMargin;
    minHorizontalPadding = defaultMinHorizontalPadding;
    minVerticalPadding = defaultMinVerticalPadding;
    minHeightScale = defaultMinHeightScale;
    maxHeightScale = defaultMaxHeightScale;
    minWidthScale = defaultMinWidthScale;
    maxWidthScale = defaultMaxWidthScale;
    minFontScale = defaultMinFontScale;
    maxFontScale = defaultMaxFontScale;
    compactBreakpoint = defaultCompactBreakpoint;
    expandedBreakpoint = defaultExpandedBreakpoint;
    maxContentWidth = defaultMaxContentWidth;
  }

  /// Calculates dynamic height with user-overrideable clamping bounds.
  static double scaleHeight(
    BuildContext? context,
    double value, {
    double? minScale,
    double? maxScale,
  }) {
    final effectiveMin = minScale ?? minHeightScale;
    final effectiveMax = maxScale ?? maxHeightScale;

    final double screenH;
    if (context != null) {
      screenH = MediaQuery.sizeOf(context).height;
    } else {
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      screenH = view.physicalSize.height / view.devicePixelRatio;
    }

    final rawFactor = screenH / designSize.height;
    final safeFactor = rawFactor.clamp(effectiveMin, effectiveMax);
    return value * safeFactor;
  }

  /// Calculates dynamic width with user-overrideable clamping bounds.
  static double scaleWidth(
    BuildContext? context,
    double value, {
    double? minScale,
    double? maxScale,
  }) {
    final effectiveMin = minScale ?? minWidthScale;
    final effectiveMax = maxScale ?? maxWidthScale;

    final double screenW;
    if (context != null) {
      screenW = MediaQuery.sizeOf(context).width;
    } else {
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      screenW = view.physicalSize.width / view.devicePixelRatio;
    }

    final rawFactor = screenW / designSize.width;
    final safeFactor = rawFactor.clamp(effectiveMin, effectiveMax);
    return value * safeFactor;
  }

  /// Scaled font size based on shortest side so text remains legible across aspect ratios.
  static double scaleFont(
    BuildContext? context,
    double fontSize, {
    double? minScale,
    double? maxScale,
  }) {
    final effectiveMin = minScale ?? minFontScale;
    final effectiveMax = maxScale ?? maxFontScale;

    final double shortest;
    if (context != null) {
      final size = MediaQuery.sizeOf(context);
      shortest = math.min(size.width, size.height);
    } else {
      final view = WidgetsBinding.instance.platformDispatcher.views.first;
      shortest = view.physicalSize.shortestSide / view.devicePixelRatio;
    }

    final factor = (shortest / designSize.width).clamp(effectiveMin, effectiveMax);
    return fontSize * factor;
  }
}
