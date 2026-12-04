import 'package:flutter/widgets.dart';

import '../core/adoptive_data.dart';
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
/// - Tracks its exact window origin across builds, resizes, [Scrollable] moves,
///   and [ModalRoute] transitions so it works accurately below an app bar,
///   beside a side rail, or inside a [PageView].
/// - On **vertical or horizontal hinges** that cross this widget with room on
///   both sides: places [primary] and [secondary] on either side (respecting
///   [Directionality] for RTL), leaving the hinge empty and scoping each pane's
///   [MediaQuery] to only the edges it touches and overlapping display features.
/// - When no fold crosses this widget: uses [unfoldedBuilder] if provided,
///   or switches between single-pane and ratio-split layouts using [breakpoint].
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

  /// Optional custom builder used when no physical fold seam crosses this widget.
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
  final GlobalKey _primaryKey = GlobalKey(
    debugLabel: 'AdoptiveTwoPane.primary',
  );
  final GlobalKey _secondaryKey = GlobalKey(
    debugLabel: 'AdoptiveTwoPane.secondary',
  );

  Widget _wrapPrimary() => widget.preservePaneState
      ? KeyedSubtree(key: _primaryKey, child: widget.primary)
      : widget.primary;

  Widget _wrapSecondary() => widget.preservePaneState
      ? KeyedSubtree(key: _secondaryKey, child: widget.secondary)
      : widget.secondary;

  @override
  Widget build(BuildContext context) {
    final foldMetrics = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );
    final hinge =
        foldMetrics?.hingeBounds ?? HardwareDetector.getHingeBounds(context);
    final foldAxis =
        foldMetrics?.foldAxis ?? HardwareDetector.getFoldAxis(context);

    final primary = _wrapPrimary();
    final secondary = _wrapSecondary();

    if (widget.paneMode == AdoptivePaneMode.primaryOnly) {
      return _applyPadding(primary);
    }
    if (widget.paneMode == AdoptivePaneMode.secondaryOnly) {
      return _applyPadding(secondary);
    }

    return _applyPadding(
      _WindowLayoutBuilder(
        tracksOrigin: hinge != null && foldAxis != AdoptiveFoldAxis.none,
        builder: (context, origin, size) {
          final localFold = _findLocalFold(
            hinge,
            foldAxis,
            origin: origin,
            size: size,
          );

          if (localFold != null) {
            return _SplitPanes(
              origin: origin,
              size: size,
              fold: localFold.rect,
              axis: localFold.axis,
              primary: primary,
              secondary: secondary,
            );
          }

          if (widget.unfoldedBuilder != null) {
            return widget.unfoldedBuilder!(context, primary, secondary);
          }

          return _buildUnfoldedFallback(context, size, primary, secondary);
        },
      ),
    );
  }

  Widget _buildUnfoldedFallback(
    BuildContext context,
    Size size,
    Widget primary,
    Widget secondary,
  ) {
    final config = AdoptiveScope.configOf(context);
    final effectiveBreakpoint = widget.breakpoint ?? config.compactBreakpoint;
    final totalWidth = size.width;
    final totalHeight = size.height;

    if (totalWidth.isFinite && totalWidth < effectiveBreakpoint) {
      return widget.showSecondaryOnCompact ? secondary : primary;
    }

    final effectiveDirection = widget.direction ?? Axis.horizontal;
    final gutter = widget.standardGutterWidth ?? config.defaultGutterWidth;

    if (effectiveDirection == Axis.vertical) {
      final hasBoundedHeight = totalHeight.isFinite;
      if (!hasBoundedHeight) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            primary,
            SizedBox(height: gutter),
            secondary,
          ],
        );
      }
      final primaryHeight =
          (totalHeight - gutter).clamp(0.0, totalHeight) * widget.primaryRatio;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: primaryHeight, child: primary),
          SizedBox(height: gutter),
          Expanded(child: secondary),
        ],
      );
    }

    final availableWidth = (totalWidth - gutter).clamp(0.0, totalWidth);
    final primaryWidth = availableWidth * widget.primaryRatio;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(width: primaryWidth, child: primary),
        SizedBox(width: gutter),
        Expanded(child: secondary),
      ],
    );
  }

  static _LocalFold? _findLocalFold(
    Rect? hinge,
    AdoptiveFoldAxis foldAxis, {
    required Offset origin,
    required Size size,
  }) {
    if (hinge == null || foldAxis == AdoptiveFoldAxis.none || !size.isFinite) {
      return null;
    }

    final bounds = Offset.zero & size;
    final fold = hinge.shift(-origin);
    final axis = foldAxis == AdoptiveFoldAxis.vertical
        ? Axis.vertical
        : Axis.horizontal;

    final hasRoomOnBothSides = switch (axis) {
      Axis.vertical => fold.left > bounds.left && fold.right < bounds.right,
      Axis.horizontal => fold.top > bounds.top && fold.bottom < bounds.bottom,
    };

    if (!fold.overlaps(bounds) || !hasRoomOnBothSides) {
      return null;
    }

    return (rect: fold.intersect(bounds), axis: axis);
  }

  Widget _applyPadding(Widget child) {
    if (widget.padding == null) return child;
    return Padding(padding: widget.padding!, child: child);
  }
}

typedef _LocalFold = ({Rect rect, Axis axis});

class _WindowLayoutBuilder extends StatefulWidget {
  const _WindowLayoutBuilder({
    required this.tracksOrigin,
    required this.builder,
  });

  final bool tracksOrigin;
  final Widget Function(BuildContext context, Offset origin, Size size) builder;

  @override
  State<_WindowLayoutBuilder> createState() => _WindowLayoutBuilderState();
}

class _WindowLayoutBuilderState extends State<_WindowLayoutBuilder> {
  var _origin = Offset.zero;
  ScrollPosition? _scrollPosition;
  ModalRoute<Object?>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final scrollPosition = Scrollable.maybeOf(context)?.position;
    if (scrollPosition != _scrollPosition) {
      _scrollPosition?.removeListener(_scheduleOriginUpdate);
      _scrollPosition = scrollPosition?..addListener(_scheduleOriginUpdate);
    }

    final route = ModalRoute.of(context);
    if (route != _route) {
      _updateRouteListeners(_route, add: false);
      _updateRouteListeners(route, add: true);
      _route = route;
    }
  }

  @override
  void dispose() {
    _scrollPosition?.removeListener(_scheduleOriginUpdate);
    _updateRouteListeners(_route, add: false);
    super.dispose();
  }

  void _updateRouteListeners(ModalRoute<Object?>? route, {required bool add}) {
    for (final animation in [route?.animation, route?.secondaryAnimation]) {
      if (add) {
        animation?.addStatusListener(_onRouteStatusChanged);
      } else {
        animation?.removeStatusListener(_onRouteStatusChanged);
      }
    }
  }

  void _onRouteStatusChanged(AnimationStatus status) => _scheduleOriginUpdate();

  void _scheduleOriginUpdate() {
    if (widget.tracksOrigin) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _updateOrigin());
    }
  }

  void _updateOrigin() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;

    final origin = _measureOrigin(box);
    if (origin.isFinite && origin != _origin) {
      setState(() => _origin = origin);
    }
  }

  Offset _measureOrigin(RenderBox box) {
    final route = _route;
    final isRouteResting =
        (route?.animation?.isCompleted ?? true) &&
        (route?.secondaryAnimation?.isDismissed ?? true);
    final page = route?.subtreeContext?.findRenderObject();
    final overlay = route?.navigator?.overlay?.context.findRenderObject();
    if (isRouteResting || page is! RenderBox || overlay is! RenderBox) {
      return box.localToGlobal(Offset.zero);
    }

    return overlay.localToGlobal(Offset.zero) +
        box.localToGlobal(Offset.zero, ancestor: page);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _scheduleOriginUpdate();
      return widget.builder(context, _origin, constraints.biggest);
    },
  );
}

class _SplitPanes extends StatelessWidget {
  const _SplitPanes({
    required this.origin,
    required this.size,
    required this.fold,
    required this.axis,
    required this.primary,
    required this.secondary,
  });

  final Offset origin;
  final Size size;
  final Rect fold;
  final Axis axis;
  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bounds = Offset.zero & size;

    final (leading, trailing) = switch (axis) {
      Axis.vertical => (
        Rect.fromLTRB(bounds.left, bounds.top, fold.left, bounds.bottom),
        Rect.fromLTRB(fold.right, bounds.top, bounds.right, bounds.bottom),
      ),
      Axis.horizontal => (
        Rect.fromLTRB(bounds.left, bounds.top, bounds.right, fold.top),
        Rect.fromLTRB(bounds.left, fold.bottom, bounds.right, bounds.bottom),
      ),
    };

    final isPrimaryOnRight =
        axis == Axis.vertical &&
        Directionality.of(context) == TextDirection.rtl;
    final (primaryRect, secondaryRect) = isPrimaryOnRight
        ? (trailing, leading)
        : (leading, trailing);

    return Stack(
      children: [
        _buildPane(
          mediaQuery,
          pane: primaryRect,
          bounds: bounds,
          child: primary,
        ),
        _buildPane(
          mediaQuery,
          pane: secondaryRect,
          bounds: bounds,
          child: secondary,
        ),
      ],
    );
  }

  Widget _buildPane(
    MediaQueryData mediaQuery, {
    required Rect pane,
    required Rect bounds,
    required Widget child,
  }) {
    final removeLeft = pane.left > bounds.left;
    final removeTop = pane.top > bounds.top;
    final removeRight = pane.right < bounds.right;
    final removeBottom = pane.bottom < bounds.bottom;

    final displayFeatures = mediaQuery.displayFeatures
        .where((feature) => feature.bounds.shift(-origin).overlaps(pane))
        .toList(growable: false);

    return Positioned.fromRect(
      rect: pane,
      child: MediaQuery(
        data: mediaQuery
            .removePadding(
              removeLeft: removeLeft,
              removeTop: removeTop,
              removeRight: removeRight,
              removeBottom: removeBottom,
            )
            .removeViewInsets(
              removeLeft: removeLeft,
              removeTop: removeTop,
              removeRight: removeRight,
              removeBottom: removeBottom,
            )
            .copyWith(displayFeatures: displayFeatures),
        child: child,
      ),
    );
  }
}
