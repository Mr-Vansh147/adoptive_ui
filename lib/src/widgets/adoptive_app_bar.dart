import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/adoptive_scaler.dart';

/// An adaptive AppBar that ensures actions and leading icons are never obscured by cutouts or bezels.
/// All paddings, margin clearances, and toolbar dimensions can be overridden per screen or globally.
class AdoptiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? leading;
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final double? elevation;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool automaticallyImplyLeading;
  final bool? centerTitle;
  final double? toolbarHeight;
  final double? minHorizontalPadding;
  final EdgeInsetsGeometry? contentPadding;

  const AdoptiveAppBar({
    super.key,
    this.leading,
    this.title,
    this.actions,
    this.bottom,
    this.elevation,
    this.backgroundColor,
    this.foregroundColor,
    this.automaticallyImplyLeading = true,
    this.centerTitle,
    this.toolbarHeight,
    this.minHorizontalPadding,
    this.contentPadding,
  });

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final minH = minHorizontalPadding ?? AdoptiveScaler.minHorizontalPadding;
    final leftPadding = math.max(media.padding.left, minH);
    final rightPadding = math.max(media.padding.right, minH);

    Widget? effectiveLeading = leading;
    if (effectiveLeading != null) {
      effectiveLeading = Padding(
        padding: EdgeInsets.only(left: math.max(0.0, leftPadding - 16.0)),
        child: effectiveLeading,
      );
    }

    List<Widget>? effectiveActions = actions;
    if (effectiveActions != null) {
      effectiveActions = [
        ...effectiveActions,
        SizedBox(width: math.max(0.0, rightPadding - 16.0)),
      ];
    }

    final effectiveToolbarHeight = toolbarHeight ?? kToolbarHeight;

    Widget bar = AppBar(
      leading: effectiveLeading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: title,
      centerTitle: centerTitle,
      elevation: elevation,
      backgroundColor: backgroundColor,
      foregroundColor: foregroundColor,
      toolbarHeight: effectiveToolbarHeight,
      bottom: bottom,
      actions: effectiveActions,
    );

    if (contentPadding != null) {
      bar = Padding(padding: contentPadding!, child: bar);
    }

    return bar;
  }

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0.0),
  );
}
