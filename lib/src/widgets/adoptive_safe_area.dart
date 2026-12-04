import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scaler.dart';
import '../core/adoptive_scope.dart';

/// An auto-padding safe area where all paddings can be dynamically customized.
///
/// Ensures top/bottom/left/right respect device cutouts (notches, punch holes,
/// status clusters) while guaranteeing minimum padding clearance and optionally
/// consuming applied padding via [MediaQuery.removePadding] to prevent double insets.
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

  /// When `true` (default), removes the applied system padding from descendant
  /// [MediaQuery] data so nested safe areas do not apply double insets.
  final bool consumePadding;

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
    this.consumePadding = true,
  });

  @override
  Widget build(BuildContext context) {
    final padding =
        AdoptiveScope.maybeOf(
          context,
          aspect: AdoptiveAspect.insets,
        )?.padding ??
        MediaQuery.paddingOf(context);

    final defaultH =
        minHorizontalPadding ?? AdoptiveScaler.minHorizontalPadding;
    final defaultV = minVerticalPadding ?? AdoptiveScaler.minVerticalPadding;

    final reqLeft = minLeft ?? defaultH;
    final reqRight = minRight ?? defaultH;
    final reqTop = minTop ?? defaultV;
    final reqBottom = minBottom ?? defaultV;

    final resolvedLeft = left ? math.max(padding.left, reqLeft) : 0.0;
    final resolvedRight = right ? math.max(padding.right, reqRight) : 0.0;
    final resolvedTop = top ? math.max(padding.top, reqTop) : 0.0;
    final resolvedBottom = bottom ? math.max(padding.bottom, reqBottom) : 0.0;

    Widget content = Padding(
      padding: EdgeInsets.only(
        left: resolvedLeft,
        right: resolvedRight,
        top: resolvedTop,
        bottom: resolvedBottom,
      ),
      child: child,
    );

    if (consumePadding) {
      content = MediaQuery.removePadding(
        context: context,
        removeLeft: left,
        removeRight: right,
        removeTop: top,
        removeBottom: bottom,
        child: content,
      );
    }

    return content;
  }
}

/// Identifies which pane an [AdoptiveKeyboardGuard] belongs to on horizontally folded devices.
enum AdoptiveInsetPane {
  /// Automatically applies keyboard insets unless placed in the leading pane of a horizontal fold.
  auto,

  /// Top/left pane — ignores bottom keyboard insets when horizontally folded.
  leading,

  /// Bottom/right pane — always respects bottom keyboard insets.
  trailing,
}

/// Applies bottom keyboard [viewInsets] without double-padding nested widgets.
///
/// On devices with a horizontal fold (top/bottom panes), setting [pane] to
/// [AdoptiveInsetPane.leading] leaves the upper pane unobstructed while the
/// virtual keyboard is open.
class AdoptiveKeyboardGuard extends StatelessWidget {
  final Widget child;
  final AdoptiveInsetPane pane;
  final Duration duration;
  final Curve curve;

  const AdoptiveKeyboardGuard({
    super.key,
    required this.child,
    this.pane = AdoptiveInsetPane.auto,
    this.duration = const Duration(milliseconds: 180),
    this.curve = Curves.easeOutCubic,
  });

  @override
  Widget build(BuildContext context) {
    final insetsMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.insets,
    );
    final foldMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );

    final viewInsets =
        insetsMetrics?.viewInsets ?? MediaQuery.viewInsetsOf(context);
    final foldAxis = foldMetrics?.foldAxis ?? AdoptiveFoldAxis.none;

    final shouldIgnoreForLeading =
        foldAxis == AdoptiveFoldAxis.horizontal &&
        pane == AdoptiveInsetPane.leading;

    final bottomInset = shouldIgnoreForLeading ? 0.0 : viewInsets.bottom;

    return MediaQuery.removeViewInsets(
      context: context,
      removeBottom: bottomInset > 0,
      child: AnimatedPadding(
        duration: duration,
        curve: curve,
        padding: EdgeInsets.only(bottom: bottomInset),
        child: child,
      ),
    );
  }
}
