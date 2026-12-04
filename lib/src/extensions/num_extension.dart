import 'package:flutter/widgets.dart';

import '../core/adoptive_scaler.dart';

/// Clamped responsive dimension and spacing shortcuts on [num].
extension AdoptiveNum on num {
  /// Clamped responsive height.
  double get h => AdoptiveScaler.scaleHeight(null, toDouble());

  /// Clamped responsive width.
  double get w => AdoptiveScaler.scaleWidth(null, toDouble());

  /// Clamped responsive font size.
  double get sp => AdoptiveScaler.scaleFont(null, toDouble());

  /// Clamped responsive radius / icon size.
  double get r => AdoptiveScaler.scaleFont(null, toDouble());

  /// Percentage of active screen width (e.g. `50.sw` = 50% width).
  double get sw => (toDouble() / 100) * AdoptiveScaler.getScreenWidth();

  /// Percentage of active screen height (e.g. `25.sh` = 25% height).
  double get sh => (toDouble() / 100) * AdoptiveScaler.getScreenHeight();

  /// Vertical gap shortcut: `SizedBox(height: h)`.
  Widget get verticalSpace => SizedBox(height: h);

  /// Horizontal gap shortcut: `SizedBox(width: w)`.
  Widget get horizontalSpace => SizedBox(width: w);
}
