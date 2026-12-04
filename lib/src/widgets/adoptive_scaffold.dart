// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scaler.dart';
import '../core/adoptive_scope.dart';
import '../core/hardware_detector.dart';
import 'adoptive_box.dart';
import 'adoptive_safe_area.dart';

/// Edge-safe, fold-safe, and state-preserving Scaffold.
///
/// Supports:
/// - Automatic navigation shifting from a bottom bar on compact screens to a
///   side [NavigationRail] (or custom rail) when unfolded or on larger screens.
/// - Seamless state preservation for [body] (text inputs, scroll offsets, and
///   controllers) across fold, unfold, and orientation changes.
/// - Dynamic safe-area padding and optional [AdoptiveBox] width clamping.
class AdoptiveScaffold extends StatefulWidget {
  final PreferredSizeWidget? appBar;
  final Widget? body;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final Color? backgroundColor;
  final bool wrapWithSafeArea;
  final bool wrapWithAdoptiveBox;
  final bool allowStretch;
  final double? maxContentWidth;
  final double? minHorizontalPadding;
  final double? minVerticalPadding;
  final EdgeInsetsGeometry? bodyPadding;

  /// Optional adaptive destinations that render as a [NavigationBar] on compact
  /// screens and shift to a side [NavigationRail] when unfolded or expanded.
  final List<NavigationDestination>? navigationDestinations;

  /// Active destination index for [navigationDestinations].
  final int selectedIndex;

  /// Callback when a destination is selected.
  final ValueChanged<int>? onDestinationSelected;

  /// Optional custom side navigation builder used when [showNavigationRail] is active.
  final Widget Function(
    BuildContext context,
    int selectedIndex,
    ValueChanged<int>? onDestinationSelected,
  )?
  navigationRailBuilder;

  /// Optional custom bottom navigation builder used on compact screens.
  final Widget Function(
    BuildContext context,
    int selectedIndex,
    ValueChanged<int>? onDestinationSelected,
  )?
  bottomNavigationBarBuilder;

  /// Width threshold at which navigation shifts from bottom bar to side rail.
  /// Defaults to [AdoptiveScaler.compactBreakpoint].
  final double? railBreakpoint;

  /// Width threshold at which the default [NavigationRail] becomes extended.
  /// Defaults to [AdoptiveScaler.expandedBreakpoint].
  final double? extendedRailBreakpoint;

  /// Preserves [body] widget state (scroll positions, text fields, controllers)
  /// across fold/unfold and navigation layout transitions.
  final bool preserveBodyState;

  const AdoptiveScaffold({
    super.key,
    this.appBar,
    this.body,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.drawer,
    this.backgroundColor,
    this.wrapWithSafeArea = true,
    this.wrapWithAdoptiveBox = false,
    this.allowStretch = false,
    this.maxContentWidth,
    this.minHorizontalPadding,
    this.minVerticalPadding,
    this.bodyPadding,
    this.navigationDestinations,
    this.selectedIndex = 0,
    this.onDestinationSelected,
    this.navigationRailBuilder,
    this.bottomNavigationBarBuilder,
    this.railBreakpoint,
    this.extendedRailBreakpoint,
    this.preserveBodyState = true,
  });

  @override
  State<AdoptiveScaffold> createState() => _AdoptiveScaffoldState();
}

class _AdoptiveScaffoldState extends State<AdoptiveScaffold> {
  final GlobalKey _bodyKey = GlobalKey();

  Widget? _buildBodyContent(BuildContext context) {
    Widget? content = widget.body;
    if (content == null) return null;

    if (widget.preserveBodyState) {
      content = KeyedSubtree(key: _bodyKey, child: content);
    }

    if (widget.bodyPadding != null) {
      content = Padding(padding: widget.bodyPadding!, child: content);
    }

    if (widget.wrapWithAdoptiveBox) {
      content = AdoptiveBox(
        allowStretch: widget.allowStretch,
        maxContentWidth:
            widget.maxContentWidth ?? AdoptiveScaler.maxContentWidth,
        child: content,
      );
    }

    if (widget.wrapWithSafeArea) {
      content = AdoptiveSafeArea(
        minHorizontalPadding: widget.minHorizontalPadding,
        minVerticalPadding: widget.minVerticalPadding,
        child: content,
      );
    }

    return content;
  }

  Widget? _buildBottomBar(BuildContext context) {
    if (widget.bottomNavigationBarBuilder != null) {
      return widget.bottomNavigationBarBuilder!(
        context,
        widget.selectedIndex,
        widget.onDestinationSelected,
      );
    }
    if (widget.bottomNavigationBar != null) {
      return widget.bottomNavigationBar;
    }
    final destinations = widget.navigationDestinations;
    if (destinations == null || destinations.length < 2) {
      return null;
    }
    return NavigationBar(
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      destinations: destinations,
    );
  }

  Widget? _buildSideRail(BuildContext context, double width) {
    if (widget.navigationRailBuilder != null) {
      return widget.navigationRailBuilder!(
        context,
        widget.selectedIndex,
        widget.onDestinationSelected,
      );
    }
    final destinations = widget.navigationDestinations;
    if (destinations == null || destinations.length < 2) {
      return null;
    }

    final extendedThreshold =
        widget.extendedRailBreakpoint ?? AdoptiveScaler.expandedBreakpoint;
    final extended = width >= extendedThreshold;

    return NavigationRail(
      extended: extended,
      selectedIndex: widget.selectedIndex,
      onDestinationSelected: widget.onDestinationSelected,
      destinations: destinations
          .map(
            (d) => NavigationRailDestination(
              icon: d.icon,
              selectedIcon: d.selectedIcon ?? d.icon,
              label: Text(d.label),
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sizeData = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.size,
    );
    final width = sizeData?.size.width ?? MediaQuery.sizeOf(context).width;
    final foldData = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );
    final hasFold =
        foldData?.hasFold ?? HardwareDetector.hasFoldOrHinge(context);
    final stripEdge =
        foldData?.stripEdge ?? HardwareDetector.getStripEdge(context);

    final hasAdaptiveNav =
        widget.navigationDestinations != null ||
        widget.navigationRailBuilder != null ||
        widget.bottomNavigationBarBuilder != null;

    final effectiveRailBreakpoint =
        widget.railBreakpoint ?? AdoptiveScaler.compactBreakpoint;
    final useSideRail =
        hasAdaptiveNav &&
        (width >= effectiveRailBreakpoint ||
            hasFold ||
            stripEdge != AdoptiveStripEdge.none);

    final content = _buildBodyContent(context);
    final sideRail = useSideRail ? _buildSideRail(context, width) : null;
    final bottomBar = useSideRail ? null : _buildBottomBar(context);

    Widget? scaffoldBody = content;
    if (sideRail != null) {
      final isTrailing = stripEdge == AdoptiveStripEdge.trailing;
      final railWithSafeArea = SafeArea(
        left: !isTrailing,
        right: isTrailing,
        child: sideRail,
      );
      final bodySlot = Expanded(
        child: MediaQuery.removePadding(
          context: context,
          removeLeft: !isTrailing,
          removeRight: isTrailing,
          child: content ?? const SizedBox.shrink(),
        ),
      );
      scaffoldBody = Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: isTrailing
            ? [
                bodySlot,
                const VerticalDivider(thickness: 1, width: 1),
                railWithSafeArea,
              ]
            : [
                railWithSafeArea,
                const VerticalDivider(thickness: 1, width: 1),
                bodySlot,
              ],
      );
    }

    return Scaffold(
      appBar: widget.appBar,
      body: scaffoldBody,
      floatingActionButton: widget.floatingActionButton,
      bottomNavigationBar: bottomBar,
      drawer: widget.drawer,
      backgroundColor: widget.backgroundColor,
    );
  }
}
