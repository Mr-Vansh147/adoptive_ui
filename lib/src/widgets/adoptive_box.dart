import 'package:flutter/material.dart';

import '../core/adoptive_scaler.dart';

/// Centers and constrains content with dynamic max-width and dynamic inner/outer padding.
///
/// If a developer wants standard, edge-to-edge stretching across the entire tablet screen:
/// - Set [allowStretch] to `true`, or
/// - Pass [maxContentWidth] as `double.infinity`.
class AdoptiveBox extends StatelessWidget {
  final Widget child;
  final double? maxContentWidth;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry alignment;
  final bool allowStretch;

  const AdoptiveBox({
    super.key,
    required this.child,
    this.maxContentWidth,
    this.padding,
    this.alignment = Alignment.center,
    this.allowStretch = false,
  });

  @override
  Widget build(BuildContext context) {
    if (allowStretch) {
      if (padding != null) {
        return Padding(padding: padding!, child: child);
      }
      return child;
    }

    final effectiveMaxWidth = maxContentWidth ?? AdoptiveScaler.maxContentWidth;

    Widget current = Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: effectiveMaxWidth),
        child: child,
      ),
    );

    if (padding != null) {
      current = Padding(padding: padding!, child: current);
    }

    return current;
  }
}
