import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/adoptive_scaler.dart';

/// An auto-padding safe area where all paddings can be fully dynamically customized.
///
/// Ensures top/bottom/left/right respect device cutouts (notches, punch holes)
/// while guaranteeing minimum padding clearance.
class AdoptiveSafeArea extends StatelessWidget {
  final Widget child;
  final double? minHorizontalPadding;
  final double? minVerticalPadding;
  final double? minLeft;
  final double? minRight;
  final double? minTop;
  final double? minBottom;
  final bool top;
  final bool bottom;
  final bool left;
  final bool right;

  const AdoptiveSafeArea({
    super.key,
    required this.child,
    this.minHorizontalPadding,
    this.minVerticalPadding,
    this.minLeft,
    this.minRight,
    this.minTop,
    this.minBottom,
    this.top = true,
    this.bottom = true,
    this.left = true,
    this.right = true,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);

    final defaultH = minHorizontalPadding ?? AdoptiveScaler.minHorizontalPadding;
    final defaultV = minVerticalPadding ?? AdoptiveScaler.minVerticalPadding;

    final reqLeft = minLeft ?? defaultH;
    final reqRight = minRight ?? defaultH;
    final reqTop = minTop ?? defaultV;
    final reqBottom = minBottom ?? defaultV;

    final resolvedLeft = left ? math.max(media.padding.left, reqLeft) : 0.0;
    final resolvedRight = right ? math.max(media.padding.right, reqRight) : 0.0;
    final resolvedTop = top ? math.max(media.padding.top, reqTop) : 0.0;
    final resolvedBottom = bottom ? math.max(media.padding.bottom, reqBottom) : 0.0;

    return Padding(
      padding: EdgeInsets.only(
        left: resolvedLeft,
        right: resolvedRight,
        top: resolvedTop,
        bottom: resolvedBottom,
      ),
      child: child,
    );
  }
}
