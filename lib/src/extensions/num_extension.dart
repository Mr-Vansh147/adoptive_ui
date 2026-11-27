import 'package:flutter/widgets.dart';

import '../core/adoptive_scaler.dart';

/// Clean developer extensions for clamped responsive dimensions and spacing shortcuts.
extension AdoptiveNum on num {
  /// Responsive height (protected against foldables/tablets)
  double get h => AdoptiveScaler.scaleHeight(null, toDouble());

  /// Responsive width (protected against distortion)
  double get w => AdoptiveScaler.scaleWidth(null, toDouble());

  /// Responsive font size (sp)
  double get sp => AdoptiveScaler.scaleFont(null, toDouble());

  /// Responsive radius / icon size
  double get r => AdoptiveScaler.scaleFont(null, toDouble());

  /// Clamped responsive percentage of screen width (e.g., 50.sw = 50% width)
  double get sw {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final screenW = view.physicalSize.width / view.devicePixelRatio;
    return (toDouble() / 100) * screenW;
  }

  /// Clamped responsive percentage of screen height (e.g., 25.sh = 25% height)
  double get sh {
    final view = WidgetsBinding.instance.platformDispatcher.views.first;
    final screenH = view.physicalSize.height / view.devicePixelRatio;
    return (toDouble() / 100) * screenH;
  }

  /// Spacing shortcut for vertical gaps: `SizedBox(height: value.h)`
  Widget get verticalSpace => SizedBox(height: h);

  /// Spacing shortcut for horizontal gaps: `SizedBox(width: value.w)`
  Widget get horizontalSpace => SizedBox(width: w);
}
