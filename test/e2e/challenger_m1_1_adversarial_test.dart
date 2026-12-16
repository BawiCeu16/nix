// test/e2e/challenger_m1_1_adversarial_test.dart
//
// Adversarial Empirical Stress Test Suite for Milestone 1 (Navigation Shell)
// Authored by challenger_m1_1_gen1.
//
// Focus areas:
// 1. Rapid orientation switching (Portrait <-> Landscape)
// 2. Extreme aspect ratios and boundary dimensions:
//    640x360, 844x390, 915x412, 1280x800, 960x320, 800x300, 600x600, 1600x400
// 3. Tab switching & deep sub-navigator persistence across orientation changes
// 4. Unmount safety and controller lifecycle stress
// 5. PopScope back-button navigation arbitration across nested routes, dialogs, and player
// 6. Safe area cutouts and dynamic inset propagation

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(10);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(6);
  final List<Artist> mockArtists = E2EFixtures.createArtistList(4);
  final List<Playlist> mockPlaylists = [
    E2EFixtures.createPlaylist(id: 'c1_p1', name: 'Challenger Queue', tracks: mockTracks),
  ];

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialAlbums: mockAlbums,
      initialArtists: mockArtists,
      initialPlaylists: mockPlaylists,
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Challenger M1.1 Adversarial Verification Suite', () {
    // -------------------------------------------------------------------------
    // 1. Rapid Orientation Switching
    // -------------------------------------------------------------------------
    testWidgets('ADV-1-01: Rapid alternating orientation flips (10 cycles)', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(find.byType(NowPlaying), findsOneWidget);

      for (int i = 0; i < 10; i++) {
        if (i.isEven) {
          // Flip to Landscape
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          tester.expectNoOverflow();
          expect(find.byType(NavigationRail), findsOneWidget, reason: 'Cycle $i: Rail must render in landscape');
          expect(find.byType(NavigationBar), findsNothing, reason: 'Cycle $i: Bar must not render in landscape');
        } else {
          // Flip to Portrait
          tester.setPortrait(E2EResolutions.phonePortrait);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 16));
          tester.expectNoOverflow();
          expect(find.byType(NavigationBar), findsOneWidget, reason: 'Cycle $i: Bar must render in portrait');
          expect(find.byType(NavigationRail), findsNothing, reason: 'Cycle $i: Rail must not render in portrait');
        }
      }

      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // 2. Boundary Dimensions Matrix & Aspect Ratios
    // -------------------------------------------------------------------------
    group('ADV-1-02: Boundary Dimensions Matrix & Aspect Ratios', () {
      final boundarySizes = <String, Size>{
        'Compact 16:9 Phone (640x360)': const Size(640, 360),
        'Modern iPhone (844x390)': const Size(844, 390),
        'Standard Android (915x412)': const Size(915, 412),
        'Tablet (1280x800)': const Size(1280, 800),
        'Ultra-Short / Wide 3:1 (960x320)': const Size(960, 320),
        'Split-Screen 2.67:1 (800x300)': const Size(800, 300),
        'Square Aspect Ratio 1:1 (600x600)': const Size(600, 600),
        'Ultra-Wide 4:1 (1600x400)': const Size(1600, 400),
        'Near-Square Landscape (601x600)': const Size(601, 600),
        'Near-Square Portrait (600x601)': const Size(600, 601),
      };

      boundarySizes.forEach((name, size) {
        testWidgets('Dimension: $name', (tester) async {
          final bool isLandscape = size.width > size.height;
          if (isLandscape) {
            tester.setLandscape(size);
          } else {
            tester.setPortrait(size);
          }

          ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

          await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
          await tester.pumpAndSettle();

          tester.expectNoOverflow();

          if (isLandscape) {
            expect(find.byType(NavigationRail), findsOneWidget);
            expect(find.byType(NavigationBar), findsNothing);

            // Miniplayer rail clearance check
            final npFinder = find.byType(NowPlaying);
            if (npFinder.evaluate().isNotEmpty) {
              final npRect = tester.getRect(npFinder);
              expect(npRect.left, greaterThanOrEqualTo(72.0),
                  reason: '$name: NowPlaying left must clear rail');
              expect(npRect.bottom, closeTo(size.height, 1.0),
                  reason: '$name: Miniplayer must sit flush at bottom in landscape');
            }
          } else {
            expect(find.byType(NavigationBar), findsOneWidget);
            expect(find.byType(NavigationRail), findsNothing);
          }
        });
      });
    });

    // -------------------------------------------------------------------------
    // 3. Tab Switching & Sub-Navigator State Persistence across Rotations
    // -------------------------------------------------------------------------
    testWidgets('ADV-1-03: Sub-navigator deep stack persistence across tab switches and rotations', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Navigate to Library (Index 2)
      await tester.tap(find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(FlutterRemix.music_2_line),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryPage), findsOneWidget);

      // Push a custom sub-page onto Library navigator
      final libContext = tester.element(find.byType(LibraryPage));
      Navigator.of(libContext).push(
        MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(child: Text('DeepLibrarySubRoute')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('DeepLibrarySubRoute'), findsOneWidget);

      // Switch to Search tab
      await tester.tap(find.byIcon(FlutterRemix.search_line));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);

      // Rotate to portrait while on Search tab
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NavigationBar), findsOneWidget);

      // Switch to Settings tab in portrait
      await tester.tap(find.descendant(
        of: find.byType(NavigationBar),
        matching: find.byIcon(FlutterRemix.settings_3_line),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);

      // Rotate back to landscape while on Settings tab
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NavigationRail), findsOneWidget);

      // Switch back to Library tab
      await tester.tap(find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(FlutterRemix.music_2_line),
      ));
      await tester.pumpAndSettle();

      // Deep route MUST still be mounted and visible!
      expect(find.text('DeepLibrarySubRoute'), findsOneWidget);
      tester.expectNoOverflow();

      // Pop the route and verify we are back at LibraryPage
      Navigator.of(tester.element(find.text('DeepLibrarySubRoute'))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(LibraryPage), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 4. Unmount Safety & Lifecycle Stress
    // -------------------------------------------------------------------------
    testWidgets('ADV-1-04: Unmount safety under rapid mount/unmount and active animation', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);

      // 0-frame and 1-frame rapid unmounts
      for (int i = 0; i < 5; i++) {
        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
      }

      // Mount, trigger playback change, immediately unmount
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pump();
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();

      // Mount full NavigationScreen again to ensure zero permanent side effects
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // 5. PopScope Back Navigation Arbitration
    // -------------------------------------------------------------------------
    testWidgets('ADV-1-05: PopScope back-button arbitration with nested routes and dialogs', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // 1. Push nested route on Home tab
      final homeContext = tester.element(find.byType(HomePage));
      Navigator.of(homeContext).push(
        MaterialPageRoute(
          builder: (_) => const Scaffold(
            body: Center(child: Text('HomeDetailRoute')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('HomeDetailRoute'), findsOneWidget);

      // Verify nested navigator pops before app root
      final nestedNav = Navigator.of(tester.element(find.text('HomeDetailRoute')));
      expect(nestedNav.canPop(), isTrue);
      nestedNav.pop();
      await tester.pumpAndSettle();
      expect(find.text('HomeDetailRoute'), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);

      // 2. Push a dialog on the root navigator
      showDialog(
        context: tester.element(find.byType(HomePage)),
        useRootNavigator: true,
        builder: (_) => const AlertDialog(
          title: Text('TestModalDialog'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('TestModalDialog'), findsOneWidget);

      // Pop root dialog
      Navigator.of(tester.element(find.text('TestModalDialog')), rootNavigator: true).pop();
      await tester.pumpAndSettle();
      expect(find.text('TestModalDialog'), findsNothing);
      expect(find.byType(HomePage), findsOneWidget);

      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // 6. Safe Area Dynamic Notch Shift
    // -------------------------------------------------------------------------
    testWidgets('ADV-1-06: Dynamic safe area cutout shift in landscape', (tester) async {
      // 1. Left asymmetric notch
      tester.setViewport(
        E2EResolutions.phoneLandscapeStandard,
        padding: const FakeViewPadding(left: 60, right: 0, bottom: 20),
      );
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      final railInitial = tester.getTopLeft(find.byType(NavigationRail));
      expect(railInitial.dx, greaterThanOrEqualTo(60.0));

      // 2. Trailing notch shift
      tester.setViewport(
        E2EResolutions.phoneLandscapeStandard,
        padding: const FakeViewPadding(left: 0, right: 60, bottom: 20),
      );
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      final railShifted = tester.getTopLeft(find.byType(NavigationRail));
      expect(railShifted.dx, equals(0.0));
    });
  });
}
