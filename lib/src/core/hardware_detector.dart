import 'dart:ui';
import 'package:flutter/material.dart';

/// Fold, hinge, and cutout sensor detector using Flutter native displayFeatures.
class HardwareDetector {
  /// Detects if the device has an active physical hinge or fold crease
  static bool hasFoldOrHinge(BuildContext context) {
    final features = MediaQuery.of(context).displayFeatures;
    return features.any((f) =>
        f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold);
  }

  /// Returns the pixel boundary (Rect) of the physical hinge/crease
  static Rect? getHingeBounds(BuildContext context) {
    try {
      return MediaQuery.of(context).displayFeatures.firstWhere((f) =>
          f.type == DisplayFeatureType.hinge || f.type == DisplayFeatureType.fold).bounds;
    } catch (_) {
      return null;
    }
  }

  /// Whether the app is currently spanned across multiple screens
  static bool isSpanned(BuildContext context) {
    final bounds = getHingeBounds(context);
    return bounds != null && bounds.width > 0;
  }
}
