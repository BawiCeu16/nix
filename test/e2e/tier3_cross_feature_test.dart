// test/e2e/tier3_cross_feature_test.dart
//
// Tier 3 E2E Automated Test Suite: Cross-Feature Interactions & Combinations
// Validates pairwise combinations of features operating concurrently in landscape orientation:
// - E2E-T3-01: Background Audio + Tab Switching via NavigationRail
// - E2E-T3-02: NowPlaying Sheet Expansion + Live Device Rotation
// - E2E-T3-03: Landscape NowPlaying + Modal Dialogs & Menus
// - E2E-T3-04: Landscape Queue Reordering + Real-Time Track Change
// - E2E-T3-05: Landscape Search Input + SnackBar Notification Feedback

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix_design/nix_design.dart' show NixSnackBar;

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(8);
  final Playlist mockPlaylist = E2EFixtures.createPlaylist(
    id: 'pl_cross_test',
    name: 'Cross Feature Playlist',
    tracks: mockTracks,
  );

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialPlaylists: [mockPlaylist],
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Tier 3: Cross-Feature Interactions (Landscape 844x390)', () {
    // -------------------------------------------------------------------------
    // E2E-T3-01: Background Audio + NavigationRail Tab Switching
    // -------------------------------------------------------------------------
    testWidgets('E2E-T3-01: Background Audio + Tab Switching via NavigationRail', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Assert NavigationRail and Miniplayer presence
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.byType(NowPlaying), findsOneWidget);
      expect(ctx.currentMusicProvider.isPlaying, isTrue);

      // 1. Switch to Search tab
      await tester.tap(find.byIcon(FlutterRemix.search_line));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
      expect(ctx.currentMusicProvider.isPlaying, isTrue);
      expect(find.byType(NowPlaying), findsOneWidget);
      tester.expectNoOverflow();

      // 2. Switch to Library tab
      await tester.tap(find.descendant(
        of: find.byType(NavigationRail),
        matching: find.byIcon(FlutterRemix.music_2_line),
      ));
      await tester.pumpAndSettle();
      expect(find.byType(LibraryPage), findsOneWidget);
      expect(ctx.currentMusicProvider.isPlaying, isTrue);
      tester.expectNoOverflow();

      // 3. Switch to Settings tab
      await tester.tap(find.byIcon(FlutterRemix.settings_3_line));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(ctx.currentMusicProvider.isPlaying, isTrue);
      tester.expectNoOverflow();

      // 4. Switch back to Home tab
      await tester.tap(find.byIcon(FlutterRemix.home_line));
      await tester.pumpAndSettle();
      expect(find.byType(HomePage), findsOneWidget);
      expect(ctx.currentMusicProvider.isPlaying, isTrue);
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // E2E-T3-02: NowPlaying Sheet Expansion + Live Device Rotation
    // -------------------------------------------------------------------------
    testWidgets('E2E-T3-02: NowPlaying Sheet Expansion + Live Device Rotation', (tester) async {
      // 1. Start in portrait with track playing
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
      );

      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 2. Rotate to landscape while expanded
      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);

      // 3. Collapse sheet to miniplayer in landscape
      anim.value = 0.0;
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 4. Rotate back to portrait while collapsed
      await tester.rotateToPortrait(E2EResolutions.phonePortrait);
      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    // -------------------------------------------------------------------------
    // E2E-T3-03: Landscape NowPlaying + Modal Dialogs & Menus
    // -------------------------------------------------------------------------
    testWidgets('E2E-T3-03: Landscape NowPlaying + Modal Dialogs & Menus', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      late BuildContext rootCtx;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          rootCtx = c;
          final anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(
            body: Stack(
              children: [
                NowPlaying(animation: anim, bottomInset: 0.0),
                Positioned(
                  top: 10,
                  right: 10,
                  child: ElevatedButton(
                    onPressed: () => SleepTimerDialog.show(c),
                    child: const Text('Open Timer'),
                  ),
                ),
              ],
            ),
          );
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      // Open SleepTimerDialog over expanded landscape player
      await tester.tap(find.text('Open Timer'));
      await tester.pumpAndSettle();

      expect(find.text('Sleep Timer'), findsOneWidget);
      tester.expectNoOverflow();

      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Open TrackInfoDialog over expanded player
      TrackInfoDialog.show(
        rootCtx,
        title: mockTracks.first.title,
        artist: mockTracks.first.artist,
        album: mockTracks.first.album,
        trackId: mockTracks.first.id,
      );
      await tester.pumpAndSettle();

      expect(find.text(mockTracks.first.title), findsWidgets);
      tester.expectNoOverflow();

      await tester.ensureVisible(find.text('CLOSE'));
      await tester.tap(find.text('CLOSE'));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // E2E-T3-04: Landscape Queue Reordering + Real-Time Track Change
    // -------------------------------------------------------------------------
    testWidgets('E2E-T3-04: Landscape Queue Reordering + Real-Time Track Change', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
      );

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          final anim = AnimationController(vsync: tester, value: 2.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      expect(find.byType(QueueView), findsOneWidget);
      tester.expectNoOverflow();

      // Reorder playlist tracks programmatically and notify
      await ctx.musicProvider.reorderPlaylistTracks(mockPlaylist.id, 3, 1);
      await tester.pumpAndSettle();

      // Trigger track advance
      await ctx.currentMusicProvider.playNext();
      await tester.pumpAndSettle();

      expect(ctx.currentMusicProvider.currentTrack, isNotNull);
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // E2E-T3-05: Landscape Search Input + SnackBar Notification Feedback
    // -------------------------------------------------------------------------
    testWidgets('E2E-T3-05: Landscape Search Input + SnackBar Notification Feedback', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.setKeyboardInset(220.0);

      await tester.pumpWidget(wrapWithE2EProviders(
        Scaffold(
          body: Stack(
            children: [
              const SearchPage(),
              Positioned(
                top: 60,
                right: 20,
                child: Builder(builder: (c) => ElevatedButton(
                  onPressed: () => NixSnackBar.show(
                    c,
                    message: 'Added to Playlist',
                    duration: const Duration(milliseconds: 100),
                  ),
                  child: const Text('Add Track'),
                )),
              ),
            ],
          ),
        ),
        ctx,
      ));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(SearchBar), 'Acoustic');
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.tap(find.text('Add Track'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });
}
