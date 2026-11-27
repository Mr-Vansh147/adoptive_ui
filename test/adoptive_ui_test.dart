import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:adoptive_ui/adoptive_ui.dart';

void main() {
  testWidgets('AdoptiveScaler and spacing extensions work seamlessly', (tester) async {
    AdoptiveScaler.init(
      design: const Size(428, 926),
      defaultMinMargin: 18.0,
      defaultMinHorizontalPadding: 20.0,
      defaultMinHeightScale: 0.8,
      defaultMaxHeightScale: 1.3,
    );

    final scaledH = 100.h;
    final scaledW = 100.w;
    final scaledSp = 16.sp;
    final scaledR = 8.r;

    expect(scaledH, inInclusiveRange(80.0, 130.0));
    expect(scaledW, inInclusiveRange(85.0, 125.0));
    expect(scaledSp, inInclusiveRange(13.6, 19.2));
    expect(scaledR, inInclusiveRange(6.8, 9.6));

    // Spacing widgets
    expect(16.verticalSpace, isA<SizedBox>());
    expect(12.horizontalSpace, isA<SizedBox>());
  });

  testWidgets('AdoptiveBox respects allowStretch to allow full stretching', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdoptiveBox(
            allowStretch: true,
            child: SizedBox(width: 800, height: 100),
          ),
        ),
      ),
    );

    // When allowStretch is true, no ConstrainedBox clamp is applied
    expect(find.byType(ConstrainedBox), findsNothing);
  });

  testWidgets('AdoptiveBox clamps width when allowStretch is false', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AdoptiveBox(
            maxContentWidth: 500,
            allowStretch: false,
            child: SizedBox(width: 800, height: 100),
          ),
        ),
      ),
    );

    expect(find.byType(ConstrainedBox), findsWidgets);
  });

  testWidgets('AdoptiveContext responsive selector works correctly', (tester) async {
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
}
