import 'package:flutter/widgets.dart';

import '../core/screen_type.dart';
import '../extensions/context_extension.dart';

/// Signature for a builder that provides the current [ScreenType] and tablet boolean.
typedef AdoptiveWidgetBuilder = Widget Function(
  BuildContext context,
  ScreenType screenType,
  bool isTablet,
);

/// A responsive builder widget that listens to screen resizing, rotation,
/// and fold/hinge changes, rebuilding its child whenever the screen dimensions change.
class AdoptiveBuilder extends StatelessWidget {
  final AdoptiveWidgetBuilder builder;

  const AdoptiveBuilder({
    super.key,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        return builder(
          ctx,
          ctx.screenType,
          ctx.isTablet,
        );
      },
    );
  }
}
