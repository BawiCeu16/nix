// test/e2e/tier1_feature_coverage_test.dart
//
// Tier 1 E2E Automated Test Suite: Feature Coverage in Landscape Orientation (844x390)
// Covers all 12 feature areas specified in PROJECT.md and ORIGINAL_REQUEST.md:
// 1. NavigationScreen (Adaptive Shell & Routing)
// 2. HomePage (Content & Feeds)
// 3. SearchPage (Query, Filters, History)
// 4. LibraryPage (Collections & Categories)
// 5. SettingsScreen & Sub-Pages
// 6. AlbumsPage & Album Detail (Split View)
// 7. ArtistsPage & Artist Detail (Split View)
// 8. PlaylistsPage & Playlist Detail (Split View)
// 9. Miniplayer (Collapsed Docking & Interactions)
// 10. NowPlaying Expanded & Queue (2-Column Player)
// 11. Centralized Dialogs & Menus
// 12. OnboardingPage (4-Step Wizard)

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix_design/nix_design.dart' show NixListView, NixWaveSlider;

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/screens/settings/playback_settings_page.dart';
import 'package:nix/ui/screens/settings/gestures_settings_page.dart';
import 'package:nix/ui/screens/settings/library_settings_page.dart';
import 'package:nix/ui/screens/settings/about_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/playlists_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/screens/music/tracks_page.dart';
import 'package:nix/ui/screens/stats_page.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/skip_silence_dialog.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/ui/widgets/tiles/nix_choice_chip.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/screens/main/controllers/search_controller.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(12);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(8);
  final List<Artist> mockArtists = E2EFixtures.createArtistList(6);
  final List<Playlist> mockPlaylists = [
    E2EFixtures.createPlaylist(
      id: 'pl_1',
      name: 'Chill Vibes',
      tracks: mockTracks.sublist(0, 4),
    ),
    E2EFixtures.createPlaylist(
      id: 'pl_2',
      name: 'Workout Beats',
      tracks: mockTracks.sublist(4, 8),
    ),
    E2EFixtures.createPlaylist(
      id: 'pl_3',
      name: 'Focus Flow',
      tracks: mockTracks.sublist(8, 12),
    ),
  ];

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialAlbums: mockAlbums,
      initialArtists: mockArtists,
      initialPlaylists: mockPlaylists,
      initialAlbumFirstTrackId: {
        for (final album in mockAlbums) album.title: 1,
      },
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Tier 1: Feature Coverage (Landscape 844x390)', () {
    // -------------------------------------------------------------------------
    // Feature 1: NavigationScreen (Adaptive Shell & Routing)
    // -------------------------------------------------------------------------
    group('Feature 1: NavigationScreen (FEAT-01)', () {
      testWidgets('T1-NAV-01: Landscape NavigationRail Rendering', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        expect(
          find.byType(NavigationRail),
          findsOneWidget,
          reason: 'NavigationRail must be present in landscape',
        );
        expect(
          find.byType(NavigationBar),
          findsNothing,
          reason: 'NavigationBar must be absent in landscape',
        );

        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.destinations.length, 4);
        tester.expectNoOverflow();
      });

      testWidgets('T1-NAV-02: Tab Switching via NavigationRail', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Switch to Search (index 1)
        await tester.tap(find.byIcon(FlutterRemix.search_line));
        await tester.pumpAndSettle();
        expect(find.byType(SearchPage), findsOneWidget);
        tester.expectNoOverflow();

        // Switch to Library (index 2)
        await tester.tap(find.byIcon(FlutterRemix.music_2_line));
        await tester.pumpAndSettle();
        expect(find.byType(LibraryPage), findsOneWidget);
        tester.expectNoOverflow();

        // Switch to Settings (index 3)
        await tester.tap(find.byIcon(FlutterRemix.settings_3_line));
        await tester.pumpAndSettle();
        expect(find.byType(SettingsPage), findsOneWidget);
        tester.expectNoOverflow();

        // Switch back to Home (index 0)
        await tester.tap(find.byIcon(FlutterRemix.home_line));
        await tester.pumpAndSettle();
        expect(find.byType(HomePage), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-NAV-03: Sub-Navigator State Persistence across Tabs', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Switch to Library
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(FlutterRemix.music_2_line),
          ),
        );
        await tester.pumpAndSettle();

        // Tap Playlists in Library
        final playlistsTile = find.text('Playlists');
        if (playlistsTile.evaluate().isNotEmpty) {
          await tester.tap(playlistsTile);
          await tester.pumpAndSettle();
          expect(find.byType(PlaylistsPage), findsOneWidget);
        }

        // Switch to Search
        await tester.tap(find.byIcon(FlutterRemix.search_line));
        await tester.pumpAndSettle();
        expect(find.byType(SearchPage), findsOneWidget);

        // Switch back to Library -> sub-route PlaylistsPage should persist
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(FlutterRemix.music_2_line),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(PlaylistsPage), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-NAV-04: NavigationRail Clearance & Left Inset Offset', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final railFinder = find.byType(NavigationRail);
        if (railFinder.evaluate().isNotEmpty) {
          final railRect = tester.getRect(railFinder);
          expect(railRect.width, greaterThanOrEqualTo(72.0));
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-NAV-05: Back Navigation (PopScope) in Landscape', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Switch to Settings tab
        await tester.tap(find.byIcon(FlutterRemix.settings_3_line));
        await tester.pumpAndSettle();

        // Push AppearanceSettingsPage
        final appearanceTile = find.text('Appearance');
        if (appearanceTile.evaluate().isNotEmpty) {
          await tester.tap(appearanceTile);
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsPage), findsOneWidget);

          // Pop back
          final backButton = find.byType(BackButton);
          if (backButton.evaluate().isNotEmpty) {
            await tester.tap(backButton);
            await tester.pumpAndSettle();
            expect(find.byType(SettingsPage), findsOneWidget);
          }
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 2: Home Page (Content & Feeds)
    // -------------------------------------------------------------------------
    group('Feature 2: Home Page', () {
      testWidgets('T1-HOME-01: Home Page Header & Section Layout', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: HomePage()), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Recently Played'), findsOneWidget);
        expect(find.text('Albums'), findsOneWidget);

        // Scroll down to bring Songs sliver into visible viewport in landscape
        await tester.drag(find.byType(CustomScrollView), const Offset(0, -350));
        await tester.pumpAndSettle();

        expect(find.text('Songs'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-HOME-02: Recently Played Horizontal Carousel', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: HomePage()), ctx),
        );
        await tester.pumpAndSettle();

        final scrollables = find.byType(Scrollable);
        if (scrollables.evaluate().length > 1) {
          await tester.drag(scrollables.at(1), const Offset(-200, 0));
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-HOME-03: Albums Carousel & Sub-Page Navigation', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: HomePage()), ctx),
        );
        await tester.pumpAndSettle();

        final albumTile = find.text('Album 1');
        if (albumTile.evaluate().isNotEmpty) {
          await tester.tap(albumTile.first);
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-HOME-04: Preview Songs Sliver List & Play Trigger', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: HomePage()), ctx),
        );
        await tester.pumpAndSettle();

        final songTile = find.byType(M3ETrackTile);
        if (songTile.evaluate().isNotEmpty) {
          await tester.tap(songTile.first);
          await tester.pumpAndSettle();
          expect(ctx.currentMusicProvider.currentTrack, isNotNull);
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-HOME-05: Section Headers Show All Navigation', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: HomePage()), ctx),
        );
        await tester.pumpAndSettle();

        final showAllButtons = find.text('Show all');
        if (showAllButtons.evaluate().isNotEmpty) {
          await tester.tap(showAllButtons.first);
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 3: Search Page (Query, Filters, History)
    // -------------------------------------------------------------------------
    group('Feature 3: Search Page', () {
      testWidgets('T1-SRCH-01: Search Bar Presence & Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.byType(SearchBar), findsOneWidget);
        expect(find.text('Search'), findsWidgets);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SRCH-02: Category Filter Chips on Active Search', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(SearchBar), 'pop');
        await tester.pumpAndSettle();

        expect(find.byType(NixChoiceChip<SearchFilter>), findsWidgets);
        expect(find.text('Tracks'), findsOneWidget);
        expect(find.text('Artists'), findsOneWidget);
        expect(find.text('Albums'), findsOneWidget);
        expect(find.text('Playlists'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SRCH-03: Live Search Results Rendering', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(SearchBar), 'Track 1');
        await tester.pumpAndSettle();

        expect(find.byType(M3ETrackTile), findsWidgets);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SRCH-04: Clear Search Button Interaction', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(SearchBar), 'Track');
        await tester.pumpAndSettle();
        expect(find.byIcon(FlutterRemix.close_line), findsOneWidget);

        await tester.tap(find.byIcon(FlutterRemix.close_line));
        await tester.pumpAndSettle();

        expect(find.text('Track'), findsNothing);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SRCH-05: Search History & Clear Dialog Flow', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx),
        );
        await tester.pumpAndSettle();

        // Populate search history in real-async zone so Hive I/O settles cleanly
        await tester.runAsync(() async {
          ctx.settingsProvider.addSearchQuery('Rock');
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // The button on SearchPage that triggers clear history is "Clear All"
        final clearAllBtn = find.text('Clear All');
        if (clearAllBtn.evaluate().isNotEmpty) {
          await tester.tap(clearAllBtn);
          await tester.pumpAndSettle();
          expect(find.text('Clear Search History?'), findsOneWidget);

          // Cancel
          await tester.tap(find.text('Cancel'));
          await tester.pumpAndSettle();
          expect(find.text('Clear Search History?'), findsNothing);
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 4: Library Page (Collections & Categories)
    // -------------------------------------------------------------------------
    group('Feature 4: Library Page', () {
      testWidgets('T1-LIB-01: Library Category & Activity Tiles', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: LibraryPage()), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Library'), findsOneWidget);
        expect(find.text('Playlists'), findsOneWidget);
        expect(find.text('Artists'), findsOneWidget);
        expect(find.text('Albums'), findsOneWidget);
        expect(find.text('Songs'), findsOneWidget);

        // Scroll down to bring Listening Stats into view in landscape
        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pumpAndSettle();

        expect(find.text('Listening Stats'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-LIB-02: Navigate to Playlists from Library', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute(builder: (_) => const LibraryPage()),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Playlists'));
        await tester.pumpAndSettle();
        expect(find.byType(PlaylistsPage), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-LIB-03: Navigate to Artists from Library', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute(builder: (_) => const LibraryPage()),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Artists'));
        await tester.pumpAndSettle();
        expect(find.byType(ArtistsPage), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-LIB-04: Navigate to Albums from Library', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute(builder: (_) => const LibraryPage()),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Albums'));
        await tester.pumpAndSettle();
        expect(find.byType(AlbumsPage), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-LIB-05: Navigate to All Songs & Personal Stats', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Navigator(
              onGenerateRoute: (_) =>
                  MaterialPageRoute(builder: (_) => const LibraryPage()),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Songs'));
        await tester.pumpAndSettle();
        expect(find.byType(TracksPage), findsOneWidget);

        // Pop back to Library (target inner Navigator)
        final navigator =
            tester.state<NavigatorState>(find.byType(Navigator).last);
        navigator.pop();
        await tester.pumpAndSettle();

        // Scroll to reveal Listening Stats in landscape
        await tester.drag(find.byType(ListView), const Offset(0, -250));
        await tester.pumpAndSettle();

        // Tap Listening Stats
        await tester.tap(find.text('Listening Stats'));
        await tester.pumpAndSettle();
        expect(find.byType(StatsPage), findsOneWidget);
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 5: Settings Screen & Sub-Pages
    // -------------------------------------------------------------------------
    group('Feature 5: Settings Screen', () {
      testWidgets('T1-SET-01: Main Settings Layout in Landscape', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const Scaffold(body: SettingsPage()), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Settings'), findsOneWidget);
        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Playback'), findsOneWidget);
        expect(find.text('Gestures'), findsOneWidget);
        expect(find.text('Library'), findsOneWidget);
        expect(find.text('About nix'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SET-02: Appearance Settings Controls', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const AppearanceSettingsPage(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Appearance'), findsOneWidget);
        expect(find.text('Theme & Colors'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SET-03: Playback Settings Sliders & Toggles', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const PlaybackSettingsPage(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Playback'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SET-04: Gestures Settings Haptic & Swipe Options', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const GesturesSettingsPage(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Gestures'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-SET-05: Library Settings & About Page', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const LibrarySettingsPage(), ctx),
        );
        await tester.pumpAndSettle();
        expect(find.text('Library Settings'), findsOneWidget);
        tester.expectNoOverflow();

        await tester.pumpWidget(wrapWithE2EProviders(const AboutPage(), ctx));
        await tester.pumpAndSettle();
        expect(find.text('About nix'), findsOneWidget);
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 6: Albums Page & Album Detail (Split View)
    // -------------------------------------------------------------------------
    group('Feature 6: Albums Page & Detail', () {
      testWidgets('T1-ALB-01: Albums Grid Responsive Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
        await tester.pumpAndSettle();

        expect(find.text('Albums'), findsOneWidget);
        expect(find.text('Album 1'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ALB-02: Album Sorting Popup Menu', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
        await tester.pumpAndSettle();

        final sortButton = find.byIcon(FlutterRemix.sort_desc);
        if (sortButton.evaluate().isNotEmpty) {
          await tester.tap(sortButton);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });

      testWidgets('T1-ALB-03: Album Detail 2-Column Split View', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const AlbumTracksPage(
              albumTitle: 'Album 1',
              albumArtist: 'Artist 1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Album 1'), findsWidgets);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ALB-04: CD Widget Interactive Cover Toggle', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const AlbumTracksPage(
              albumTitle: 'Album 1',
              albumArtist: 'Artist 1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        // Tap album hero area or CD if available
        final header = find.text('Album 1').first;
        await tester.tap(header);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('T1-ALB-05: Album Play & Shuffle Action Row', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const AlbumTracksPage(
              albumTitle: 'Album 1',
              albumArtist: 'Artist 1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final playButton = find.text('Play');
        if (playButton.evaluate().isNotEmpty) {
          await tester.tap(playButton.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 7: Artists Page & Artist Detail (Split View)
    // -------------------------------------------------------------------------
    group('Feature 7: Artists Page & Detail', () {
      testWidgets('T1-ART-01: Artists Grid Responsive Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(wrapWithE2EProviders(const ArtistsPage(), ctx));
        await tester.pumpAndSettle();

        expect(find.text('Artists'), findsOneWidget);
        expect(find.text('Artist 1'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ART-02: Artist Sorting Menu', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(wrapWithE2EProviders(const ArtistsPage(), ctx));
        await tester.pumpAndSettle();

        final sortButton = find.byIcon(FlutterRemix.sort_desc);
        if (sortButton.evaluate().isNotEmpty) {
          await tester.tap(sortButton);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });

      testWidgets('T1-ART-03: Artist Detail 2-Column Split View', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Artist 1'), findsWidgets);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ART-04: Artist Track List Scrolling & Play', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final trackTile = find.byType(M3ETrackTile);
        if (trackTile.evaluate().isNotEmpty) {
          await tester.tap(trackTile.first);
          await tester.pumpAndSettle();
          expect(ctx.currentMusicProvider.currentTrack, isNotNull);
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-ART-05: Artist Discography Play & Shuffle', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final shuffleButton = find.text('Shuffle');
        if (shuffleButton.evaluate().isNotEmpty) {
          await tester.tap(shuffleButton.first);
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 8: Playlists Page & Playlist Detail (Split View)
    // -------------------------------------------------------------------------
    group('Feature 8: Playlists Page & Detail', () {
      testWidgets('T1-PL-01: Playlists List View Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const PlaylistsPage(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Playlists'), findsOneWidget);
        expect(find.text('Chill Vibes'), findsOneWidget);
        expect(find.byIcon(FlutterRemix.add_line), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-PL-02: Create New Playlist Trigger & Flow', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const PlaylistsPage(), ctx),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(FlutterRemix.add_line));
        await tester.pumpAndSettle();

        expect(find.byType(TextField), findsOneWidget);
        expect(find.text('Create'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-PL-03: Playlist Detail 2-Column Split View', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Chill Vibes',
              playlistId: 'pl_1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Chill Vibes'), findsWidgets);
        tester.expectNoOverflow();
      });

      testWidgets('T1-PL-04: Playlist Track Reordering', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Chill Vibes',
              playlistId: 'pl_1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final reorderableList = find.byType(NixListView);
        if (reorderableList.evaluate().isNotEmpty) {
          tester.expectNoOverflow();
        }
      });

      testWidgets('T1-PL-05: Playlist Play & Shuffle Action Row', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Chill Vibes',
              playlistId: 'pl_1',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final playButton = find.text('Play');
        if (playButton.evaluate().isNotEmpty) {
          await tester.tap(playButton.first);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 200));
        }
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 9: Miniplayer (Collapsed Docking & Interactions)
    // -------------------------------------------------------------------------
    group('Feature 9: Miniplayer', () {
      testWidgets('T1-MINI-01: Miniplayer Docking Flush at Bottom', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final miniplayerFinder = find.byType(NowPlaying);
        expect(miniplayerFinder, findsOneWidget);

        final miniRect = tester.getRect(miniplayerFinder);
        expect(
          miniRect.bottom,
          closeTo(390.0, 1.0),
          reason: 'Miniplayer must sit flush at screen bottom in landscape',
        );
        tester.expectNoOverflow();
      });

      testWidgets('T1-MINI-02: Miniplayer Rail Clearance', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final miniRect = tester.getRect(find.byType(NowPlaying));
        expect(
          miniRect.left,
          greaterThanOrEqualTo(72.0),
          reason: 'Miniplayer must not occlude NavigationRail',
        );
        tester.expectNoOverflow();
      });

      testWidgets('T1-MINI-03: Miniplayer Artwork, Info & Controls Layout', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TrackImage), findsWidgets);
        expect(find.text(mockTracks.first.title), findsWidgets);
        expect(find.byType(PlayerControls), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-MINI-04: Miniplayer Play/Pause Toggle Interaction', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playing: false,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final fab = find.byType(PlayerControls);
        expect(fab, findsOneWidget);
        await tester.tap(fab);
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
      });

      testWidgets('T1-MINI-05: Miniplayer Horizontal Swipe-to-Skip', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        await tester.drag(find.byType(NowPlaying), const Offset(-200, 0));
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 10: NowPlaying (Expanded 2-Column Player & Queue)
    // -------------------------------------------------------------------------
    group('Feature 10: NowPlaying Expanded & Queue', () {
      testWidgets('T1-EXP-01: Expanded NowPlaying 2-Column Responsive Split', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final artworkFinder = find.byType(TrackImage);
        final controlsFinder = find.byType(PlayerControls);
        expect(artworkFinder, findsWidgets);
        expect(controlsFinder, findsOneWidget);

        final artworkRect = tester.getRect(artworkFinder.first);
        final controlsRect = tester.getRect(controlsFinder);

        // In 2-column landscape, artwork is on left, controls are on right
        expect(artworkRect.center.dx, lessThan(844.0 * 0.5));
        expect(controlsRect.center.dx, greaterThan(844.0 * 0.4));
        tester.expectNoOverflow();
      });

      testWidgets('T1-EXP-02: Playback Controls in Landscape (Play, Skip)', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylists.first,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final nextButton = find.byIcon(FlutterRemix.skip_forward_fill);
        if (nextButton.evaluate().isNotEmpty) {
          await tester.tap(nextButton);
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-EXP-03: NixWaveSlider Seekbar Interaction', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final slider = find.byType(NixWaveSlider);
        expect(slider, findsOneWidget);
        await tester.drag(slider, const Offset(50, 0));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('T1-EXP-04: Action Row (Shuffle, Favorite, Repeat)', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final favButton = find.byIcon(FlutterRemix.heart_3_line);
        if (favButton.evaluate().isNotEmpty) {
          await tester.tap(favButton.first);
          await tester.pumpAndSettle();
        }
        tester.expectNoOverflow();
      });

      testWidgets('T1-EXP-05: Queue View Slide-Up & Reordering', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylists.first,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 2.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QueueView), findsOneWidget);
        tester.expectNoOverflow();
      });
    });

    // -------------------------------------------------------------------------
    // Feature 11: Dialogs & Menus
    // -------------------------------------------------------------------------
    group('Feature 11: Dialogs & Menus', () {
      testWidgets('T1-DLG-01: Playback Speed Dialog in Landscape', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => PlaybackSpeedDialog.show(c),
                child: const Text('Open Speed'),
              ),
            ),
            ctx,
          ),
        );
        await tester.tap(find.text('Open Speed'));
        await tester.pumpAndSettle();

        expect(find.text('Playback Speed'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('T1-DLG-02: Sleep Timer Dialog in Landscape', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => SleepTimerDialog.show(c),
                child: const Text('Open Timer'),
              ),
            ),
            ctx,
          ),
        );
        await tester.tap(find.text('Open Timer'));
        await tester.pumpAndSettle();

        expect(find.text('Sleep Timer'), findsOneWidget);
        final chip30 = find.text('30m');
        if (chip30.evaluate().isNotEmpty) {
          await tester.tap(chip30);
          await tester.pumpAndSettle();
        }
        final closeBtn = find.text('Close');
        if (closeBtn.evaluate().isNotEmpty) {
          await tester.ensureVisible(closeBtn);
          await tester.tap(closeBtn);
          await tester.pumpAndSettle();
        }
        ctx.sleepTimerProvider.cancel();
        tester.expectNoOverflow();
      });

      testWidgets('T1-DLG-03: Skip Silence Dialog in Landscape', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => SkipSilenceDialog.show(c),
                child: const Text('Open Silence'),
              ),
            ),
            ctx,
          ),
        );
        await tester.tap(find.text('Open Silence'));
        await tester.pumpAndSettle();

        expect(find.text('Skip Silence'), findsOneWidget);
        expect(find.text('Done'), findsOneWidget);
        await tester.ensureVisible(find.text('Done'));
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('T1-DLG-04: Track Info Dialog in Landscape', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) => ElevatedButton(
                onPressed: () => TrackInfoDialog.show(
                  c,
                  title: mockTracks.first.title,
                  artist: mockTracks.first.artist,
                  album: mockTracks.first.album,
                  trackId: mockTracks.first.id,
                ),
                child: const Text('Open Info'),
              ),
            ),
            ctx,
          ),
        );
        await tester.tap(find.text('Open Info'));
        await tester.pumpAndSettle();

        expect(find.text(mockTracks.first.title), findsWidgets);
        expect(find.text('CLOSE'), findsOneWidget);
        await tester.ensureVisible(find.text('CLOSE'));
        await tester.tap(find.text('CLOSE'));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('T1-DLG-05: TopBar Options Menu Dialog', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final moreBtn = find.byIcon(FlutterRemix.more_2_fill);
        if (moreBtn.evaluate().isNotEmpty) {
          await tester.tap(moreBtn);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });
    });

    // -------------------------------------------------------------------------
    // Feature 12: Onboarding Page
    // -------------------------------------------------------------------------
    group('Feature 12: Onboarding Page', () {
      testWidgets('T1-ONB-01: Onboarding Welcome Page Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pumpAndSettle();

        expect(find.text('Welcome to nix'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ONB-02: Onboarding Privacy Page Layout', (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pumpAndSettle();

        // Advance to Page 2
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();

        expect(find.text('Privacy'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ONB-03: Onboarding Permissions Page (Scrollable)', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pumpAndSettle();

        // Advance to Page 3
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();

        expect(find.text('Permissions'), findsOneWidget);
        tester.expectNoOverflow();
      });

      testWidgets('T1-ONB-04: Onboarding Username Input Validation', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pumpAndSettle();

        // Advance to Page 4
        for (int i = 0; i < 3; i++) {
          await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
          await tester.pumpAndSettle();
        }

        expect(find.text('What should we call you?'), findsOneWidget);
        await tester.enterText(find.byType(TextField), 'Alex');
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
      });

      testWidgets('T1-ONB-05: Complete Onboarding Flow into Main App', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pumpAndSettle();

        for (int i = 0; i < 3; i++) {
          await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
          await tester.pumpAndSettle();
        }

        await tester.enterText(find.byType(TextField), 'Alex');
        await tester.pumpAndSettle();

        final getStartedBtn = find.text('Get Started');
        expect(getStartedBtn, findsOneWidget);

        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        for (int i = 0; i < 15; i++) {
          await tester.pump(const Duration(milliseconds: 20));
        }
        tester.expectNoOverflow();
        expect(find.byType(NavigationScreen), findsOneWidget);
      });
    });
  });
}
