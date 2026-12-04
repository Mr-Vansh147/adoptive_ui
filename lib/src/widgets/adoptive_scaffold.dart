import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scaler.dart';
import '../core/adoptive_scope.dart';
import '../core/hardware_detector.dart';
import 'adoptive_box.dart';
import 'adoptive_safe_area.dart';

/// Where an [AdoptiveScaffold] places its navigation.
enum AdoptiveNavigationPlacement {
  /// Along the bottom edge of the window.
  bottom,

  /// In a strip along the left edge.
  left,

  /// In a strip along the right edge.
  right;

  /// The layout axis corresponding to this placement.
  Axis get axis => switch (this) {
    bottom => Axis.horizontal,
    left || right => Axis.vertical,
  };
}

/// Builds the navigation widget of an [AdoptiveScaffold] for [placement],
/// with a [context] carrying the [MediaQuery] insets for that navigation area.
typedef AdoptiveNavigationBuilder = Widget Function(
  BuildContext context,
  AdoptiveNavigationPlacement placement,
);

/// Edge-safe, fold-safe, and state-preserving Scaffold.
///
/// Supports:
/// - Custom navigation via [navigationBuilder] (receiving [AdoptiveNavigationPlacement]
///   and scoped [MediaQuery] insets) or Material 3 [navigationDestinations].
/// - Automatic side-strip placement (`left` / `right`) on foldable displays and
///   wide screens, including RTL support and camera/status-cluster clearances.
/// - Continuous state preservation for [body] across every pose using a stable
///   [CustomMultiChildLayout] tree.
/// - Smart keyboard handling via [resizeToAvoidBottomInset].
class AdoptiveScaffold extends StatefulWidget {
  /// Default width of a side navigation strip when no room is reserved by the OS.
  static const double defaultVerticalBarWidth = 84.0;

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

  /// Custom adaptive navigation builder placed along the bottom edge or in a
  /// side strip depending on the active [AdoptiveNavigationPlacement].
  final AdoptiveNavigationBuilder? navigationBuilder;

  /// Optional adaptive destinations that render as a [NavigationBar] on compact
  /// screens and shift to a side [NavigationRail] when unfolded or expanded.
  final List<NavigationDestination>? navigationDestinations;

  /// Active destination index for [navigationDestinations].
  final int selectedIndex;

  /// Callback when a destination is selected.
  final ValueChanged<int>? onDestinationSelected;

  /// Optional custom side navigation builder used when side placement is active.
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

  /// Width threshold at which [navigationDestinations] shifts from bottom bar
  /// to side rail when no physical strip is present. Defaults to
  /// [AdoptiveScaler.compactBreakpoint].
  final double? railBreakpoint;

  /// Width threshold at which the default [NavigationRail] becomes extended.
  /// Defaults to [AdoptiveScaler.expandedBreakpoint].
  final double? extendedRailBreakpoint;

  /// Overrides automatic strip detection from `viewPadding`.
  final bool? detectStrip;

  /// Width of the side strip on the edge of [AdoptiveStripEdge] when the
  /// window has not reserved room for it, or `null` to keep navigation at the bottom.
  final double? verticalBarWidth;

  /// Whether [body] reaches behind bottom navigation covered by the virtual
  /// keyboard; when `false`, [body] stays above the navigation.
  final bool resizeToAvoidBottomInset;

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
    this.navigationBuilder,
    this.navigationDestinations,
    this.selectedIndex = 0,
    this.onDestinationSelected,
    this.navigationRailBuilder,
    this.bottomNavigationBarBuilder,
    this.railBreakpoint,
    this.extendedRailBreakpoint,
    this.detectStrip,
    this.verticalBarWidth = defaultVerticalBarWidth,
    this.resizeToAvoidBottomInset = true,
    this.preserveBodyState = true,
  });

  @override
  State<AdoptiveScaffold> createState() => _AdoptiveScaffoldState();
}

class _AdoptiveScaffoldState extends State<AdoptiveScaffold> {
  final GlobalKey _bodyKey = GlobalKey();

  Widget _buildBodyContent(BuildContext context) {
    Widget? content = widget.body;
    if (content == null) return const SizedBox.shrink();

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

  Widget? _buildDefaultNavigation(
    BuildContext context,
    AdoptiveNavigationPlacement placement,
    double width,
    double? stripWidth,
  ) {
    if (widget.navigationBuilder != null) {
      return widget.navigationBuilder!(context, placement);
    }

    if (placement == AdoptiveNavigationPlacement.bottom) {
      if (widget.bottomNavigationBarBuilder != null) {
        return widget.bottomNavigationBarBuilder!(
          context,
          widget.selectedIndex,
          widget.onDestinationSelected,
        );
      }
      final destinations = widget.navigationDestinations;
      if (destinations == null || destinations.length < 2) return null;
      return NavigationBar(
        selectedIndex: widget.selectedIndex,
        onDestinationSelected: widget.onDestinationSelected,
        destinations: destinations,
      );
    }

    if (widget.navigationRailBuilder != null) {
      return widget.navigationRailBuilder!(
        context,
        widget.selectedIndex,
        widget.onDestinationSelected,
      );
    }
    final destinations = widget.navigationDestinations;
    if (destinations == null || destinations.length < 2) return null;

    final extendedThreshold =
        widget.extendedRailBreakpoint ?? AdoptiveScaler.expandedBreakpoint;
    final extended =
        width >= extendedThreshold && (stripWidth == null || stripWidth >= 200);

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

  AdoptiveStripMetrics? _resolveStrip(
    BuildContext context,
    MediaQueryData mediaQuery,
    AdoptiveStripEdge stripEdge,
    AdoptiveStripMetrics? detectedStrip,
    bool hasAdaptiveNav,
    bool hasFold,
  ) {
    if (widget.detectStrip != false && detectedStrip != null) {
      return detectedStrip;
    }

    final direction = Directionality.of(context);
    var side = switch ((stripEdge, direction)) {
      (AdoptiveStripEdge.none, _) => null,
      (AdoptiveStripEdge.leading, TextDirection.ltr) ||
      (AdoptiveStripEdge.trailing, TextDirection.rtl) => AdoptiveStripSide.left,
      (AdoptiveStripEdge.leading, TextDirection.rtl) ||
      (
        AdoptiveStripEdge.trailing,
        TextDirection.ltr,
      ) => AdoptiveStripSide.right,
    };

    final effectiveRailBreakpoint =
        widget.railBreakpoint ?? AdoptiveScaler.compactBreakpoint;
    final effectiveSize =
        AdoptiveScope.maybeOf(context, aspect: AdoptiveAspect.size)?.size ??
        mediaQuery.size;
    final isWideOrFolded =
        hasAdaptiveNav &&
        (effectiveSize.width >= effectiveRailBreakpoint || hasFold);

    if (side == null && isWideOrFolded && widget.navigationBuilder == null) {
      side = direction == TextDirection.rtl
          ? AdoptiveStripSide.right
          : AdoptiveStripSide.left;
    }

    final barWidth = widget.verticalBarWidth;
    if (side == null || barWidth == null) return null;

    // Avoid creating a synthetic vertical bar if a top notch/status inset is present
    // while no physical strip was reported.
    if (stripEdge != AdoptiveStripEdge.none && mediaQuery.viewPadding.top > 0) {
      return null;
    }

    final size = mediaQuery.size;
    return AdoptiveStripMetrics(
      side: side,
      rect: switch (side) {
        AdoptiveStripSide.left => Rect.fromLTWH(0, 0, barWidth, size.height),
        AdoptiveStripSide.right => Rect.fromLTWH(
          size.width - barWidth,
          0,
          barWidth,
          size.height,
        ),
      },
      topClearance: mediaQuery.viewPadding.top,
      bottomClearance: mediaQuery.viewPadding.bottom,
    );
  }

  MediaQueryData _getBottomData(MediaQueryData mediaQuery) {
    final data = mediaQuery.removePadding(removeTop: true);
    final keepsBottomInset =
        !widget.resizeToAvoidBottomInset && mediaQuery.viewInsets.bottom > 0;

    return keepsBottomInset
        ? data.copyWith(
            padding: data.padding.copyWith(bottom: data.viewPadding.bottom),
          )
        : data;
  }

  MediaQueryData _getStripData(
    MediaQueryData mediaQuery,
    AdoptiveStripMetrics strip,
  ) {
    final padding = EdgeInsets.only(
      top: math.max(strip.topClearance, mediaQuery.viewPadding.top),
      bottom: math.max(strip.bottomClearance, mediaQuery.viewPadding.bottom),
    );

    return mediaQuery.copyWith(padding: padding, viewPadding: padding);
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final foldData = AdoptiveScope.maybeOf(
      context,
      aspect: AdoptiveAspect.fold,
    );
    final hasFold =
        foldData?.hasFold ?? HardwareDetector.hasFoldOrHinge(context);
    final stripEdge =
        foldData?.stripEdge ?? HardwareDetector.getStripEdge(context);
    final detectedStrip = widget.detectStrip == false
        ? null
        : (foldData?.stripMetrics ?? HardwareDetector.getStripMetrics(context));

    final hasAdaptiveNav =
        widget.navigationBuilder != null ||
        widget.navigationDestinations != null ||
        widget.navigationRailBuilder != null ||
        widget.bottomNavigationBarBuilder != null;

    if (!hasAdaptiveNav) {
      return Scaffold(
        appBar: widget.appBar,
        body: widget.body == null ? null : _buildBodyContent(context),
        floatingActionButton: widget.floatingActionButton,
        bottomNavigationBar: widget.bottomNavigationBar,
        drawer: widget.drawer,
        backgroundColor: widget.backgroundColor,
      );
    }

    final strip = _resolveStrip(
      context,
      mediaQuery,
      stripEdge,
      detectedStrip,
      hasAdaptiveNav,
      hasFold,
    );

    final placement = switch (strip?.side) {
      AdoptiveStripSide.left => AdoptiveNavigationPlacement.left,
      AdoptiveStripSide.right => AdoptiveNavigationPlacement.right,
      null => AdoptiveNavigationPlacement.bottom,
    };

    final bodyData = mediaQuery.removePadding(
      removeLeft: placement == AdoptiveNavigationPlacement.left,
      removeRight: placement == AdoptiveNavigationPlacement.right,
      removeBottom: placement == AdoptiveNavigationPlacement.bottom,
    );

    final navigationData = switch (strip) {
      final s? => _getStripData(mediaQuery, s),
      null => _getBottomData(mediaQuery),
    };

    final effectiveSize =
        AdoptiveScope.maybeOf(context, aspect: AdoptiveAspect.size)?.size ??
        mediaQuery.size;
    final layout = CustomMultiChildLayout(
      delegate: _AdoptiveScaffoldLayout(
        placement: placement,
        strip: strip,
        keyboardHeight: widget.resizeToAvoidBottomInset
            ? mediaQuery.viewInsets.bottom
            : 0.0,
      ),
      children: [
        LayoutId(
          id: _AdoptiveScaffoldSlot.body,
          child: MediaQuery(data: bodyData, child: _buildBodyContent(context)),
        ),
        LayoutId(
          id: _AdoptiveScaffoldSlot.navigation,
          child: MediaQuery(
            data: navigationData,
            child: Builder(
              builder: (navContext) {
                return _buildDefaultNavigation(
                      navContext,
                      placement,
                      effectiveSize.width,
                      strip?.width,
                    ) ??
                    const SizedBox.shrink();
              },
            ),
          ),
        ),
      ],
    );

    // When using custom navigationBuilder without Material Scaffold chrome,
    // render the pure CustomMultiChildLayout directly so nothing extra is drawn.
    if (widget.navigationBuilder != null &&
        widget.appBar == null &&
        widget.floatingActionButton == null &&
        widget.drawer == null &&
        widget.backgroundColor == null) {
      return layout;
    }

    return Scaffold(
      appBar: widget.appBar,
      body: layout,
      floatingActionButton: widget.floatingActionButton,
      drawer: widget.drawer,
      backgroundColor: widget.backgroundColor,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
    );
  }
}

enum _AdoptiveScaffoldSlot { body, navigation }

class _AdoptiveScaffoldLayout extends MultiChildLayoutDelegate {
  _AdoptiveScaffoldLayout({
    required this.placement,
    required this.strip,
    required this.keyboardHeight,
  });

  final AdoptiveNavigationPlacement placement;
  final AdoptiveStripMetrics? strip;
  final double keyboardHeight;

  @override
  void performLayout(Size size) {
    final stripWidth = strip?.width ?? 0.0;

    switch (placement) {
      case AdoptiveNavigationPlacement.bottom:
        final navigation = layoutChild(
          _AdoptiveScaffoldSlot.navigation,
          BoxConstraints(
            minWidth: size.width,
            maxWidth: size.width,
            maxHeight: size.height,
          ),
        );
        // Body reclaims the height of bottom navigation covered by the keyboard.
        final bodyHeight = math.max(
          0.0,
          size.height - math.max(0.0, navigation.height - keyboardHeight),
        );

        layoutChild(
          _AdoptiveScaffoldSlot.body,
          BoxConstraints.tight(Size(size.width, bodyHeight)),
        );
        positionChild(_AdoptiveScaffoldSlot.body, Offset.zero);
        positionChild(
          _AdoptiveScaffoldSlot.navigation,
          Offset(0, size.height - navigation.height),
        );
      case AdoptiveNavigationPlacement.left ||
          AdoptiveNavigationPlacement.right:
        final isLeft = placement == AdoptiveNavigationPlacement.left;
        final clampedStripWidth = stripWidth.clamp(0.0, size.width);
        final bodyWidth = math.max(0.0, size.width - clampedStripWidth);
        final bodySize = Size(bodyWidth, size.height);

        layoutChild(
          _AdoptiveScaffoldSlot.navigation,
          BoxConstraints.tight(Size(clampedStripWidth, size.height)),
        );
        layoutChild(_AdoptiveScaffoldSlot.body, BoxConstraints.tight(bodySize));
        positionChild(
          _AdoptiveScaffoldSlot.navigation,
          Offset(isLeft ? 0.0 : bodySize.width, 0.0),
        );
        positionChild(
          _AdoptiveScaffoldSlot.body,
          Offset(isLeft ? clampedStripWidth : 0.0, 0.0),
        );
    }
  }

  @override
  bool shouldRelayout(_AdoptiveScaffoldLayout oldDelegate) =>
      oldDelegate.placement != placement ||
      oldDelegate.strip != strip ||
      oldDelegate.keyboardHeight != keyboardHeight;
}
