import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../core/adoptive_data.dart';
import '../core/adoptive_scope.dart';

/// Built-in pose presets for simulating foldable and side-strip layouts
/// on any device or emulator during development.
enum AdoptivePosePreset {
  /// Disables simulation and uses real device metrics.
  off,

  /// Simulates a single-screen landscape display with an 84pt trailing strip.
  strip,

  /// Simulates a half-open book-style vertical hinge across the center.
  book,

  /// Simulates a half-open tabletop/laptop horizontal hinge across the center.
  tabletop,
}

/// Paints the active [AdoptiveMetrics] geometry (strip, fold seam, and
/// hardware cutouts) as a non-interactive overlay.
class AdoptiveGeometryOverlay extends StatelessWidget {
  final Widget child;
  final bool showOverlay;

  const AdoptiveGeometryOverlay({
    super.key,
    required this.child,
    this.showOverlay = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!showOverlay) return child;
    final metrics = AdoptiveScope.of(context);
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _AdoptiveGeometryPainter(metrics)),
          ),
        ),
      ],
    );
  }
}

class _AdoptiveGeometryPainter extends CustomPainter {
  final AdoptiveMetrics metrics;

  const _AdoptiveGeometryPainter(this.metrics);

  @override
  void paint(Canvas canvas, Size size) {
    final strip = metrics.stripMetrics;
    if (strip != null) {
      final stripPaint = Paint()..color = const Color(0x442196F3);
      canvas.drawRect(strip.rect, stripPaint);
    }

    for (final zone in metrics.hardwareZones) {
      final paint = Paint()
        ..color = zone.kind == AdoptiveZoneKind.seam
            ? const Color(0x55F44336)
            : const Color(0x55FF9800);
      canvas.drawRect(zone.bounds, paint);
    }

    final hinge = metrics.hingeBounds;
    if (hinge != null && metrics.hardwareZones.isEmpty) {
      final hingePaint = Paint()..color = const Color(0x55F44336);
      canvas.drawRect(hinge, hingePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _AdoptiveGeometryPainter oldDelegate) {
    return oldDelegate.metrics != metrics;
  }
}

/// Interactive development overlay for cycling simulated fold poses (`off`,
/// `strip`, `book`, `tabletop`) and toggling [AdoptiveGeometryOverlay].
///
/// Tap the floating pill to cycle poses; long-press it to toggle the geometry
/// overlay.
class AdoptiveDebugTools extends StatefulWidget {
  final Widget child;
  final AdoptivePosePreset initialPreset;
  final bool initialShowGeometry;
  final bool enabled;

  const AdoptiveDebugTools({
    super.key,
    required this.child,
    this.initialPreset = AdoptivePosePreset.off,
    this.initialShowGeometry = false,
    this.enabled = true,
  });

  @override
  State<AdoptiveDebugTools> createState() => _AdoptiveDebugToolsState();
}

class _AdoptiveDebugToolsState extends State<AdoptiveDebugTools> {
  late AdoptivePosePreset _preset;
  late bool _showGeometry;

  @override
  void initState() {
    super.initState();
    _preset = widget.initialPreset;
    _showGeometry = widget.initialShowGeometry;
  }

  void _cyclePreset() {
    const values = AdoptivePosePreset.values;
    setState(() {
      _preset = values[(_preset.index + 1) % values.length];
    });
  }

  void _toggleGeometry() {
    setState(() {
      _showGeometry = !_showGeometry;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled) return widget.child;

    final baseMedia = MediaQuery.of(context);
    final size = baseMedia.size;

    final List<DisplayFeature> simulatedFeatures;
    final EdgeInsets simulatedPadding;
    final AdoptivePosture? simulatedPosture;

    switch (_preset) {
      case AdoptivePosePreset.off:
        simulatedFeatures = baseMedia.displayFeatures;
        simulatedPadding = baseMedia.viewPadding;
        simulatedPosture = null;
      case AdoptivePosePreset.strip:
        simulatedFeatures = const [];
        simulatedPadding = const EdgeInsets.only(right: 84.0);
        simulatedPosture = AdoptivePosture.open;
      case AdoptivePosePreset.book:
        final midX = (size.width / 2) - 10.0;
        simulatedFeatures = [
          DisplayFeature(
            bounds: Rect.fromLTWH(
              midX.clamp(0.0, size.width),
              0,
              20.0,
              size.height,
            ),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        simulatedPadding = baseMedia.viewPadding;
        simulatedPosture = AdoptivePosture.halfOpen;
      case AdoptivePosePreset.tabletop:
        final midY = (size.height / 2) - 10.0;
        simulatedFeatures = [
          DisplayFeature(
            bounds: Rect.fromLTWH(
              0,
              midY.clamp(0.0, size.height),
              size.width,
              20.0,
            ),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureHalfOpened,
          ),
        ];
        simulatedPadding = baseMedia.viewPadding;
        simulatedPosture = AdoptivePosture.halfOpen;
    }

    final mediaData = _preset == AdoptivePosePreset.off
        ? baseMedia
        : baseMedia.copyWith(
            displayFeatures: simulatedFeatures,
            padding: simulatedPadding,
            viewPadding: simulatedPadding,
          );

    return MediaQuery(
      data: mediaData,
      child: AdoptiveScope(
        overrideDisplayFeatures: _preset == AdoptivePosePreset.off
            ? null
            : simulatedFeatures,
        overridePosture: simulatedPosture,
        child: Stack(
          textDirection: TextDirection.ltr,
          children: [
            AdoptiveGeometryOverlay(
              showOverlay: _showGeometry,
              child: widget.child,
            ),
            Positioned(
              left: 8,
              top: (size.height * 0.45).clamp(48.0, size.height - 48.0),
              child: GestureDetector(
                onTap: _cyclePreset,
                onLongPress: _toggleGeometry,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xCC111827),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0x66FFFFFF)),
                  ),
                  child: Text(
                    'Pose: ${_preset.name}',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.none,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
