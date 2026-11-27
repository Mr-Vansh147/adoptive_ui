import 'package:flutter/material.dart';

import 'adoptive_scaler.dart';

/// Global configuration for baseline canvas and layout defaults.
class AdoptiveConfig {
  static Size get designSize => AdoptiveScaler.designSize;
  static double get minMargin => AdoptiveScaler.minMargin;
  static double get minHorizontalPadding => AdoptiveScaler.minHorizontalPadding;
  static double get minVerticalPadding => AdoptiveScaler.minVerticalPadding;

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
    AdoptiveScaler.init(
      design: design,
      defaultMinMargin: defaultMinMargin,
      defaultMinHorizontalPadding: defaultMinHorizontalPadding,
      defaultMinVerticalPadding: defaultMinVerticalPadding,
      defaultMinHeightScale: defaultMinHeightScale,
      defaultMaxHeightScale: defaultMaxHeightScale,
      defaultMinWidthScale: defaultMinWidthScale,
      defaultMaxWidthScale: defaultMaxWidthScale,
      defaultMinFontScale: defaultMinFontScale,
      defaultMaxFontScale: defaultMaxFontScale,
      defaultCompactBreakpoint: defaultCompactBreakpoint,
      defaultExpandedBreakpoint: defaultExpandedBreakpoint,
      defaultMaxContentWidth: defaultMaxContentWidth,
    );
  }
}
