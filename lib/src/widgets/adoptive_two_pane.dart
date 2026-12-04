import 'package:flutter/widgets.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scaler.dart';
import '../core/adoptive_scope.dart';
import '../core/hardware_detector.dart';

/// Which pane(s) [AdoptiveTwoPane] should render.
enum AdoptivePaneMode {
  /// Show both panes side-by-side (or stacked) when space or a hinge allows.
  both,

  /// Always show only the primary pane.
  primaryOnly,

  /// Always show only the secondary pane.
  secondaryOnly,
}

/// Optional custom layout builder used by [AdoptiveTwoPane] when no physical
/// fold seam is active.
typedef AdoptiveUnfoldedPaneBuilder = Widget Function(
  BuildContext context,
  Widget primary,
  Widget secondary,
);

/// Master-detail and dual-screen split layout that adapts to compact phones,
/// tablets, vertical book-style hinges, and horizontal tabletop/laptop hinges.
///
/// - On **compact screens (phones)**: Renders [primary], or [secondary] when
///   [showSecondaryOnCompact] is `true` or [paneMode] is [AdoptivePaneMode.secondaryOnly].
/// - On **vertical hinges (book-style)**: Aligns [primary] to the left of the
///   hinge and [secondary] to the right of the hinge, scoping each pane's
///   [MediaQuery] to only the edges it touches.
/// - On **horizontal hinges (tabletop/laptop)**: Automatically stacks [primary]
///   above the hinge and [secondary] below the hinge when [direction] is `null`,
///   isolating bottom keyboard `viewInsets` to the lower pane.
/// - On **unfolded tablets/desktops**: Uses [unfoldedBuilder] if provided, or
///   splits according to [primaryRatio] and [direction].
class AdoptiveTwoPane extends StatefulWidget {
  final Widget primary;
  final Widget secondary;
  final double? breakpoint;
  final double primaryRatio;
  final double? foldGutterWidth;
  final double? standardGutterWidth;
  final EdgeInsetsGeometry? padding;
  final bool showSecondaryOnCompact;

  /// Explicit split axis (`Axis.horizontal` for side-by-side, `Axis.vertical`
  /// for top-and-bottom). When `null` (default), automatically follows the
  /// active [AdoptiveFoldAxis] and defaults to `Axis.horizontal`.
  final Axis? direction;

  /// Controls pane visibility mode on compact or constrained viewports.
  final AdoptivePaneMode paneMode;

  /// Preserves [primary] and [secondary] widget state across single-pane to
  /// two-pane fold/unfold transitions.
  final bool preservePaneState;

  /// Optional custom builder used when no physical fold seam is active.
  final AdoptiveUnfoldedPaneBuilder? unfoldedBuilder;

  const AdoptiveTwoPane({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint,
    this.primaryRatio = 0.4,
    this.foldGutterWidth,
    this.standardGutterWidth,
    this.padding,
    this.showSecondaryOnCompact = false,
    this.direction,
    this.paneMode = AdoptivePaneMode.both,
    this.preservePaneState = true,
    this.unfoldedBuilder,
  });

  @override
  State<AdoptiveTwoPane> createState() => _AdoptiveTwoPaneState();
}

class _AdoptiveTwoPaneState extends State<AdoptiveTwoPane> {
  final GlobalKey _primaryKey = GlobalKey();
  final GlobalKey _secondaryKey = GlobalKey();

  Widget _wrapPrimary() => widget.preservePaneState
      ? KeyedSubtree(key: _primaryKey, child: widget.primary)
      : widget.primary;

  Widget _wrapSecondary() => widget.preservePaneState
      ? KeyedSubtree(key: _secondaryKey, child: widget.secondary)
      : widget.secondary;

  MediaQueryData _scopePaneMediaQuery(
    MediaQueryData base, {
    required Rect paneRect,
    required bool removeLeft,
    required bool removeRight,
    required bool removeTop,
    required bool removeBottom,
    required bool removeBottomViewInsets,
  }) {
    var scoped = base.removePadding(
      removeLeft: removeLeft,
      removeRight: removeRight,
      removeTop: removeTop,
      removeBottom: removeBottom,
    );
    if (removeBottomViewInsets) {
      scoped = scoped.removeViewInsets(removeBottom: true);
    }
    final overlappingFeatures = base.displayFeatures
        .where((f) => f.bounds.overlaps(paneRect))
        .toList(growable: false);
    return scoped.copyWith(displayFeatures: overlappingFeatures);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final foldMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );
    final hinge =
        foldMetrics?.hingeBounds ?? HardwareDetector.getHingeBounds(context);
    final foldAxis =
        foldMetrics?.foldAxis ?? HardwareDetector.getFoldAxis(context);
    final hasActiveFold =
        hinge != null && (hinge.width > 0 || hinge.height > 0);
    final effectiveBreakpoint =
        widget.breakpoint ?? AdoptiveScaler.compactBreakpoint;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;
        final totalHeight = constraints.maxHeight;

        if (widget.paneMode == AdoptivePaneMode.primaryOnly) {
          return _applyPadding(_wrapPrimary());
        }
        if (widget.paneMode == AdoptivePaneMode.secondaryOnly) {
          return _applyPadding(_wrapSecondary());
        }

        if (!hasActiveFold && widget.unfoldedBuilder != null) {
          return _applyPadding(
            widget.unfoldedBuilder!(context, _wrapPrimary(), _wrapSecondary()),
          );
        }

        // Compact phone view without an active hinge
        if (totalWidth < effectiveBreakpoint && !hasActiveFold) {
          final content = widget.showSecondaryOnCompact
              ? _wrapSecondary()
              : _wrapPrimary();
          return _applyPadding(content);
        }

        final effectiveDirection =
            widget.direction ??
            (foldAxis == AdoptiveFoldAxis.horizontal
                ? Axis.vertical
                : Axis.horizontal);

        final defaultFoldGutter = widget.foldGutterWidth ?? 24.0;
        final defaultStdGutter =
            widget.standardGutterWidth ?? AdoptiveScaler.minMargin;

        if (effectiveDirection == Axis.vertical) {
          final gutter = hasActiveFold
              ? (hinge.height > 0 ? hinge.height : defaultFoldGutter)
              : defaultStdGutter;
          final hasBoundedHeight = totalHeight.isFinite;
          final double primaryHeight = hasActiveFold && hinge.top > 0
              ? hinge.top.clamp(0.0, hasBoundedHeight ? totalHeight : hinge.top)
              : (hasBoundedHeight
                    ? (totalHeight - gutter).clamp(0.0, totalHeight) *
                          widget.primaryRatio
                    : 0.0);

          final safeHeight = hasBoundedHeight
              ? totalHeight
              : mediaQuery.size.height;
          final topRect = Rect.fromLTWH(0, 0, totalWidth, primaryHeight);
          final bottomTop = primaryHeight + gutter;
          final bottomRect = Rect.fromLTWH(
            0,
            bottomTop,
            totalWidth,
            (safeHeight - bottomTop).clamp(0.0, safeHeight),
          );

          final topChild = MediaQuery(
            data: _scopePaneMediaQuery(
              mediaQuery,
              paneRect: topRect,
              removeLeft: false,
              removeRight: false,
              removeTop: false,
              removeBottom: true,
              removeBottomViewInsets: true,
            ),
            child: _wrapPrimary(),
          );
          final bottomChild = MediaQuery(
            data: _scopePaneMediaQuery(
              mediaQuery,
              paneRect: bottomRect,
              removeLeft: false,
              removeRight: false,
              removeTop: true,
              removeBottom: false,
              removeBottomViewInsets: false,
            ),
            child: _wrapSecondary(),
          );

          final Widget layout = hasBoundedHeight
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: primaryHeight, child: topChild),
                    SizedBox(height: gutter),
                    Expanded(child: bottomChild),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    topChild,
                    SizedBox(height: gutter),
                    bottomChild,
                  ],
                );

          return _applyPadding(layout);
        }

        // Horizontal split (side-by-side)
        final gutter = hasActiveFold
            ? (hinge.width > 0 ? hinge.width : defaultFoldGutter)
            : defaultStdGutter;

        final availableWidth = (totalWidth - gutter).clamp(0.0, totalWidth);
        final primaryWidth = hasActiveFold && hinge.left > 0
            ? hinge.left.clamp(0.0, availableWidth)
            : availableWidth * widget.primaryRatio;

        final safeHeight = totalHeight.isFinite
            ? totalHeight
            : mediaQuery.size.height;
        final leftRect = Rect.fromLTWH(0, 0, primaryWidth, safeHeight);
        final rightLeft = primaryWidth + gutter;
        final rightRect = Rect.fromLTWH(
          rightLeft,
          0,
          (totalWidth - rightLeft).clamp(0.0, totalWidth),
          safeHeight,
        );

        final leftChild = MediaQuery(
          data: _scopePaneMediaQuery(
            mediaQuery,
            paneRect: leftRect,
            removeLeft: false,
            removeRight: true,
            removeTop: false,
            removeBottom: false,
            removeBottomViewInsets: false,
          ),
          child: _wrapPrimary(),
        );
        final rightChild = MediaQuery(
          data: _scopePaneMediaQuery(
            mediaQuery,
            paneRect: rightRect,
            removeLeft: true,
            removeRight: false,
            removeTop: false,
            removeBottom: false,
            removeBottomViewInsets: false,
          ),
          child: _wrapSecondary(),
        );

        final layout = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: primaryWidth, child: leftChild),
            SizedBox(width: gutter),
            Expanded(child: rightChild),
          ],
        );

        return _applyPadding(layout);
      },
    );
  }

  Widget _applyPadding(Widget child) {
    if (widget.padding == null) return child;
    return Padding(padding: widget.padding!, child: child);
  }
}
