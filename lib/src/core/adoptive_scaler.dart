import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Clamped responsive scaler with built-in defaults (`Size(428, 926)`,
/// `0.85x – 1.25x` bounds) and orientation-independent `shortestSide` scaling
/// so `.h`, `.w`, `.sp`, and `.r` stay consistent in portrait and landscape
/// without requiring an `init` call.
class AdoptiveScaler {
  static Size designSize = const Size(428, 926);

  static double minHeightScale = 0.85;
  static double maxHeightScale = 1.25;

  static double minWidthScale = 0.85;
  static double maxWidthScale = 1.25;

  static double minFontScale = 0.85;
  static double maxFontScale = 1.20;

  /// When `true` (default), [scaleHeight] and [scaleWidth] derive the scale
  /// factor from `shortestSide` so rotating a phone to landscape does not
  /// shrink vertical spacing or typography.
  static bool orientationIndependent = true;

  /// Optional initializer to customize the baseline design size, scale clamps,
  /// and scaling mode globally.
  static void init({
    Size design = const Size(428, 926),
    double defaultMinHeightScale = 0.85,
    double defaultMaxHeightScale = 1.25,
    double defaultMinWidthScale = 0.85,
    double defaultMaxWidthScale = 1.25,
    double defaultMinFontScale = 0.85,
    double defaultMaxFontScale = 1.20,
    bool orientationIndependentScaling = true,
  }) {
    designSize = design;
    minHeightScale = defaultMinHeightScale;
    maxHeightScale = defaultMaxHeightScale;
    minWidthScale = defaultMinWidthScale;
    maxWidthScale = defaultMaxWidthScale;
    minFontScale = defaultMinFontScale;
    maxFontScale = defaultMaxFontScale;
    orientationIndependent = orientationIndependentScaling;
  }

  static Size _getScreenSize(BuildContext? context) {
    if (context != null) {
      return MediaQuery.sizeOf(context);
    }
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isNotEmpty) {
      final view = views.first;
      final ratio = view.devicePixelRatio > 0 ? view.devicePixelRatio : 1.0;
      return view.physicalSize / ratio;
    }
    return designSize;
  }

  static double _shortestSideFactor(Size screenSize) {
    final designShortest = math.min(designSize.width, designSize.height);
    if (designShortest <= 0) return 1.0;
    return screenSize.shortestSide / designShortest;
  }

  /// Clamped responsive height for [value].
  static double scaleHeight(
    BuildContext? context,
    double value, {
    double? minScale,
    double? maxScale,
    bool? useShortestSide,
  }) {
    final effectiveMin = minScale ?? minHeightScale;
    final effectiveMax = maxScale ?? maxHeightScale;
    final screenSize = _getScreenSize(context);
    final rawFactor = (useShortestSide ?? orientationIndependent)
        ? _shortestSideFactor(screenSize)
        : screenSize.height / designSize.height;
    return value * rawFactor.clamp(effectiveMin, effectiveMax);
  }

  /// Clamped responsive width for [value].
  static double scaleWidth(
    BuildContext? context,
    double value, {
    double? minScale,
    double? maxScale,
    bool? useShortestSide,
  }) {
    final effectiveMin = minScale ?? minWidthScale;
    final effectiveMax = maxScale ?? maxWidthScale;
    final screenSize = _getScreenSize(context);
    final rawFactor = (useShortestSide ?? orientationIndependent)
        ? _shortestSideFactor(screenSize)
        : screenSize.width / designSize.width;
    return value * rawFactor.clamp(effectiveMin, effectiveMax);
  }

  /// Clamped font/radius size based on the shortest screen side.
  static double scaleFont(
    BuildContext? context,
    double fontSize, {
    double? minScale,
    double? maxScale,
  }) {
    final effectiveMin = minScale ?? minFontScale;
    final effectiveMax = maxScale ?? maxFontScale;
    final screenSize = _getScreenSize(context);
    final factor = _shortestSideFactor(screenSize)
        .clamp(effectiveMin, effectiveMax);
    return fontSize * factor;
  }

  /// Active screen width in logical pixels.
  static double getScreenWidth([BuildContext? context]) =>
      _getScreenSize(context).width;

  /// Active screen height in logical pixels.
  static double getScreenHeight([BuildContext? context]) =>
      _getScreenSize(context).height;
}
