import 'package:flutter/widgets.dart';

import '../core/adoptive_scope.dart';

/// Centers [child] and caps its maximum width on tablets, foldables, and
/// desktops using [maxWidth] or [AdoptiveScope.configOf] (`maxContentWidth`).
///
/// Set [allowFullWidth] to `true` (or pass `maxWidth: double.infinity`) to
/// let [child] stretch across the entire available width.
class AdoptiveContentFrame extends StatelessWidget {
  final Widget child;
  final double? maxWidth;
  final AlignmentGeometry alignment;
  final EdgeInsetsGeometry? padding;
  final bool allowFullWidth;

  const AdoptiveContentFrame({
    super.key,
    required this.child,
    this.maxWidth,
    this.alignment = Alignment.topCenter,
    this.padding,
    this.allowFullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    Widget content = child;

    if (!allowFullWidth) {
      final effectiveMaxWidth =
          maxWidth ?? AdoptiveScope.configOf(context).maxContentWidth;
      content = Align(
        alignment: alignment,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: effectiveMaxWidth),
          child: content,
        ),
      );
    }

    if (padding != null) {
      content = Padding(padding: padding!, child: content);
    }

    return content;
  }
}
