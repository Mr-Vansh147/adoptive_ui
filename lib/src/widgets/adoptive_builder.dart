import 'package:flutter/widgets.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scope.dart';
import '../core/screen_type.dart';
import '../extensions/context_extension.dart';

/// Signature for a builder that provides the current [ScreenType] and tablet boolean.
typedef AdoptiveWidgetBuilder = Widget Function(
  BuildContext context,
  ScreenType screenType,
  bool isTablet,
);

/// Signature for a metrics-driven builder that provides [AdoptiveMetrics].
typedef AdoptiveMetricsWidgetBuilder = Widget Function(
  BuildContext context,
  AdoptiveMetrics metrics,
);

/// A responsive builder widget that listens to screen resizing, rotation,
/// and fold/hinge changes, rebuilding its child whenever the screen dimensions change.
class AdoptiveBuilder extends StatelessWidget {
  final AdoptiveWidgetBuilder builder;

  const AdoptiveBuilder({super.key, required this.builder});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        return builder(ctx, ctx.screenType, ctx.isTablet);
      },
    );
  }
}

/// A metrics-driven builder that subscribes to [AdoptiveScope] (or falls back
/// to [MediaQuery]) and rebuilds only when the specified [aspects] change.
///
/// Defaults to subscribing to [AdoptiveAspect.fold], [AdoptiveAspect.posture],
/// and [AdoptiveAspect.screenType] so unrelated changes (like keyboard animations)
/// do not trigger unnecessary rebuilds.
class AdoptiveMetricsBuilder extends StatelessWidget {
  final AdoptiveMetricsWidgetBuilder builder;

  /// Optional subset of [AdoptiveAspect]s to listen to.
  final Set<AdoptiveAspect>? aspects;

  const AdoptiveMetricsBuilder({
    super.key,
    required this.builder,
    this.aspects,
  });

  @override
  Widget build(BuildContext context) {
    final targetAspects =
        aspects ??
        const {
          AdoptiveAspect.fold,
          AdoptiveAspect.posture,
          AdoptiveAspect.screenType,
        };

    AdoptiveMetrics? metrics;
    for (final aspect in targetAspects) {
      metrics = AdoptiveScope.maybeOf(context, aspect: aspect) ?? metrics;
    }

    metrics ??= AdoptiveScope.of(context);
    return builder(context, metrics);
  }
}
