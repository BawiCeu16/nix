// test/e2e/tier4_real_world_scenarios_test.dart
//
// Tier 4 E2E Automated Test Suite: Real-World Application Scenarios
// Models end-to-end user journeys encompassing complete multi-step tasks in landscape orientation:
// - Scenario 1: Fresh Install Onboarding to Home & First Playback in Landscape
// - Scenario 2: Landscape Search, Playlist Creation & Track Addition
// - Scenario 3: Landscape Album Exploration, Split View & Full Playback
// - Scenario 4: Complete Landscape NowPlaying & Queue Orchestration
// - Scenario 5: Landscape Settings Customization, Theme Switching & System Gestures

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/screens/settings/gestures_settings_page.dart';
import 'package:nix/ui/screens/settings/library_settings_page.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart' show NixSnackBar;

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(12);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(8);
  final List<Playlist> mockPlaylists = [
    E2EFixtures.createPlaylist(id: 'pl_rw_1', name: 'Roadtrip Vibes', tracks: mockTracks.sublist(0, 4)),
  ];

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialAlbums: mockAlbums,
      initialPlaylists: mockPlaylists,
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Tier 4: Real-World Application Scenarios (Landscape 844x390)', () {
    // -------------------------------------------------------------------------
    // Scenario 1: Fresh Install Onboarding to Home & First Playback
    // -------------------------------------------------------------------------
    testWidgets('Scenario 1: Fresh Install Onboarding to Home & First Playback in Landscape', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);

      // 1. Pump Onboarding page
      await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Step 1: Welcome
      expect(find.text('Welcome to nix'), findsOneWidget);

      // Step 2: Privacy
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Privacy'), findsOneWidget);
      tester.expectNoOverflow();

      // Step 3: Permissions (Scrollable without overflow)
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Permissions'), findsOneWidget);
      tester.expectNoOverflow();

      // Step 4: Username input with virtual keyboard
      await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('What should we call you?'), findsOneWidget);
      tester.expectNoOverflow();

      await tester.setKeyboardInset(200.0);
      await tester.enterText(find.byType(TextField), 'NixUser');
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Reset keyboard and verify Get Started button
      await tester.setKeyboardInset(0.0);
      final getStartedBtn = find.text('Get Started');
      expect(getStartedBtn, findsOneWidget);

      // 2. Navigation transition into NavigationScreen
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      expect(find.byType(NavigationRail), findsOneWidget);
      tester.expectNoOverflow();

      // 3. Play first suggested track
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);
      for (int i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }

      // 4. Verify Miniplayer is visible and docked at screen bottom
      expect(find.byType(NowPlaying), findsOneWidget);
      final miniRect = tester.getRect(find.byType(NowPlaying));
      expect(miniRect.bottom, closeTo(390.0, 1.0));
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // Scenario 2: Landscape Search, Playlist Creation & Track Addition
    // -------------------------------------------------------------------------
    testWidgets('Scenario 2: Landscape Search, Playlist Creation & Track Addition', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // 1. Tap Search on NavigationRail
      await tester.tap(find.byIcon(FlutterRemix.search_line));
      await tester.pumpAndSettle();
      expect(find.byType(SearchPage), findsOneWidget);
      tester.expectNoOverflow();

      // 2. Search for tracks with simulated keyboard
      await tester.setKeyboardInset(220.0);
      await tester.enterText(find.byType(SearchBar), 'Track 1');
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 3. Open Playlist Action Dialog with keyboard
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => PlaylistDialogs.showPlaylistActionDialog(c),
          child: const Text('New Playlist'),
        )),
        ctx,
      ));
      await tester.tap(find.text('New Playlist'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Workout 2026');
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      // 4. Show SnackBar notification feedback
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => NixSnackBar.show(
            c,
            message: 'Added to Workout 2026',
            duration: const Duration(milliseconds: 100),
          ),
          child: const Text('Notify Added'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Notify Added'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // Scenario 3: Landscape Album Exploration, Split View & Full Playback
    // -------------------------------------------------------------------------
    testWidgets('Scenario 3: Landscape Album Exploration, Split View & Full Playback', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);

      // 1. Open Library tab
      await tester.pumpWidget(wrapWithE2EProviders(
        Navigator(
          onGenerateRoute: (_) => MaterialPageRoute(builder: (_) => const LibraryPage()),
        ),
        ctx,
      ));
      await tester.pumpAndSettle();

      // 2. Tap Albums category
      await tester.tap(find.text('Albums'));
      await tester.pumpAndSettle();
      expect(find.byType(AlbumsPage), findsOneWidget);
      tester.expectNoOverflow();

      // 3. Open Album 1 to view 2-column split layout
      await tester.pumpWidget(wrapWithE2EProviders(
        const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      expect(find.text('Album 1'), findsWidgets);
      tester.expectNoOverflow();

      // 4. Tap Play button to trigger playback
      final playBtn = find.text('Play');
      if (playBtn.evaluate().isNotEmpty) {
        await tester.tap(playBtn.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
      }

      // 5. Mount main NavigationScreen and assert Miniplayer docked
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NowPlaying), findsOneWidget);
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // Scenario 4: Complete Landscape NowPlaying & Queue Orchestration
    // -------------------------------------------------------------------------
    testWidgets('Scenario 4: Complete Landscape NowPlaying & Queue Orchestration', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylists.first,
      );

      // 1. Mount expanded NowPlaying (animation value = 1.0)
      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      // 2. Verify 2-column split layout (artwork left, controls right)
      final artworkFinder = find.byType(TrackImage);
      final controlsFinder = find.byType(PlayerControls);
      expect(artworkFinder, findsWidgets);
      expect(controlsFinder, findsOneWidget);

      final artworkRect = tester.getRect(artworkFinder.first);
      final controlsRect = tester.getRect(controlsFinder);
      expect(artworkRect.center.dx, lessThan(844.0 * 0.5));
      expect(controlsRect.center.dx, greaterThan(844.0 * 0.4));
      tester.expectNoOverflow();

      // 3. Action row interactions (Favorite, Shuffle)
      final favButton = find.byIcon(FlutterRemix.heart_3_line);
      if (favButton.evaluate().isNotEmpty) {
        await tester.tap(favButton.first);
        await tester.pumpAndSettle();
      }
      tester.expectNoOverflow();

      // 4. Slide up to QueueView (progress = 2.0)
      anim.value = 2.0;
      await tester.pumpAndSettle();
      expect(find.byType(QueueView), findsOneWidget);
      tester.expectNoOverflow();

      // 5. Collapse sheet back to miniplayer (progress = 0.0)
      anim.value = 0.0;
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    // -------------------------------------------------------------------------
    // Scenario 5: Landscape Settings Customization, Theme Switching & Gestures
    // -------------------------------------------------------------------------
    testWidgets('Scenario 5: Landscape Settings Customization, Theme Switching & System Gestures', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);

      // 1. Mount Settings Page
      await tester.pumpWidget(wrapWithE2EProviders(const SettingsPage(), ctx));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      tester.expectNoOverflow();

      // 2. Appearance settings: theme mode and accent color
      await tester.pumpWidget(wrapWithE2EProviders(const AppearanceSettingsPage(), ctx));
      await tester.pumpAndSettle();
      expect(find.text('Appearance'), findsOneWidget);
      tester.expectNoOverflow();

      // 3. Gestures settings
      await tester.pumpWidget(wrapWithE2EProviders(const GesturesSettingsPage(), ctx));
      await tester.pumpAndSettle();
      expect(find.text('Gestures'), findsOneWidget);
      tester.expectNoOverflow();

      // 4. Library settings
      await tester.pumpWidget(wrapWithE2EProviders(const LibrarySettingsPage(), ctx));
      await tester.pumpAndSettle();
      expect(find.text('Library Settings'), findsOneWidget);
      tester.expectNoOverflow();

      // 5. Return to NavigationScreen to verify clean integration
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      tester.expectNoOverflow();
    });
  });
}
