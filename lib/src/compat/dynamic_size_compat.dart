import 'dart:ui';

import '../core/adoptive_scaler.dart';

/// 100% drop-in replacement for existing legacy `size.height()` & `size.width()` calls.
///
/// Refactoring migration:
/// ```dart
/// // OLD: DynamicSize size = DynamicSize(926, 428);
/// // NEW:
/// AdoptiveDynamicSize size = AdoptiveDynamicSize(926, 428);
/// ```
class AdoptiveDynamicSize {
  final double designHeight;
  final double designWidth;

  AdoptiveDynamicSize(this.designHeight, this.designWidth) {
    AdoptiveScaler.init(design: Size(designWidth, designHeight));
  }

  double height(double value) => AdoptiveScaler.scaleHeight(null, value);
  double width(double value) => AdoptiveScaler.scaleWidth(null, value);
}

/// Convenience alias matching the name DynamicSize for backward compatibility
typedef DynamicSize = AdoptiveDynamicSize;
