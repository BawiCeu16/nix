import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/miniplayer_presence_transition.dart';
import 'package:nix/ui/miniplayer/widgets/expressive_miniplayer_shadow.dart';
import 'package:nix/ui/screens/navigation_screen.dart';

import '../e2e/e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MiniplayerPresenceTransition Tests', () {
    testWidgets('renders SizedBox.shrink when hasTrack is false initially', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MiniplayerPresenceTransition(
              hasTrack: false,
              child: Text('MiniplayerContent'),
            ),
          ),
        ),
      );

      // Should not be visible or mounted in active tree
      expect(find.text('MiniplayerContent'), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });

    testWidgets('fades in smoothly when hasTrack becomes true', (tester) async {
      bool hasTrack = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MiniplayerPresenceTransition(
                  hasTrack: hasTrack,
                  child: const Text('MiniplayerContent'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('MiniplayerContent'), findsNothing);

      // Now set hasTrack = true
      hasTrack = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MiniplayerPresenceTransition(
                  hasTrack: hasTrack,
                  child: const Text('MiniplayerContent'),
                );
              },
            ),
          ),
        ),
      );

      // Initial frame of animation: mounted, opacity starts transitioning
      await tester.pump();
      expect(find.text('MiniplayerContent'), findsOneWidget);

      final initialOpacity = tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byType(MiniplayerPresenceTransition),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value;
      expect(initialOpacity, greaterThanOrEqualTo(0.0));
      expect(initialOpacity, lessThanOrEqualTo(1.0));

      // Advance halfway
      await tester.pump(const Duration(milliseconds: 150));
      final midOpacity = tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byType(MiniplayerPresenceTransition),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value;
      expect(midOpacity, greaterThan(initialOpacity));

      // Complete transition
      await tester.pumpAndSettle();
      final finalOpacity = tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byType(MiniplayerPresenceTransition),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value;
      expect(finalOpacity, equals(1.0));
    });

    testWidgets('fades out smoothly when hasTrack becomes false and unmounts to SizedBox.shrink', (tester) async {
      bool hasTrack = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MiniplayerPresenceTransition(
                  hasTrack: hasTrack,
                  child: const Text('MiniplayerContent'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('MiniplayerContent'), findsOneWidget);

      // Switch hasTrack to false
      hasTrack = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return MiniplayerPresenceTransition(
                  hasTrack: hasTrack,
                  child: const Text('MiniplayerContent'),
                );
              },
            ),
          ),
        ),
      );

      // Should still be mounted and fading out
      await tester.pump();
      expect(find.text('MiniplayerContent'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('MiniplayerContent'), findsOneWidget);
      final fadeOpacity = tester
          .widget<FadeTransition>(
            find.descendant(
              of: find.byType(MiniplayerPresenceTransition),
              matching: find.byType(FadeTransition),
            ),
          )
          .opacity
          .value;
      expect(fadeOpacity, lessThan(1.0));
      expect(fadeOpacity, greaterThan(0.0));

      // Complete reverse fade out
      await tester.pump(const Duration(milliseconds: 200));
      // Once reverse completes, unmounts to SizedBox.shrink
      expect(find.text('MiniplayerContent'), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);
    });
  });

  group('ExpressiveMiniplayerShadow Tests', () {
    testWidgets('returns SizedBox.shrink when isVisible is false initially', (tester) async {
      final sheetAnim = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
        value: 0.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpressiveMiniplayerShadow(
              sheetAnimation: sheetAnim,
              isVisible: false,
              shadowOpacity: 1.0,
            ),
          ),
        ),
      );

      expect(find.byType(Container), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);

      sheetAnim.dispose();
    });

    testWidgets('animates fade in when isVisible becomes true and fades out when false', (tester) async {
      final sheetAnim = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
        value: 0.0,
      );

      bool isVisible = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ExpressiveMiniplayerShadow(
                  sheetAnimation: sheetAnim,
                  isVisible: isVisible,
                  shadowOpacity: 0.8,
                );
              },
            ),
          ),
        ),
      );

      expect(find.byType(Container), findsNothing);

      // Make visible
      isVisible = true;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ExpressiveMiniplayerShadow(
                  sheetAnimation: sheetAnim,
                  isVisible: isVisible,
                  shadowOpacity: 0.8,
                );
              },
            ),
          ),
        ),
      );

      // Animate fade-in
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(Container), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 150));
      expect(find.byType(Container), findsOneWidget);

      // Make invisible again
      isVisible = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return ExpressiveMiniplayerShadow(
                  sheetAnimation: sheetAnim,
                  isVisible: isVisible,
                  shadowOpacity: 0.8,
                );
              },
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(Container), findsOneWidget);

      // Finish fade-out
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(Container), findsNothing);
      expect(find.byType(SizedBox), findsOneWidget);

      sheetAnim.dispose();
    });

    testWidgets('supports custom height while defaulting to 120.0', (tester) async {
      final sheetAnim = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
        value: 0.0,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ExpressiveMiniplayerShadow(
              sheetAnimation: sheetAnim,
              isVisible: true,
              shadowOpacity: 1.0,
              height: 141.0,
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(Container)).height, equals(141.0));
      sheetAnim.dispose();
    });
  });

  group('Landscape NavigationScreen Shadow Styles', () {
    late E2ETestContext ctx;

    setUp(() async {
      final tracks = E2EFixtures.createTrackList(4);
      ctx = await setUpE2ETest(
        initialTracks: tracks,
        initialPlaylists: [E2EFixtures.createPlaylist(tracks: tracks)],
      );
      ctx.currentMusicProvider.setTrackForTest(tracks.first);
    });

    tearDown(() async {
      await tearDownE2ETest(ctx);
    });

    Container? findMiniplayerSurfaceCard(WidgetTester tester) {
      final containers = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(NowPlaying),
          matching: find.byType(Container),
        ),
      );
      for (final container in containers) {
        final decoration = container.decoration;
        if (decoration is BoxDecoration &&
            decoration.borderRadius != null &&
            decoration.boxShadow != null) {
          return container;
        }
      }
      return null;
    }

    testWidgets(
      'supports both Expressive and Classic Drop Shadow styles in landscape without overlapping NavigationRail',
      (tester) async {
        Future<void> updateSetting(VoidCallback mutate) async {
          await tester.runAsync(() async {
            final completer = Completer<void>();
            void listener() {
              if (!completer.isCompleted) {
                completer.complete();
              }
            }

            ctx.settingsProvider.addListener(listener);
            mutate();
            try {
              await completer.future.timeout(const Duration(seconds: 2));
            } finally {
              ctx.settingsProvider.removeListener(listener);
            }
          });
        }

        tester.setLandscape(
          const Size(844, 390),
          const FakeViewPadding(bottom: 21),
        );
        if (!ctx.settingsProvider.showMiniplayerShadow) {
          await updateSetting(
            () => ctx.settingsProvider.setShowMiniplayerShadow(true),
          );
        }
        if (ctx.settingsProvider.miniplayerShadowStyle !=
            MiniplayerShadowStyle.expressive) {
          await updateSetting(
            () => ctx.settingsProvider.setMiniplayerShadowStyle(
              MiniplayerShadowStyle.expressive,
            ),
          );
        }
        if (ctx.settingsProvider.miniplayerShadowOpacity != 1.0) {
          await updateSetting(
            () => ctx.settingsProvider.setMiniplayerShadowOpacity(1.0),
          );
        }
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final railRect = tester.getRect(find.byType(NavigationRail));

        // Expressive mode: gradient container mounted to the right of NavigationRail, no BoxShadow on miniplayer card
        final expressiveFinder = find.descendant(
          of: find.byType(ExpressiveMiniplayerShadow),
          matching: find.byType(Container),
        );
        expect(expressiveFinder, findsOneWidget);
        final shadowRect = tester.getRect(expressiveFinder);
        expect(shadowRect.left, closeTo(railRect.right, 0.5));
        expect(shadowRect.right, closeTo(844.0, 0.5));
        expect(shadowRect.bottom, closeTo(390.0, 0.5));
        expect(shadowRect.height, closeTo(141.0, 0.5));
        expect(findMiniplayerSurfaceCard(tester), isNull);

        // Switch to Classic Drop Shadow: Expressive gradient unmounts, BoxShadow renders on miniplayer card
        await updateSetting(
          () => ctx.settingsProvider.setMiniplayerShadowStyle(
            MiniplayerShadowStyle.classic,
          ),
        );
        await tester.pumpAndSettle();
        expect(expressiveFinder, findsNothing);
        final classicCard = findMiniplayerSurfaceCard(tester);
        expect(classicCard, isNotNull);
        final boxShadow =
            (classicCard!.decoration! as BoxDecoration).boxShadow!.single;
        expect(boxShadow.blurRadius, equals(15.0));
        expect(boxShadow.offset, equals(const Offset(0, 4)));

        // Disable Miniplayer Shadow: both styles unmount cleanly
        await updateSetting(
          () => ctx.settingsProvider.setShowMiniplayerShadow(false),
        );
        await tester.pumpAndSettle();
        expect(expressiveFinder, findsNothing);
        expect(findMiniplayerSurfaceCard(tester), isNull);

        // Re-enable Expressive and verify shadow fades out when NowPlaying expands
        await updateSetting(
          () => ctx.settingsProvider.setShowMiniplayerShadow(true),
        );
        await updateSetting(
          () => ctx.settingsProvider.setMiniplayerShadowStyle(
            MiniplayerShadowStyle.expressive,
          ),
        );
        await tester.pumpAndSettle();
        expect(expressiveFinder, findsOneWidget);

        final nowPlayingWidget = tester.widget<NowPlaying>(
          find.byType(NowPlaying),
        );
        nowPlayingWidget.animation.value = 1.0;
        await tester.pump();
        expect(expressiveFinder, findsNothing);
        tester.expectNoOverflow();
      },
    );
  });
}
