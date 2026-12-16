// test/widgets/challenger_m4_dialog_stress_test.dart
//
// Empirical Challenger stress tests for Milestone 4:
// Tests dialogs under extreme keyboard insets and landscape dimensions.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/buttons/expressive_button.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix_design/nix_design.dart' show NixListView;

import '../e2e/e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late E2ETestContext ctx;

  setUp(() async {
    ctx = await setUpE2ETest();
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Challenger M4: Dialog Insets and Clamping Stress Suite', () {
    // -------------------------------------------------------------------------
    // 1. PlaylistActionDialog Under Keyboard Insets
    // -------------------------------------------------------------------------
    group('PlaylistActionDialog', () {
      final testCases = [
        {'name': '640x360 with 220px keyboard', 'size': const Size(640, 360), 'inset': 220.0},
        {'name': '640x360 with 260px keyboard', 'size': const Size(640, 360), 'inset': 260.0},
        {'name': '640x360 with 280px keyboard', 'size': const Size(640, 360), 'inset': 280.0},
        {'name': '960x320 with 220px keyboard', 'size': const Size(960, 320), 'inset': 220.0},
        {'name': '960x320 with 260px keyboard', 'size': const Size(960, 320), 'inset': 260.0},
        {'name': '960x320 with 280px keyboard', 'size': const Size(960, 320), 'inset': 280.0},
      ];

      for (final tc in testCases) {
        testWidgets('PlaylistActionDialog on ${tc['name']}', (tester) async {
          final size = tc['size'] as Size;
          final inset = tc['inset'] as double;

          tester.setLandscape(
            size,
            FakeViewPadding.zero,
            FakeViewPadding(bottom: inset),
          );

          await tester.pumpWidget(wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => PlaylistDialogs.showPlaylistActionDialog(c),
                child: const Text('Open Dialog'),
              ),
            ),
            ctx,
          ));

          await tester.tap(find.text('Open Dialog'));
          await tester.pumpAndSettle();

          // Check if overflow occurred
          tester.expectNoOverflow();

          // Check if TextField and Action Buttons are present in tree
          expect(find.byType(TextField), findsOneWidget);
          expect(find.text('Create'), findsOneWidget);
          expect(find.text('Cancel'), findsOneWidget);
        });
      }
    });

    // -------------------------------------------------------------------------
    // 2. TrackInfoDialog Scrolling and Accessibility
    // -------------------------------------------------------------------------
    group('TrackInfoDialog', () {
      final testCases = [
        {'name': '640x360 (0px inset)', 'size': const Size(640, 360), 'inset': 0.0},
        {'name': '960x320 (0px inset)', 'size': const Size(960, 320), 'inset': 0.0},
        {'name': '640x360 with 220px keyboard', 'size': const Size(640, 360), 'inset': 220.0},
        {'name': '960x320 with 220px keyboard', 'size': const Size(960, 320), 'inset': 220.0},
      ];

      for (final tc in testCases) {
        testWidgets('TrackInfoDialog on ${tc['name']}', (tester) async {
          final size = tc['size'] as Size;
          final inset = tc['inset'] as double;

          tester.setLandscape(
            size,
            FakeViewPadding.zero,
            FakeViewPadding(bottom: inset),
          );

          await tester.pumpWidget(wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => TrackInfoDialog.show(
                  c,
                  title: 'A Very Long Track Title For Challenging Layouts In Landscape Mode',
                  artist: 'Challenger Artist',
                  album: 'Stress Testing The Bounds of Responsive Design',
                  duration: '04:12',
                  size: '12.4 MB',
                  trackId: 101,
                ),
                child: const Text('Show Info'),
              ),
            ),
            ctx,
          ));

          await tester.tap(find.text('Show Info'));
          await tester.pumpAndSettle();

          tester.expectNoOverflow();

          // Scroll to CLOSE button and tap it to verify button accessibility
          final closeBtn = find.text('CLOSE');
          await tester.scrollUntilVisible(closeBtn, 50);
          expect(closeBtn, findsOneWidget);
          await tester.tap(closeBtn);
          await tester.pumpAndSettle();

          // Dialog should be dismissed
          expect(find.text('CLOSE'), findsNothing);
        });
      }
    });

    // -------------------------------------------------------------------------
    // 3. SleepTimerDialog Under Landscape Bounds
    // -------------------------------------------------------------------------
    group('SleepTimerDialog', () {
      final testCases = [
        {'name': '640x360', 'size': const Size(640, 360), 'inset': 0.0},
        {'name': '960x320', 'size': const Size(960, 320), 'inset': 0.0},
        {'name': '640x360 with 220px inset', 'size': const Size(640, 360), 'inset': 220.0},
      ];

      for (final tc in testCases) {
        testWidgets('SleepTimerDialog on ${tc['name']}', (tester) async {
          final size = tc['size'] as Size;
          final inset = tc['inset'] as double;

          tester.setLandscape(
            size,
            FakeViewPadding.zero,
            FakeViewPadding(bottom: inset),
          );

          await tester.pumpWidget(wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => SleepTimerDialog.show(c),
                child: const Text('Open Timer'),
              ),
            ),
            ctx,
          ));

          await tester.tap(find.text('Open Timer'));
          await tester.pumpAndSettle();

          tester.expectNoOverflow();

          // Check if preset chips are rendered
          expect(find.text('15m'), findsOneWidget);
          expect(find.text('30m'), findsOneWidget);
        });
      }
    });

    // -------------------------------------------------------------------------
    // 4. Manual Lyrics Search Dialog Under Keyboard Insets
    // -------------------------------------------------------------------------
    group('Manual Lyrics Search Dialog', () {
      Widget buildManualSearchDialog(BuildContext context) {
        final titleController = TextEditingController(text: 'Bohemian Rhapsody');
        final artistController = TextEditingController(text: 'Queen');

        return NixDialog(
          title: 'Find Lyrics Manually',
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Title'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: artistController,
              decoration: const InputDecoration(labelText: 'Artist'),
            ),
            const SizedBox(height: 20),
            Builder(
              builder: (dialogContext) {
                return Row(
                  children: [
                    Expanded(
                      child: ExpressiveToneButton(
                        onPressed: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ExpressiveButton(
                        onPressed: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
                        child: const Text('Search'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        );
      }

      final testCases = [
        {'name': '844x390 with 240px keyboard', 'size': const Size(844, 390), 'inset': 240.0},
        {'name': '640x360 with 220px keyboard', 'size': const Size(640, 360), 'inset': 220.0},
        {'name': '640x360 with 260px keyboard', 'size': const Size(640, 360), 'inset': 260.0},
        {'name': '640x360 with 280px keyboard', 'size': const Size(640, 360), 'inset': 280.0},
        {'name': '960x320 with 220px keyboard', 'size': const Size(960, 320), 'inset': 220.0},
        {'name': '960x320 with 260px keyboard', 'size': const Size(960, 320), 'inset': 260.0},
        {'name': '960x320 with 280px keyboard', 'size': const Size(960, 320), 'inset': 280.0},
      ];

      for (final tc in testCases) {
        testWidgets('Manual Lyrics Search on ${tc['name']}', (tester) async {
          final size = tc['size'] as Size;
          final inset = tc['inset'] as double;

          tester.setLandscape(
            size,
            FakeViewPadding.zero,
            FakeViewPadding(bottom: inset),
          );

          await tester.pumpWidget(wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () {
                  showGeneralDialog(
                    context: c,
                    pageBuilder: (context, a1, a2) => buildManualSearchDialog(context),
                  );
                },
                child: const Text('Open Lyrics Search'),
              ),
            ),
            ctx,
          ));

          await tester.tap(find.text('Open Lyrics Search'));
          await tester.pumpAndSettle();

          tester.expectNoOverflow();

          expect(find.byType(TextField), findsNWidgets(2));
          expect(find.text('Cancel'), findsOneWidget);
          expect(find.text('Search'), findsOneWidget);
        });
      }
    });

    // -------------------------------------------------------------------------
    // 5. Lyrics Search Results Dialog Under Clamping Bounds
    // -------------------------------------------------------------------------
    group('Lyrics Search Results Dialog', () {
      Widget buildResultsDialog(BuildContext context, int count) {
        final double listMaxHeight =
            (MediaQuery.sizeOf(context).height * 0.45).clamp(160.0, 350.0);

        return NixDialog(
          title: 'Select Lyrics',
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: listMaxHeight),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: count,
                itemBuilder: (context, index) {
                  return ListTile(
                    title: Text('Track Result $index'),
                    subtitle: Text('Artist $index • Album $index'),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Builder(
              builder: (dialogContext) {
                return SizedBox(
                  width: double.infinity,
                  child: ExpressiveToneButton(
                    onPressed: () => Navigator.of(dialogContext, rootNavigator: true).pop(),
                    child: const Text('Cancel'),
                  ),
                );
              },
            ),
          ],
        );
      }

      final testCases = [
        {'name': '640x360 with 15 results', 'size': const Size(640, 360), 'inset': 0.0},
        {'name': '960x320 with 15 results', 'size': const Size(960, 320), 'inset': 0.0},
        {'name': '960x320 with 15 results and 100px inset', 'size': const Size(960, 320), 'inset': 100.0},
      ];

      for (final tc in testCases) {
        testWidgets('Lyrics Results on ${tc['name']}', (tester) async {
          final size = tc['size'] as Size;
          final inset = tc['inset'] as double;

          tester.setLandscape(
            size,
            FakeViewPadding.zero,
            FakeViewPadding(bottom: inset),
          );

          await tester.pumpWidget(wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () {
                  showGeneralDialog(
                    context: c,
                    pageBuilder: (context, a1, a2) => buildResultsDialog(context, 15),
                  );
                },
                child: const Text('Open Results'),
              ),
            ),
            ctx,
          ));

          await tester.tap(find.text('Open Results'));
          await tester.pumpAndSettle();

          tester.expectNoOverflow();

          // Scroll down to verify Cancel button accessibility
          final cancelBtn = find.text('Cancel');
          await tester.scrollUntilVisible(
            cancelBtn,
            50,
            scrollable: find.byType(Scrollable).first,
          );
          expect(cancelBtn, findsOneWidget);
          await tester.tap(cancelBtn);
          await tester.pumpAndSettle();

          expect(find.text('Cancel'), findsNothing);
        });
      }
    });

    testWidgets(
      'NixDialog disables nested NixGroupedSection appear animation and dismisses promptly',
      (tester) async {
        tester.setLandscape(const Size(844, 390));

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => NixDialog.show(
                  context: c,
                  title: 'Quick Options',
                  children: [
                    NixGroupedSection(
                      children: [
                        buildNixCardItem(
                          c,
                          title: 'Option One',
                          onTap: () => Navigator.of(c, rootNavigator: true).pop(),
                        ),
                      ],
                    ),
                  ],
                ),
                child: const Text('Open Fast Dialog'),
              ),
            ),
            ctx,
          ),
        );

        await tester.tap(find.text('Open Fast Dialog'));
        await tester.pumpAndSettle();

        final listView = tester.widget<NixListView>(find.byType(NixListView));
        expect(listView.enableAppearAnimation, isFalse);
        expect(listView.enableItemTransitions, isFalse);

        await tester.tap(find.text('Option One'));
        await tester.pumpAndSettle();
        expect(find.text('Quick Options'), findsNothing);
      },
    );
  });
}
