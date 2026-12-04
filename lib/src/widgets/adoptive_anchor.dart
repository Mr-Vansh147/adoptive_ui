// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scope.dart';
import '../core/hardware_detector.dart';

/// Semantic role of a route or dialog used to pick a corner `anchorPoint`
/// for `showDialog`, `showModalBottomSheet`, `showGeneralDialog`, or
/// `DisplayFeatureSubScreen`.
///
/// - Across a vertical fold, both [content] and [controls] target the trailing half
///   (respecting [Directionality]).
/// - Across a horizontal fold, [content] targets the upper half and [controls]
///   targets the lower half.
enum AdoptiveDialogRole {
  /// Alerts, confirmations, or reading dialogs.
  content,

  /// Action sheets, pickers, or media controls.
  controls;

  /// Resolves the window-corner [Offset] for `anchorPoint` in [context].
  Offset resolvePoint(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final dx = isRtl ? 0.0 : double.maxFinite;
    final dy = switch (this) {
      content => 0.0,
      controls => double.maxFinite,
    };
    return Offset(dx, dy);
  }
}

/// Which pane of a spanned foldable display an [AdoptivePaneOverlay] or dialog targets.
enum AdoptiveTargetPane {
  /// Automatically picks the best unobstructed pane (e.g., the leading/top pane
  /// when horizontally folded with a visible keyboard).
  auto,

  /// Targets the leading pane (left for vertical seam, top for horizontal seam).
  leading,

  /// Targets the trailing pane (right for vertical seam, bottom for horizontal seam).
  trailing;

  /// Resolves a window-corner [Offset] suitable for `anchorPoint` on
  /// `showDialog`, `showModalBottomSheet`, or `DisplayFeatureSubScreen`.
  Offset resolveAnchorPoint(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    return switch (this) {
      auto => Offset(isRtl ? 0.0 : double.maxFinite, 0.0),
      leading => Offset(isRtl ? double.maxFinite : 0.0, 0.0),
      trailing => Offset(isRtl ? 0.0 : double.maxFinite, double.maxFinite),
    };
  }
}

/// Positions and constrains overlays, alerts, popovers, or media controls
/// within a single unobstructed pane of a foldable or dual-screen device so
/// they never straddle a physical hinge or crease.
class AdoptivePaneOverlay extends StatelessWidget {
  final Widget child;

  /// Target pane when the device is spanned across a hinge.
  final AdoptiveTargetPane pane;

  /// Alignment of [child] inside the resolved pane.
  final AlignmentGeometry alignment;

  /// Optional padding inside the resolved pane.
  final EdgeInsetsGeometry? padding;

  const AdoptivePaneOverlay({
    super.key,
    required this.child,
    this.pane = AdoptiveTargetPane.auto,
    this.alignment = Alignment.center,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final foldMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );
    final insetsMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.insets,
    );
    final sizeMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.size,
    );

    final size = sizeMetrics?.size ?? MediaQuery.sizeOf(context);
    final viewInsets =
        insetsMetrics?.viewInsets ?? MediaQuery.viewInsetsOf(context);
    var splitRegions =
        foldMetrics?.splitRegions ?? HardwareDetector.getSplitRegions(context);
    final stripEdge =
        foldMetrics?.stripEdge ?? HardwareDetector.getStripEdge(context);

    // Fallback for dual-screen displays where a side strip is present on a wide
    // unfolded window without explicit DisplayFeature hinge bounds.
    if (splitRegions == null &&
        stripEdge != AdoptiveStripEdge.none &&
        size.width >= 600.0) {
      final half = size.width / 2;
      splitRegions = AdoptiveSplitRegions(
        leading: Rect.fromLTWH(0, 0, half, size.height),
        trailing: Rect.fromLTWH(half, 0, half, size.height),
        seam: Rect.fromLTWH(half, 0, 0, size.height),
        axis: AdoptiveFoldAxis.vertical,
      );
    }

    if (splitRegions == null) {
      Widget content = Align(alignment: alignment, child: child);
      if (padding != null) {
        content = Padding(padding: padding!, child: content);
      }
      return content;
    }

    final resolvedPane = _resolvePane(pane, splitRegions, viewInsets);
    final targetRect = resolvedPane == AdoptiveTargetPane.trailing
        ? splitRegions.trailing
        : splitRegions.leading;

    final leftInset = targetRect.left;
    final topInset = targetRect.top;
    final rightInset = (size.width - targetRect.right).clamp(0.0, size.width);
    final bottomInset = (size.height - targetRect.bottom).clamp(
      0.0,
      size.height,
    );

    Widget content = Align(alignment: alignment, child: child);
    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
        leftInset,
        topInset,
        rightInset,
        bottomInset,
      ),
      child: content,
    );
  }

  AdoptiveTargetPane _resolvePane(
    AdoptiveTargetPane requested,
    AdoptiveSplitRegions regions,
    EdgeInsets viewInsets,
  ) {
    if (requested != AdoptiveTargetPane.auto) {
      return requested;
    }
    if (regions.axis == AdoptiveFoldAxis.horizontal && viewInsets.bottom > 0) {
      return AdoptiveTargetPane.leading;
    }
    return AdoptiveTargetPane.leading;
  }
}

/// Shows a dialog anchored cleanly within a single pane on foldable/dual-screen
/// devices so it never straddles a physical hinge or crease.
Future<T?> showAdoptivePaneDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  AdoptiveTargetPane pane = AdoptiveTargetPane.auto,
  AlignmentGeometry alignment = Alignment.center,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
}) {
  return showDialog<T>(
    context: context,
    anchorPoint: pane.resolveAnchorPoint(context),
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    builder: (dialogContext) => AdoptivePaneOverlay(
      pane: pane,
      alignment: alignment,
      child: builder(dialogContext),
    ),
  );
}
