import 'package:flutter/widgets.dart';

import '../core/adoptive_scaler.dart';
import '../core/hardware_detector.dart';

/// Master-detail split layout where breakpoints, ratios, fold gutters,
/// and padding can all be configured dynamically.
///
/// - On **compact screens (phones)**: Can render [primary], or when [showSecondaryOnCompact] is true,
///   renders [secondary] with a back navigation button.
/// - On **tablets / foldables**: Renders side-by-side with fold gutter avoidance.
class AdoptiveTwoPane extends StatelessWidget {
  final Widget primary;
  final Widget secondary;
  final double? breakpoint;
  final double primaryRatio;
  final double? foldGutterWidth;
  final double? standardGutterWidth;
  final EdgeInsetsGeometry? padding;
  final bool showSecondaryOnCompact;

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
  });

  @override
  Widget build(BuildContext context) {
    final hinge = HardwareDetector.getHingeBounds(context);
    final hasActiveFold = hinge != null && hinge.width > 0;
    final effectiveBreakpoint = breakpoint ?? AdoptiveScaler.compactBreakpoint;

    return LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth;

        // Compact phone view: switch between primary and secondary
        if (totalWidth < effectiveBreakpoint && !hasActiveFold) {
          final content = showSecondaryOnCompact ? secondary : primary;
          return padding != null ? Padding(padding: padding!, child: content) : content;
        }

        final defaultFoldGutter = foldGutterWidth ?? 24.0;
        final defaultStdGutter = standardGutterWidth ?? AdoptiveScaler.minMargin;

        final gutter = hasActiveFold
            ? (hinge.width > 0 ? hinge.width : defaultFoldGutter)
            : defaultStdGutter;

        final availableWidth = totalWidth - gutter;
        final primaryWidth = availableWidth * primaryRatio;
        final secondaryWidth = availableWidth - primaryWidth;

        Widget layout = Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: primaryWidth, child: primary),
            SizedBox(width: gutter),
            Expanded(child: SizedBox(width: secondaryWidth, child: secondary)),
          ],
        );

        if (padding != null) {
          layout = Padding(padding: padding!, child: layout);
        }

        return layout;
      },
    );
  }
}
