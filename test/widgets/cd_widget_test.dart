import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix/ui/widgets/common/cd_widget.dart';

double _extractZRotationRad(WidgetTester tester, Finder finder) {
  final matrix = tester.widget<Transform>(finder).transform;
  return math.atan2(matrix.entry(1, 0), matrix.entry(0, 0));
}

void main() {
  group('NixCustomizableCDWidget split and rotation animations', () {
    testWidgets(
      'CD split slides cover and disc smoothly in both closed <-> halfOpen directions',
      (tester) async {
        CDCoverState currentState = CDCoverState.closed;
        late StateSetter setHostState;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    setHostState = setState;
                    return NixCustomizableCDWidget(
                      size: 200,
                      state: currentState,
                      splitWhenHalfOpen: true,
                      coverImage: const ColoredBox(color: Colors.blue),
                      discImage: const ColoredBox(color: Colors.orange),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        final cdTranslationsFinder = find.descendant(
          of: find.byType(NixCustomizableCDWidget),
          matching: find.byType(FractionalTranslation),
        );

        // Closed at rest: disc layer mounted behind cover, cover at 0.0
        expect(cdTranslationsFinder, findsNWidgets(2));
        var translations = tester
            .widgetList<FractionalTranslation>(cdTranslationsFinder)
            .toList();
        expect(translations[0].translation.dx, closeTo(-2 / 200, 0.001));
        expect(translations[1].translation.dx, 0.0);

        // Open to halfOpen: must animate progressively (NOT snap on frame 1)
        setHostState(() => currentState = CDCoverState.halfOpen);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));

        translations = tester
            .widgetList<FractionalTranslation>(cdTranslationsFinder)
            .toList();
        expect(translations[0].translation.dx, greaterThan(0.0));
        expect(translations[0].translation.dx, lessThan(0.27));
        expect(translations[1].translation.dx, lessThan(0.0));
        expect(translations[1].translation.dx, greaterThan(-0.27));

        await tester.pumpAndSettle();
        translations = tester
            .widgetList<FractionalTranslation>(cdTranslationsFinder)
            .toList();
        expect(translations[0].translation.dx, closeTo(0.28, 0.01));
        expect(translations[1].translation.dx, closeTo(-0.28, 0.01));

        // Close back to closed: disc stays mounted and slides back cleanly
        setHostState(() => currentState = CDCoverState.closed);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 180));

        translations = tester
            .widgetList<FractionalTranslation>(cdTranslationsFinder)
            .toList();
        expect(translations.length, 2);
        expect(translations[0].translation.dx, greaterThan(0.0));
        expect(translations[0].translation.dx, lessThan(0.27));
        expect(translations[1].translation.dx, lessThan(0.0));
        expect(translations[1].translation.dx, greaterThan(-0.27));

        await tester.pumpAndSettle();
        translations = tester
            .widgetList<FractionalTranslation>(cdTranslationsFinder)
            .toList();
        expect(translations[0].translation.dx, closeTo(-2 / 200, 0.01));
        expect(translations[1].translation.dx, closeTo(0.0, 0.01));
      },
    );

    testWidgets(
      'CD disc rotates while spinning, preserves angle on pause, and resets on stop',
      (tester) async {
        bool isSpinning = true;
        bool resetRotation = false;
        late StateSetter setHostState;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: StatefulBuilder(
                  builder: (context, setState) {
                    setHostState = setState;
                    return NixCustomizableCDWidget(
                      size: 200,
                      state: CDCoverState.halfOpen,
                      splitWhenHalfOpen: true,
                      isSpinning: isSpinning,
                      resetRotation: resetRotation,
                      rotateSpeed: 40,
                      coverImage: const ColoredBox(color: Colors.blue),
                      discImage: const ColoredBox(color: Colors.orange),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        final spinTransformFinder = find
            .descendant(
              of: find.byType(NixCustomizableCDWidget),
              matching: find.byType(Transform),
            )
            .at(1);

        await tester.pump(const Duration(milliseconds: 250));
        final double angle1 = _extractZRotationRad(tester, spinTransformFinder);
        expect(angle1, greaterThan(0.1));

        await tester.pump(const Duration(milliseconds: 250));
        final double angle2 = _extractZRotationRad(tester, spinTransformFinder);
        expect(angle2, greaterThan(angle1));

        // Pause in place (resetRotation == false): holds angle
        setHostState(() => isSpinning = false);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final double pausedAngle = _extractZRotationRad(
          tester,
          spinTransformFinder,
        );
        expect(pausedAngle, closeTo(angle2, 0.05));

        // Resume spinning: continues smoothly from pausedAngle without snapping back to 0
        setHostState(() => isSpinning = true);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        final double resumedAngle = _extractZRotationRad(
          tester,
          spinTransformFinder,
        );
        expect(resumedAngle, greaterThan(pausedAngle));
        expect(resumedAngle - pausedAngle, lessThan(0.5));

        // Reset back upright when track leaves album
        setHostState(() {
          isSpinning = false;
          resetRotation = true;
        });
        await tester.pump();
        await tester.pumpAndSettle();
        final double resetAngle = _extractZRotationRad(
          tester,
          spinTransformFinder,
        );
        expect(resetAngle.abs(), lessThan(0.05));
      },
    );

    testWidgets(
      'Static grid card (enableMotion: false, closed) omits hidden disc and motion builders',
      (tester) async {
        await tester.pumpWidget(
          const MaterialApp(
            home: Scaffold(
              body: NixCustomizableCDWidget(
                size: 160,
                state: CDCoverState.closed,
                enableMotion: false,
                coverImage: ColoredBox(color: Colors.blue),
              ),
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(NixCustomizableCDWidget),
            matching: find.byType(FractionalTranslation),
          ),
          findsNothing,
        );
        await tester.pumpAndSettle();
      },
    );
  });
}
