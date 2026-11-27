import 'package:flutter/material.dart';

import '../core/adoptive_scaler.dart';
import 'adoptive_box.dart';
import 'adoptive_safe_area.dart';

/// Edge-safe and fold-safe Scaffold that supports fully customizable dynamic paddings,
/// safe area thresholds, and centering boundaries.
class AdoptiveScaffold extends StatelessWidget {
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
  });

  @override
  Widget build(BuildContext context) {
    Widget? content = body;

    if (content != null && bodyPadding != null) {
      content = Padding(padding: bodyPadding!, child: content);
    }

    if (content != null && wrapWithAdoptiveBox) {
      content = AdoptiveBox(
        allowStretch: allowStretch,
        maxContentWidth: maxContentWidth ?? AdoptiveScaler.maxContentWidth,
        child: content,
      );
    }

    if (content != null && wrapWithSafeArea) {
      content = AdoptiveSafeArea(
        minHorizontalPadding: minHorizontalPadding,
        minVerticalPadding: minVerticalPadding,
        child: content,
      );
    }

    return Scaffold(
      appBar: appBar,
      body: content,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: bottomNavigationBar,
      drawer: drawer,
      backgroundColor: backgroundColor,
    );
  }
}
