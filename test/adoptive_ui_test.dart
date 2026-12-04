import 'dart:ui';

import 'package:adoptive_ui/adoptive_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('AdoptiveBuilder adapts to layout changes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AdoptiveBuilder(
            builder: (context, screenType, isTablet) {
              return Text('Device: ${screenType.name}, isTablet: $isTablet');
            },
          ),
        ),
      ),
    );

    expect(find.textContaining('Device:'), findsOneWidget);
  });

  testWidgets('AdoptiveContext responsive selector works correctly', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            final columns = context.responsive<int>(
              compact: 1,
              medium: 2,
              expanded: 4,
            );
            return Text('Columns: $columns');
          },
        ),
      ),
    );

    expect(find.textContaining('Columns:'), findsOneWidget);
  });

  testWidgets(
    'AdoptiveScope InheritedModel only rebuilds dependents of changed aspects',
    (tester) async {
      final controller = AdoptiveLayoutController(initialSeamAngle: 180.0);
      var foldBuilds = 0;
      var postureBuilds = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: AdoptiveScope(
            controller: controller,
            overrideSize: const Size(840, 900),
            child: Column(
              children: [
                Builder(
                  builder: (context) {
                    foldBuilds++;
                    final hasFold = context.hasFold;
                    return Text('Fold: $hasFold');
                  },
                ),
                Builder(
                  builder: (context) {
                    postureBuilds++;
                    final posture = context.foldPosture;
                    return Text('Posture: ${posture.name}');
                  },
                ),
              ],
            ),
          ),
        ),
      );

      expect(foldBuilds, 1);
      expect(postureBuilds, 1);

      // Changing only seamAngle should rebuild posture subscriber, NOT fold subscriber.
      controller.updateSeamAngle(90.0);
      await tester.pump();

      expect(foldBuilds, 1);
      expect(postureBuilds, 2);
      expect(find.text('Posture: halfOpen'), findsOneWidget);

      controller.dispose();
    },
  );

  testWidgets(
    'AdoptiveScope computes vertical seam split regions and hardware zones',
    (tester) async {
      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(390, 0, 20, 840),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );
      const camera = DisplayFeature(
        bounds: Rect.fromLTWH(180, 0, 40, 24),
        type: DisplayFeatureType.cutout,
        state: DisplayFeatureState.unknown,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AdoptiveScope(
            overrideSize: const Size(800, 840),
            overrideDisplayFeatures: const [hinge, camera],
            child: AdoptiveMetricsBuilder(
              builder: (context, metrics) {
                return Text(
                  '${metrics.foldAxis.name}|'
                  '${metrics.posture.name}|'
                  '${metrics.splitRegions?.leading.width}|'
                  '${metrics.splitRegions?.trailing.left}|'
                  '${metrics.hardwareZones.length}|'
                  '${metrics.spanProfile.horizontal.name}',
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('vertical|halfOpen|390.0|410.0|2|wide'), findsOneWidget);
    },
  );

  test('AdoptiveNativeState emits fold division only when partiallyOpen (or active unknown)', () {
    final halfOpen = AdoptiveNativeState.fromMessage({
      'hinge': {'status': 'partiallyOpen', 'angle': 110.0},
      'verticalBarEdge': 'trailing',
      'regions': [
        {
          'kind': 'division',
          'rect': [390.0, 0.0, 410.0, 840.0],
          'active': false,
        },
        {
          'kind': 'occlusion',
          'rect': [740.0, 20.0, 780.0, 60.0],
          'active': true,
        },
      ],
    });
    expect(halfOpen.isHalfOpen, isTrue);
    expect(halfOpen.stripEdge, AdoptiveStripEdge.trailing);
    expect(
      halfOpen.toDisplayFeatures().any(
        (f) => f.type == DisplayFeatureType.fold,
      ),
      isTrue,
    );

    final flat = AdoptiveNativeState.fromMessage({
      'hinge': {'status': 'fullyOpen', 'angle': 180.0},
      'verticalBarEdge': 'trailing',
      'regions': [
        {
          'kind': 'division',
          'rect': [390.0, 0.0, 410.0, 840.0],
          'active': true,
        },
        {
          'kind': 'occlusion',
          'rect': [740.0, 20.0, 780.0, 60.0],
          'active': true,
        },
      ],
    });
    expect(flat.isHalfOpen, isFalse);
    expect(
      flat.toDisplayFeatures().any((f) => f.type == DisplayFeatureType.fold),
      isFalse,
    );
    expect(
      flat.toDisplayFeatures().where(
        (f) => f.type == DisplayFeatureType.cutout,
      ),
      hasLength(1),
    );

    final closed = AdoptiveNativeState.fromMessage({
      'hinge': {'status': 'closed', 'angle': 0.0},
      'verticalBarEdge': 'unspecified',
      'regions': [
        {
          'kind': 'division',
          'rect': [390.0, 0.0, 410.0, 840.0],
          'active': true,
        },
      ],
    });
    expect(closed.isHalfOpen, isFalse);
    expect(closed.toDisplayFeatures(), isEmpty);
  });

  testWidgets(
    'AdoptiveScaffold shifts navigation and preserves body state across fold transitions',
    (tester) async {
      final controller = AdoptiveLayoutController();
      final textController = TextEditingController();
      final sizeNotifier = ValueNotifier<Size>(const Size(390, 844));

      await tester.pumpWidget(
        ValueListenableBuilder<Size>(
          valueListenable: sizeNotifier,
          builder: (context, size, _) {
            return MaterialApp(
              home: AdoptiveScope(
                controller: controller,
                overrideSize: size,
                child: AdoptiveScaffold(
                  navigationDestinations: const [
                    NavigationDestination(
                      icon: Icon(Icons.home),
                      label: 'Home',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.settings),
                      label: 'Settings',
                    ),
                  ],
                  body: TextField(controller: textController),
                ),
              ),
            );
          },
        ),
      );

      await tester.enterText(find.byType(TextField), 'Preserved Input');
      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);

      sizeNotifier.value = const Size(860, 844);
      controller.updateDisplayFeatures(const [
        DisplayFeature(
          bounds: Rect.fromLTWH(420, 0, 20, 844),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureFlat,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(textController.text, 'Preserved Input');

      sizeNotifier.dispose();
      textController.dispose();
      controller.dispose();
    },
  );

  testWidgets(
    'AdoptiveTwoPane supports horizontal hinges and AdoptivePaneOverlay targets panes',
    (tester) async {
      const horizontalHinge = DisplayFeature(
        bounds: Rect.fromLTWH(0, 400, 800, 24),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: AdoptiveScope(
            overrideSize: Size(800, 824),
            overrideDisplayFeatures: [horizontalHinge],
            child: Scaffold(
              body: Stack(
                children: [
                  AdoptiveTwoPane(
                    primary: Text('TopPane'),
                    secondary: Text('BottomPane'),
                  ),
                  AdoptivePaneOverlay(
                    pane: AdoptiveTargetPane.trailing,
                    child: Text('OverlayTrailing'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      final topPos = tester.getTopLeft(find.text('TopPane'));
      final bottomPos = tester.getTopLeft(find.text('BottomPane'));
      final overlayPos = tester.getCenter(find.text('OverlayTrailing'));

      expect(bottomPos.dy, greaterThan(topPos.dy));
      expect(overlayPos.dy, greaterThan(424.0));
    },
  );

  testWidgets(
    'AdoptivePaneOverlay stays centered on wide flat screen without fold',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 600),
            viewPadding: EdgeInsets.only(right: 84),
            padding: EdgeInsets.only(right: 84),
          ),
          child: const MaterialApp(
            home: AdoptiveScope(
              child: Scaffold(
                body: AdoptivePaneOverlay(
                  pane: AdoptiveTargetPane.trailing,
                  child: Text('FlatCenteredDialog'),
                ),
              ),
            ),
          ),
        ),
      );

      final dialogCenter = tester.getCenter(find.text('FlatCenteredDialog'));
      expect(dialogCenter.dx, 400.0);
    },
  );

  testWidgets('AdoptiveSafeArea consumes padding to prevent double insets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          padding: EdgeInsets.only(top: 44, bottom: 34),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AdoptiveSafeArea(
            minHorizontalPadding: 0,
            minVerticalPadding: 0,
            child: Builder(
              builder: (context) {
                final innerPadding = MediaQuery.paddingOf(context);
                return Text('InnerTop: ${innerPadding.top}');
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('InnerTop: 0.0'), findsOneWidget);
  });

  testWidgets(
    'AdoptiveScaffold places NavigationRail on trailing side strip from viewPadding',
    (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(480, 700),
            viewPadding: EdgeInsets.only(right: 84),
            padding: EdgeInsets.only(right: 84),
          ),
          child: const MaterialApp(
            home: AdoptiveScope(
              child: AdoptiveScaffold(
                navigationDestinations: [
                  NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
                  NavigationDestination(
                    icon: Icon(Icons.person),
                    label: 'Profile',
                  ),
                ],
                body: Text('MainBody'),
              ),
            ),
          ),
        ),
      );

      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      final railCenter = tester.getCenter(find.byType(NavigationRail));
      final bodyCenter = tester.getCenter(find.text('MainBody'));
      expect(railCenter.dx, greaterThan(bodyCenter.dx));
    },
  );

  testWidgets(
    'AdoptiveScaffold navigationBuilder scopes MediaQuery and places strip on right/bottom',
    (tester) async {
      AdoptiveNavigationPlacement? capturedPlacement;
      EdgeInsets? navPadding;
      EdgeInsets? bodyPadding;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(500, 700),
            viewPadding: EdgeInsets.only(right: 84, bottom: 20),
            padding: EdgeInsets.only(right: 84, bottom: 20),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AdoptiveScaffold(
              wrapWithSafeArea: false,
              navigationBuilder: (context, placement) {
                capturedPlacement = placement;
                navPadding = MediaQuery.paddingOf(context);
                return SizedBox(
                  height: 60,
                  child: Text('Nav:${placement.axis.name}'),
                );
              },
              body: Builder(
                builder: (context) {
                  bodyPadding = MediaQuery.paddingOf(context);
                  return const Text('BodySlot');
                },
              ),
            ),
          ),
        ),
      );

      expect(capturedPlacement, AdoptiveNavigationPlacement.right);
      expect(find.text('Nav:vertical'), findsOneWidget);
      expect(bodyPadding?.right, 0.0);
      expect(navPadding?.bottom, 20.0);
    },
  );

  testWidgets(
    'AdoptiveScaffold bottom body reclaims height covered by keyboard',
    (tester) async {
      Size? bodySize;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 600),
            viewInsets: EdgeInsets.only(bottom: 300),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AdoptiveScaffold(
              wrapWithSafeArea: false,
              navigationBuilder: (context, placement) {
                return const SizedBox(height: 80, child: Text('BottomNav'));
              },
              body: LayoutBuilder(
                builder: (context, constraints) {
                  bodySize = constraints.biggest;
                  return const Text('Body');
                },
              ),
            ),
          ),
        ),
      );

      expect(bodySize?.height, 600.0);
    },
  );

  testWidgets(
    'AdoptiveDialogRole and AdoptiveTargetPane resolve LTR and RTL anchor points',
    (tester) async {
      late Offset ltrContent;
      late Offset ltrControls;
      late Offset rtlContent;

      await tester.pumpWidget(
        Column(
          children: [
            Directionality(
              textDirection: TextDirection.ltr,
              child: Builder(
                builder: (context) {
                  ltrContent = AdoptiveDialogRole.content.resolvePoint(context);
                  ltrControls = AdoptiveDialogRole.controls.resolvePoint(
                    context,
                  );
                  return const SizedBox.shrink();
                },
              ),
            ),
            Directionality(
              textDirection: TextDirection.rtl,
              child: Builder(
                builder: (context) {
                  rtlContent = AdoptiveDialogRole.content.resolvePoint(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ],
        ),
      );

      expect(ltrContent, const Offset(double.maxFinite, 0.0));
      expect(ltrControls, const Offset(double.maxFinite, double.maxFinite));
      expect(rtlContent, const Offset(0.0, 0.0));
    },
  );

  testWidgets('HardwareDetector ignores edge-flush folds in Split View', (
    tester,
  ) async {
    const edgeHinge = DisplayFeature(
      bounds: Rect.fromLTWH(0, 0, 12, 800),
      type: DisplayFeatureType.hinge,
      state: DisplayFeatureState.postureFlat,
    );

    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(
          size: Size(400, 800),
          displayFeatures: [edgeHinge],
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: AdoptiveScope(
            child: AdoptiveMetricsBuilder(builder: _buildFoldFlag),
          ),
        ),
      ),
    );

    expect(find.text('hasFold:false'), findsOneWidget);
  });

  testWidgets(
    'AdoptiveTwoPane scopes MediaQuery padding and keyboard insets per pane',
    (tester) async {
      const horizontalHinge = DisplayFeature(
        bounds: Rect.fromLTWH(0, 390, 800, 20),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );

      EdgeInsets? topInsets;
      EdgeInsets? bottomInsets;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(800, 800),
            viewInsets: EdgeInsets.only(bottom: 260),
            displayFeatures: [horizontalHinge],
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AdoptiveTwoPane(
              primary: Builder(
                builder: (context) {
                  topInsets = MediaQuery.viewInsetsOf(context);
                  return const Text('Top');
                },
              ),
              secondary: Builder(
                builder: (context) {
                  bottomInsets = MediaQuery.viewInsetsOf(context);
                  return const Text('Bottom');
                },
              ),
            ),
          ),
        ),
      );

      expect(topInsets?.bottom, 0.0);
      expect(bottomInsets?.bottom, 260.0);
    },
  );

  testWidgets(
    'AdoptiveTwoPane tracks window origin when offset and flips primary/secondary in RTL',
    (tester) async {
      const verticalHinge = DisplayFeature(
        bounds: Rect.fromLTWH(390, 0, 20, 600),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );

      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(
            size: Size(800, 600),
            displayFeatures: [verticalHinge],
          ),
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Padding(
              padding: EdgeInsets.only(left: 100),
              child: AdoptiveTwoPane(
                primary: Text('FirstPane'),
                secondary: Text('SecondPane'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final firstCenter = tester.getCenter(find.text('FirstPane'));
      final secondCenter = tester.getCenter(find.text('SecondPane'));

      expect(firstCenter.dx, greaterThan(410.0));
      expect(secondCenter.dx, lessThan(390.0));
    },
  );

  testWidgets(
    'AdoptiveScope publishes displayFeatures into descendant MediaQuery',
    (tester) async {
      const hinge = DisplayFeature(
        bounds: Rect.fromLTWH(390, 0, 20, 600),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureHalfOpened,
      );
      List<DisplayFeature>? seenFeatures;

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(800, 600)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: AdoptiveScope(
              overrideDisplayFeatures: const [hinge],
              child: Builder(
                builder: (context) {
                  seenFeatures = MediaQuery.displayFeaturesOf(context);
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );

      expect(seenFeatures, contains(hinge));
    },
  );

  testWidgets('AdoptiveScaler and num extensions clamp dimensions safely', (
    tester,
  ) async {
    AdoptiveScaler.init(
      design: const Size(428, 926),
      defaultMinHeightScale: 0.85,
      defaultMaxHeightScale: 1.25,
    );

    expect(100.h, inInclusiveRange(85.0, 125.0));
    expect(100.w, inInclusiveRange(85.0, 125.0));
    expect(16.sp, inInclusiveRange(13.6, 19.2));
    expect(8.r, inInclusiveRange(6.8, 9.6));
    expect(16.verticalSpace, isA<SizedBox>());
    expect(12.horizontalSpace, isA<SizedBox>());
  });

  testWidgets(
    'AdoptiveConfig dynamically overrides breakpoints, gridColumns, and AdoptiveContentFrame',
    (tester) async {
      const customConfig = AdoptiveConfig(
        compactBreakpoint: 500,
        mediumBreakpoint: 700,
        expandedBreakpoint: 900,
        maxContentWidth: 480,
      );

      late bool isTablet;
      late bool isDesktop;
      late int cols;

      await tester.pumpWidget(
        MaterialApp(
          home: AdoptiveScope(
            config: customConfig,
            overrideSize: const Size(920, 600),
            child: Scaffold(
              body: AdoptiveContentFrame(
                child: Builder(
                  builder: (context) {
                    isTablet = context.isTablet;
                    isDesktop = context.isDesktop;
                    cols = context.gridColumns(
                      compact: 1,
                      medium: 2,
                      expanded: 3,
                      desktop: 5,
                    );
                    return const Text('Framed');
                  },
                ),
              ),
            ),
          ),
        ),
      );

      expect(isTablet, isTrue);
      expect(isDesktop, isTrue);
      expect(cols, 5);
      final box = tester.widget<ConstrainedBox>(
        find
            .descendant(
              of: find.byType(AdoptiveContentFrame),
              matching: find.byType(ConstrainedBox),
            )
            .first,
      );
      expect(box.constraints.maxWidth, 480.0);
    },
  );
}

Widget _buildFoldFlag(BuildContext context, AdoptiveMetrics metrics) {
  return Text('hasFold:${metrics.hasFold}');
}
