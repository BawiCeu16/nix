import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3e_buttons/m3e_buttons.dart' show M3EToggleButtonGroup;
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/lyrics_section.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/track_info.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/screens/music/tracks_page.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/settings/about_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/stats_page.dart';
import 'package:nix/ui/widgets/common/cd_widget.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart'
    show NixListItem, NixListTransitionStyle, NixListView, NixWaveSlider;

import '../e2e/e2e_test_harness.dart';

class _QueueNavTestCurrentMusicProvider extends TestCurrentMusicProvider {
  @override
  bool get hasNextTrack {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist == null || track == null) return false;
    final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
    return idx != -1 && idx < playlist.tracks.length - 1;
  }

  @override
  bool get hasPreviousTrack {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist == null || track == null) return false;
    final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
    return idx > 0;
  }

  @override
  Track? get nextTrack {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist == null || track == null) return null;
    final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
    if (idx != -1 && idx < playlist.tracks.length - 1) {
      return playlist.tracks[idx + 1];
    }
    return null;
  }

  @override
  Track? get previousTrack {
    final playlist = currentPlaylist;
    final track = currentTrack;
    if (playlist == null || track == null) return null;
    final idx = playlist.tracks.indexWhere((t) => t.id == track.id);
    if (idx > 0) {
      return playlist.tracks[idx - 1];
    }
    return null;
  }
}

void main() {
  late E2ETestContext ctx;

  setUp(() async {
    final tracks = E2EFixtures.createTrackList(12);
    final albums = E2EFixtures.createAlbumList(8);
    final artists = E2EFixtures.createArtistList(10);
    final playlist = E2EFixtures.createPlaylist(tracks: tracks);
    ctx = await setUpE2ETest(
      initialTracks: tracks,
      initialAlbums: albums,
      initialArtists: artists,
      initialPlaylists: [playlist],
    );
    ctx.currentMusicProvider.setTrackForTest(tracks.first, playlist: playlist);
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('Compact Landscape & Scale Safety', () {
    testWidgets(
      'NavigationRail handles 800x300 split-screen at 2.0x text scale without overflow',
      (tester) async {
        tester.setViewport(const Size(800, 300));
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(2.0)),
                child: const NavigationScreen(),
              ),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final railFinder = find.byType(NavigationRail);
        expect(railFinder, findsOneWidget);
        expect(tester.getSize(railFinder).width, greaterThanOrEqualTo(72.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets('HomePage and SearchPage compact gracefully at 800x300', (
      tester,
    ) async {
      for (final page in [const HomePage(), const SearchPage()]) {
        tester.setViewport(const Size(800, 300));
        await tester.pumpWidget(wrapWithE2EProviders(page, ctx));
        await tester.pumpAndSettle();

        final sliverAppBar = tester.widget<SliverAppBar>(
          find.byType(SliverAppBar),
        );
        expect(sliverAppBar.expandedHeight, lessThanOrEqualTo(80.0));
        tester.expectNoOverflow();
      }
    });

    testWidgets('QueueView compacts top padding under ultra-short 800x300', (
      tester,
    ) async {
      tester.setViewport(const Size(800, 300));
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        wrapWithE2EProviders(
          Scaffold(
            body: QueueView(
              queueProgressValue: 1.0,
              maxOffset: 300.0,
              topInset: 0.0,
              controller: scrollController,
            ),
          ),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      final sheetRect = tester.getRect(find.byType(ClipRRect).first);
      expect(sheetRect.top, lessThanOrEqualTo(24.1));
      tester.expectNoOverflow();
    });
  });

  group('Bigger Screens: Tablet, Foldable & Ultrawide', () {
    testWidgets(
      'NowPlaying uses full Nix hero artwork proportions on phone landscape and 1280x800 tablet',
      (tester) async {
        // Phone landscape (844x390): Nix hero artwork fills vertical space cleanly (~362px)
        tester.setViewport(const Size(844, 390));
        final phoneCtrl = AnimationController(vsync: tester, value: 1.0);
        addTearDown(phoneCtrl.dispose);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(
              body: NowPlaying(
                animation: phoneCtrl,
                bottomInset: 0.0,
                navBarHeight: 0.0,
                navRailWidth: 80.0,
              ),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final phoneArtwork = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(phoneArtwork.width, greaterThan(340.0));
        expect(phoneArtwork.width, closeTo(phoneArtwork.height, 0.5));
        tester.expectNoOverflow();

        // Tablet (1280x800): artwork fills left column (~549px)
        tester.setViewport(const Size(1280, 800));
        final tabletCtrl = AnimationController(vsync: tester, value: 1.0);
        addTearDown(tabletCtrl.dispose);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(
              body: NowPlaying(
                animation: tabletCtrl,
                bottomInset: 0.0,
                navBarHeight: 0.0,
                navRailWidth: 80.0,
              ),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final tabletArtwork = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(tabletArtwork.width, greaterThan(500.0));
        expect(tabletArtwork.width, lessThanOrEqualTo(560.1));
        tester.expectNoOverflow();

        // Ultrawide: controls and artwork container stay centered within maxWidth
        tester.setViewport(const Size(2560, 1080));
        final ultraCtrl = AnimationController(vsync: tester, value: 1.0);
        addTearDown(ultraCtrl.dispose);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(
              body: NowPlaying(
                animation: ultraCtrl,
                bottomInset: 0.0,
                navBarHeight: 0.0,
                navRailWidth: 80.0,
              ),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final controlsRect = tester.getRect(find.byType(PlayerControls));
        expect(controlsRect.width, lessThanOrEqualTo(560.1));
        expect(controlsRect.right, lessThan(2560.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'NavigationScreen expands NowPlaying and QueueView over NavigationRail with zero left gap',
      (tester) async {
        tester.setViewport(const Size(844, 390));
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final nowPlayingWidget = tester.widget<NowPlaying>(
          find.byType(NowPlaying),
        );
        final AnimationController anim = nowPlayingWidget.animation;

        // Collapsed (0.0): clears NavigationRail & renders single TrackImage/TrackInfo/PlayerControls
        expect(
          tester.getRect(find.byType(NowPlaying)).left,
          closeTo(tester.getRect(find.byType(NavigationRail)).right, 0.5),
        );
        expect(find.byType(TrackImage), findsOneWidget);
        expect(find.byType(TrackInfo), findsOneWidget);
        expect(find.byType(PlayerControls), findsOneWidget);
        final collapsedArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(collapsedArtRect.width, closeTo(82.0, 0.5));
        final collapsedInfoRect = tester.getRect(find.byType(TrackInfo));
        final collapsedCtrlRect = tester.getRect(find.byType(PlayerControls));
        expect(collapsedCtrlRect.width, closeTo(60.0, 0.5));
        expect(collapsedCtrlRect.height, closeTo(60.0, 0.5));

        // Mid-transition (0.5): sheet, artwork, info, and controls morph continuously (no pop-in)
        anim.value = 0.5;
        await tester.pump();
        expect(find.byType(TrackImage), findsOneWidget);
        expect(find.byType(TrackInfo), findsOneWidget);
        expect(find.byType(PlayerControls), findsOneWidget);
        final midSheetRect = tester.getRect(
          find
              .descendant(
                of: find.byType(NowPlaying),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(midSheetRect.height, greaterThan(150.0));
        expect(midSheetRect.height, lessThan(300.0));
        final midArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(midArtRect.width, greaterThan(150.0));
        expect(midArtRect.width, lessThan(300.0));
        final midInfoRect = tester.getRect(find.byType(TrackInfo));
        final midCtrlRect = tester.getRect(find.byType(PlayerControls));
        expect(midCtrlRect.width, greaterThan(collapsedCtrlRect.width + 40.0));
        tester.expectNoOverflow();

        // Expanded (1.0): covers full 0..844 width above navigation layer
        anim.value = 1.0;
        await tester.pumpAndSettle();
        expect(find.byType(TrackImage), findsOneWidget);
        expect(find.byType(TrackInfo), findsOneWidget);
        expect(find.byType(PlayerControls), findsOneWidget);
        final expandedNpRect = tester.getRect(find.byType(NowPlaying));
        expect(expandedNpRect.left, closeTo(0.0, 0.5));
        expect(expandedNpRect.width, closeTo(844.0, 0.5));

        // Artwork centered in exact left half (x ~ 211), title & controls in right half (x ~ 633)
        final artRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(artRect.center.dx, closeTo(844.0 * 0.25, 2.0));
        final expandedInfoRect = tester.getRect(find.byType(TrackInfo));
        expect(expandedInfoRect.center.dx, closeTo(844.0 * 0.75, 2.0));
        expect(midInfoRect.center.dy, lessThan(collapsedInfoRect.center.dy));
        expect(midInfoRect.center.dy, greaterThan(expandedInfoRect.center.dy));
        final ctrlRect = tester.getRect(find.byType(PlayerControls));
        expect(ctrlRect.center.dx, closeTo(844.0 * 0.75, 2.0));
        expect(midCtrlRect.width, lessThan(ctrlRect.width - 40.0));
        expect(midCtrlRect.center.dy, lessThan(collapsedCtrlRect.center.dy));
        expect(midCtrlRect.center.dy, greaterThan(ctrlRect.center.dy));

        // Queue (2.0): covers full 0..844 width centered above navigation
        anim.value = 2.0;
        await tester.pumpAndSettle();
        final queueSheetRect = tester.getRect(
          find
              .descendant(
                of: find.byType(QueueView),
                matching: find.byType(ClipRRect),
              )
              .first,
        );
        expect(queueSheetRect.center.dx, closeTo(422.0, 1.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets('QueueView centers within 820px on 2560x1080 ultrawide', (
      tester,
    ) async {
      tester.setViewport(const Size(2560, 1080));
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        wrapWithE2EProviders(
          Scaffold(
            body: QueueView(
              queueProgressValue: 1.0,
              maxOffset: 1080.0,
              topInset: 0.0,
              controller: scrollController,
            ),
          ),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      final sheetRect = tester.getRect(find.byType(ClipRRect).first);
      expect(sheetRect.width, lessThanOrEqualTo(820.1));
      expect(sheetRect.center.dx, closeTo(1280.0, 2.0));
      tester.expectNoOverflow();
    });

    testWidgets(
      'Single-column list and settings screens stay centered cleanly on 2560x1080 ultrawide',
      (tester) async {
        final specs = <({Widget page, Finder target, double maxWidth})>[
          (
            page: const HomePage(),
            target: find.byType(M3ETrackTile).first,
            maxWidth: 1120.1,
          ),
          (
            page: const SearchPage(),
            target: find.byType(SearchBar).first,
            maxWidth: 840.1,
          ),
          (
            page: const LibraryPage(),
            target: find.byType(NixListItem).first,
            maxWidth: 840.1,
          ),
          (
            page: const SettingsPage(),
            target: find.byType(NixListItem).first,
            maxWidth: 840.1,
          ),
          (
            page: const AboutPage(),
            target: find.byType(NixListItem).first,
            maxWidth: 840.1,
          ),
          (
            page: const StatsPage(),
            target: find
                .ancestor(
                  of: find.text('Listen Time'),
                  matching: find.byType(Row),
                )
                .first,
            maxWidth: 840.1,
          ),
        ];

        for (final spec in specs) {
          tester.setViewport(const Size(2560, 1080));
          await tester.pumpWidget(wrapWithE2EProviders(spec.page, ctx));
          await tester.pumpAndSettle();

          final rect = tester.getRect(spec.target);
          expect(
            rect.width,
            lessThanOrEqualTo(spec.maxWidth),
            reason:
                '${spec.page.runtimeType} must constrain width on ultrawide',
          );
          expect(rect.center.dx, closeTo(1280.0, 4.0));
          tester.expectNoOverflow();
        }
      },
    );

    testWidgets(
      'ArtistsPage uses adaptive multi-column grid on 768x1024 portrait tablet',
      (tester) async {
        tester.setViewport(const Size(768, 1024));
        await tester.pumpWidget(wrapWithE2EProviders(const ArtistsPage(), ctx));
        await tester.pumpAndSettle();

        final cards = find.byType(Card);
        expect(cards, findsAtLeastNWidgets(4));
        final firstTop = tester.getTopLeft(cards.at(0)).dy;
        final sameRowCount = List.generate(
          tester.widgetList(cards).length,
          (i) => (tester.getTopLeft(cards.at(i)).dy - firstTop).abs() < 2.0,
        ).where((inFirstRow) => inFirstRow).length;

        expect(sameRowCount, greaterThan(2));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'AlbumsPage and AlbumTracksPage handle 1840x1400 foldable and 2560x1080 ultrawide cleanly',
      (tester) async {
        tester.setViewport(const Size(1840, 1400));
        await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        tester.setViewport(const Size(2560, 1080));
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

        final tileRect = tester.getRect(find.byType(M3ETrackTile).first);
        expect(tileRect.width, lessThanOrEqualTo(880.1));
        final headerArtworkRect = tester.getRect(
          find
              .descendant(
                of: find.byType(NixPageHeader),
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(headerArtworkRect.width, greaterThan(240.0));
        tester.expectNoOverflow();

        tester.setViewport(const Size(1280, 800));
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final artistArtworkRect = tester.getRect(
          find
              .descendant(
                of: find.byType(NixPageHeader),
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(artistArtworkRect.width, greaterThan(220.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'NavigationScreen removes duplicate left cutout padding on all 4 home tabs while preserving right cutout',
      (tester) async {
        tester.setLandscape(
          const Size(844, 390),
          InsetProfiles.iPhoneLandscape, // left: 48, right: 48, bottom: 21
        );
        tester.view.padding = InsetProfiles.iPhoneLandscape;
        addTearDown(tester.view.resetPadding);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        final railRect = tester.getRect(find.byType(NavigationRail));
        expect(railRect.left, closeTo(48.0, 0.5));
        expect(railRect.width, greaterThanOrEqualTo(80.0));

        // Tab 0: HomePage starts immediately after NavigationRail (12px minPadding, no double 48px left inset)
        final homeHeaderRect = tester.getRect(
          find.byType(NixSectionHeader).first,
        );
        expect(homeHeaderRect.left, closeTo(railRect.right + 12.0, 0.5));
        expect(homeHeaderRect.right, closeTo(844.0 - 48.0 - 12.0, 0.5));
        await tester.drag(
          find
              .descendant(
                of: find.byType(HomePage),
                matching: find.byType(Scrollable),
              )
              .first,
          const Offset(0, -450),
        );
        await tester.pumpAndSettle();
        final homeTileRect = tester.getRect(find.byType(M3ETrackTile).first);
        expect(homeTileRect.left, closeTo(railRect.right + 12.0, 0.5));
        expect(homeTileRect.right, closeTo(844.0 - 48.0 - 12.0, 0.5));
        tester.expectNoOverflow();

        // Tab 1: SearchPage starts immediately after NavigationRail (16px bar minPadding)
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(FlutterRemix.search_line),
          ),
        );
        await tester.pumpAndSettle();
        final searchBarRect = tester.getRect(find.byType(SearchBar).first);
        expect(searchBarRect.left, closeTo(railRect.right + 16.0, 0.5));
        expect(searchBarRect.right, closeTo(844.0 - 48.0 - 16.0, 0.5));
        tester.expectNoOverflow();

        // Tab 2: LibraryPage starts immediately after NavigationRail (16px minPadding)
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(FlutterRemix.music_2_line),
          ),
        );
        await tester.pumpAndSettle();
        final libraryTileRect = tester.getRect(find.byType(NixListItem).first);
        expect(libraryTileRect.left, closeTo(railRect.right + 16.0, 0.5));
        expect(libraryTileRect.right, closeTo(844.0 - 48.0 - 16.0, 0.5));
        tester.expectNoOverflow();

        // Tab 3: SettingsPage starts immediately after NavigationRail (16px minPadding)
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.byIcon(FlutterRemix.settings_3_line),
          ),
        );
        await tester.pumpAndSettle();
        final settingsTileRect = tester.getRect(find.byType(NixListItem).last);
        expect(settingsTileRect.left, closeTo(railRect.right + 16.0, 0.5));
        expect(settingsTileRect.right, closeTo(844.0 - 48.0 - 16.0, 0.5));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'Expanded NowPlaying toggles LyricsSection in Portrait and Landscape without overflow',
      (tester) async {
        final swipeMusic = _QueueNavTestCurrentMusicProvider()
          ..updateSettings(ctx.settingsProvider);
        swipeMusic.setTrackForTest(
          ctx.musicProvider.tracks[1],
          playlist: ctx.musicProvider.playlists.first,
          playing: true,
        );
        final swipeLyrics = LyricsProvider()
          ..update(ctx.settingsProvider, swipeMusic);
        final swipeCtx = E2ETestContext(
          tempDir: ctx.tempDir,
          settingsProvider: ctx.settingsProvider,
          currentMusicProvider: swipeMusic,
          musicProvider: ctx.musicProvider,
          userProvider: ctx.userProvider,
          sleepTimerProvider: ctx.sleepTimerProvider,
          artworkProvider: ctx.artworkProvider,
          lyricsProvider: swipeLyrics,
          willPopProvider: ctx.willPopProvider,
        );

        final anim = AnimationController(
          vsync: const TestVSync(),
          value: 1.0,
          lowerBound: 0.0,
          upperBound: 2.0,
        );
        addTearDown(anim.dispose);

        // Portrait
        tester.setPortrait(const Size(390, 844));
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0)),
            swipeCtx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.notes_outlined), findsOneWidget);
        expect(find.text('Find Manually'), findsNothing);
        final prevBefore = tester.getRect(
          find.byIcon(FlutterRemix.skip_back_fill),
        );
        final nextBefore = tester.getRect(
          find.byIcon(FlutterRemix.skip_forward_fill),
        );

        await tester.tap(find.byIcon(Icons.notes_outlined));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.notes_rounded), findsOneWidget);
        expect(find.byType(LyricsSection), findsOneWidget);
        expect(find.text('Find Manually'), findsOneWidget);

        // Portrait lyrics toggle nudges Skip buttons slightly (~4px) closer to Play/Pause while centered
        final prevAfter = tester.getRect(
          find.byIcon(FlutterRemix.skip_back_fill),
        );
        final nextAfter = tester.getRect(
          find.byIcon(FlutterRemix.skip_forward_fill),
        );
        final fabPortraitAfter = tester.getRect(
          find.byType(FloatingActionButton),
        );
        expect(prevAfter.center.dx, closeTo(prevBefore.center.dx + 4.0, 0.5));
        expect(nextAfter.center.dx, closeTo(nextBefore.center.dx - 4.0, 0.5));
        expect(fabPortraitAfter.center.dx, closeTo(195.0, 1.0));
        expect(prevAfter.right, lessThan(fabPortraitAfter.left));
        expect(nextAfter.left, greaterThan(fabPortraitAfter.right));

        // Portrait lyrics bottom rows stay aligned with balanced compact spacing prioritizing lyrics
        final portraitArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage),
                matching: find.byType(SizedBox),
              )
              .first,
        );
        final portraitLyricsBtnRect = tester.getRect(
          find.byIcon(Icons.notes_rounded),
        );
        final portraitSliderRect = tester.getRect(find.byType(NixWaveSlider));
        expect(
          (portraitArtRect.center.dy - portraitLyricsBtnRect.center.dy).abs(),
          lessThan(4.0),
        );
        final artToSliderGap = portraitSliderRect.top - portraitArtRect.bottom;
        final sliderToControlsGap =
            fabPortraitAfter.top - portraitSliderRect.bottom;
        expect(artToSliderGap, inInclusiveRange(6.0, 12.0));
        expect(sliderToControlsGap, inInclusiveRange(7.0, 14.0));
        expect(
          tester.getRect(find.byType(LyricsSection)).bottom,
          lessThanOrEqualTo(portraitArtRect.top),
        );
        tester.expectNoOverflow();

        await tester.tap(find.byIcon(Icons.notes_rounded));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.notes_outlined), findsOneWidget);
        expect(find.text('Find Manually'), findsNothing);
        expect(
          tester.getRect(find.byIcon(FlutterRemix.skip_back_fill)).center.dx,
          closeTo(prevBefore.center.dx, 0.5),
        );
        expect(
          tester.getRect(find.byIcon(FlutterRemix.skip_forward_fill)).center.dx,
          closeTo(nextBefore.center.dx, 0.5),
        );

        // Landscape (Lyrics renders on left half column, controls stay fixed, synced lyric centered)
        tester.setLandscape(const Size(844, 390));
        final track = swipeMusic.currentTrack!;
        final syncedLrc = List.generate(
          20,
          (i) => '[00:${(i * 5).toString().padLeft(2, '0')}.00] Lyric Line $i',
        ).join('\n');
        await tester.runAsync(() async {
          swipeLyrics.selectManualLyrics({
            'syncedLyrics': syncedLrc,
          }, swipeLyrics.getCacheKey(track.title, track.artist));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0)),
            swipeCtx,
          ),
        );
        await tester.pumpAndSettle();

        final controlsBefore = tester.getRect(find.byType(PlayerControls));
        final fabBefore = tester.getRect(find.byType(FloatingActionButton));

        // Landscape title size is reduced (<= 20.5), toggle group is centered, queue button is bottom right, and pause keeps artwork full scale
        final landscapeTitleWidget = tester.widget<Text>(
          find.text(track.title).first,
        );
        expect(landscapeTitleWidget.style?.fontSize, lessThanOrEqualTo(20.5));
        final toggleGroupRect = tester.getRect(
          find.byType(M3EToggleButtonGroup),
        );
        final queueBtnRect = tester.getRect(
          find.byIcon(FlutterRemix.play_list_line),
        );
        expect(toggleGroupRect.center.dx, closeTo(fabBefore.center.dx, 2.0));
        expect(queueBtnRect.right, greaterThan(805.0));
        expect(queueBtnRect.top, greaterThan(330.0));
        expect(queueBtnRect.left, greaterThan(toggleGroupRect.right + 16.0));

        final artBeforePause = tester.getRect(find.byType(NixArtwork).first);
        swipeMusic.setTrackForTest(
          track,
          playlist: ctx.musicProvider.playlists.first,
          playing: false,
        );
        await tester.pumpAndSettle();
        final artWhilePaused = tester.getRect(find.byType(NixArtwork).first);
        expect(artWhilePaused.width, closeTo(artBeforePause.width, 0.5));
        swipeMusic.setTrackForTest(
          track,
          playlist: ctx.musicProvider.playlists.first,
          playing: true,
        );
        await tester.pumpAndSettle();

        // Landscape Lyrics OFF: swiping horizontally cross-fades artwork in place without horizontal translation
        final lyricsOffInfoRect = tester.getRect(find.byType(TrackInfo));
        final offSwipeGesture = await tester.startGesture(
          lyricsOffInfoRect.center,
        );
        await offSwipeGesture.moveBy(const Offset(-25.0, 0.0));
        await tester.pump();
        await offSwipeGesture.moveBy(const Offset(-140.0, 0.0));
        await tester.pump(const Duration(milliseconds: 200));

        final offSwipeArtWidgets = tester
            .widgetList<NixArtwork>(
              find.descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(NixArtwork),
              ),
            )
            .toList();
        expect(offSwipeArtWidgets.length, 2);
        final offSwipeArtRect0 = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(NixArtwork),
              )
              .at(0),
        );
        final offSwipeArtRect1 = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(NixArtwork),
              )
              .at(1),
        );
        expect(offSwipeArtRect0.left, closeTo(artBeforePause.left, 0.5));
        expect(offSwipeArtRect1.left, closeTo(artBeforePause.left, 0.5));
        final artOpacities = tester
            .widgetList<Opacity>(
              find.descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(Opacity),
              ),
            )
            .map((w) => w.opacity)
            .where((op) => op > 0.01 && op < 0.99)
            .toList();
        expect(artOpacities.length, greaterThanOrEqualTo(2));

        await offSwipeGesture.cancel();
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.notes_outlined));
        await tester.pumpAndSettle();

        expect(find.byIcon(Icons.notes_rounded), findsOneWidget);
        final controlsDuring = tester.getRect(find.byType(PlayerControls));
        final fabDuring = tester.getRect(find.byType(FloatingActionButton));
        expect(controlsDuring, equals(controlsBefore));
        expect(fabDuring, equals(fabBefore));

        final lyricsRect = tester.getRect(find.byType(LyricsSection));
        expect(lyricsRect.right, lessThanOrEqualTo(422.5));
        final activeLineFinder = find.text('Lyric Line 0');
        expect(activeLineFinder, findsOneWidget);
        final activeLineRect = tester.getRect(activeLineFinder);
        expect(activeLineRect.center.dx, closeTo(lyricsRect.center.dx, 1.5));
        expect(activeLineRect.center.dy, closeTo(lyricsRect.center.dy, 12.0));

        final lyricsArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        final lyricsInfoRect = tester.getRect(find.byType(TrackInfo));
        expect(lyricsArtRect.left, greaterThanOrEqualTo(422.0));
        expect(lyricsArtRect.width, lessThan(80.0));
        expect(
          lyricsArtRect.right,
          lessThanOrEqualTo(lyricsInfoRect.left + 12.0),
        );
        expect(lyricsArtRect.center.dy, closeTo(lyricsInfoRect.center.dy, 2.0));
        tester.expectNoOverflow();

        // Grouped swipe in Landscape Lyrics ON: artwork + title move together with dual fade; Lyrics IconButton stays stationary outside mask
        final lyricsIconFinder = find.byIcon(Icons.notes_rounded);
        final lyricsIconBefore = tester.getRect(lyricsIconFinder);
        final restingLyricsMask = tester.widget<SwipeFadeMask>(
          find.descendant(
            of: find.byType(NowPlaying),
            matching: find.byType(SwipeFadeMask),
          ),
        );
        expect(restingLyricsMask.enabled, isFalse);

        // Swipe left (next track)
        final nextGesture = await tester.startGesture(lyricsInfoRect.center);
        await nextGesture.moveBy(const Offset(-25.0, 0.0));
        await tester.pump();
        await nextGesture.moveBy(const Offset(-60.0, 0.0));
        await tester.pump(const Duration(milliseconds: 200));

        final activeLyricsMask = tester.widget<SwipeFadeMask>(
          find.descendant(
            of: find.byType(NowPlaying),
            matching: find.byType(SwipeFadeMask),
          ),
        );
        expect(activeLyricsMask.enabled, isTrue);
        expect(activeLyricsMask.fadeProgress, greaterThan(0.0));
        expect(activeLyricsMask.leftFadeWidth, isNotNull);
        expect(activeLyricsMask.rightFadeWidth, isNotNull);
        expect(activeLyricsMask.leftFadeWidth!, greaterThanOrEqualTo(14.0));
        expect(activeLyricsMask.rightFadeWidth!, greaterThanOrEqualTo(14.0));

        final maskRect = tester.getRect(
          find.descendant(
            of: find.byType(NowPlaying),
            matching: find.byType(SwipeFadeMask),
          ),
        );
        expect(maskRect.right, lessThanOrEqualTo(lyricsIconBefore.left + 0.5));

        final swipingArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        final swipingInfoRect = tester.getRect(find.byType(TrackInfo));
        final artDeltaX = swipingArtRect.left - lyricsArtRect.left;
        final infoDeltaX = swipingInfoRect.left - lyricsInfoRect.left;
        expect(artDeltaX, lessThan(-10.0));
        expect(infoDeltaX, closeTo(artDeltaX, 1.0));
        expect(tester.getRect(lyricsIconFinder), equals(lyricsIconBefore));
        expect(
          find.descendant(
            of: find.byType(SwipeFadeMask),
            matching: find.text(ctx.musicProvider.tracks[2].title),
          ),
          findsOneWidget,
        );

        await nextGesture.cancel();
        await tester.pumpAndSettle();

        // Swipe right (previous track)
        final prevGesture = await tester.startGesture(lyricsInfoRect.center);
        await prevGesture.moveBy(const Offset(25.0, 0.0));
        await tester.pump();
        await prevGesture.moveBy(const Offset(60.0, 0.0));
        await tester.pump(const Duration(milliseconds: 200));

        final prevSwipingArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        final prevSwipingInfoRect = tester.getRect(find.byType(TrackInfo));
        final prevArtDeltaX = prevSwipingArtRect.left - lyricsArtRect.left;
        final prevInfoDeltaX = prevSwipingInfoRect.left - lyricsInfoRect.left;
        expect(prevArtDeltaX, greaterThan(10.0));
        expect(prevInfoDeltaX, closeTo(prevArtDeltaX, 1.0));
        expect(tester.getRect(lyricsIconFinder), equals(lyricsIconBefore));
        expect(
          find.descendant(
            of: find.byType(SwipeFadeMask),
            matching: find.text(ctx.musicProvider.tracks[0].title),
          ),
          findsOneWidget,
        );

        await prevGesture.cancel();
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<SwipeFadeMask>(
                find.descendant(
                  of: find.byType(NowPlaying),
                  matching: find.byType(SwipeFadeMask),
                ),
              )
              .enabled,
          isFalse,
        );

        await tester.tap(lyricsIconFinder);
        await tester.pumpAndSettle();
        final restoredArtRect = tester.getRect(
          find
              .descendant(
                of: find.byType(TrackImage).first,
                matching: find.byType(SizedBox),
              )
              .first,
        );
        expect(restoredArtRect.center.dx, closeTo(844.0 * 0.25, 2.0));
        expect(find.byType(LyricsSection), findsOneWidget);
        expect(find.text('Lyric Line 0'), findsNothing);
        expect(
          tester.getRect(find.byType(PlayerControls)),
          equals(controlsBefore),
        );
        expect(
          tester.getRect(find.byType(FloatingActionButton)),
          equals(fabBefore),
        );
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'AlbumTracksPage and ArtistTracksPage apply top/side SafeArea and keep landscape CD compact',
      (tester) async {
        const safePadding = FakeViewPadding(top: 28, right: 48, bottom: 24);
        tester.setViewport(
          E2EResolutions.phoneLandscapeLarge,
          padding: safePadding,
        );
        tester.view.padding = safePadding;
        addTearDown(tester.view.resetPadding);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(SliverAppBar), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);

        final albumTitleRect = tester.getRect(
          find.descendant(
            of: find.byType(SliverAppBar),
            matching: find.text('Album 1'),
          ),
        );
        expect(albumTitleRect.top, greaterThanOrEqualTo(28.0));

        final cdWidget = tester.widget<NixCustomizableCDWidget>(
          find.byType(NixCustomizableCDWidget),
        );
        expect(cdWidget.size, lessThanOrEqualTo(148.0));

        final albumTrackListRect = tester.getRect(find.byType(CustomScrollView));
        expect(albumTrackListRect.left, greaterThanOrEqualTo(0.0));
        expect(albumTrackListRect.right, lessThanOrEqualTo(915.0 - 48.0));
        tester.expectNoOverflow();

        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(SliverAppBar), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);

        final artistTrackListRect = tester.getRect(
          find.byType(CustomScrollView),
        );
        expect(artistTrackListRect.right, lessThanOrEqualTo(915.0 - 48.0));
        tester.expectNoOverflow();

        // Empty system playlist has AppBar + SafeArea
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Top Played',
              playlistId: 'top_played',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AppBar), findsOneWidget);
        expect(find.byType(SafeArea), findsWidgets);
        tester.expectNoOverflow();

        // Populated playlist uses unified NestedScrollView + SafeArea without split divider
        final firstPlaylist = ctx.musicProvider.playlists.first;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            PlaylistViewPage(
              playlistName: firstPlaylist.name,
              playlistId: firstPlaylist.id,
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);
        expect(
          find.descendant(
            of: find.byType(NestedScrollView),
            matching: find.byType(SafeArea),
          ),
          findsWidgets,
        );
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'Static lists disable appear animations while dynamic music lists keep animations enabled',
      (tester) async {
        tester.setViewport(E2EResolutions.phoneLandscapeStandard);

        // Static SettingsPage -> zero list appear animation (transitionStyle.none)
        await tester.pumpWidget(
          wrapWithE2EProviders(const SettingsPage(), ctx),
        );
        await tester.pumpAndSettle();
        final settingsLists = tester
            .widgetList<NixListView>(find.byType(NixListView))
            .toList();
        expect(settingsLists, isNotEmpty);
        for (final list in settingsLists) {
          expect(list.enableAppearAnimation, isFalse);
          expect(list.enableItemTransitions, isFalse);
          expect(list.transitionStyle, NixListTransitionStyle.none);
        }

        // Static LibraryPage menu -> zero list appear animation
        await tester.pumpWidget(
          wrapWithE2EProviders(const LibraryPage(), ctx),
        );
        await tester.pumpAndSettle();
        for (final list in tester.widgetList<NixListView>(
          find.byType(NixListView),
        )) {
          expect(list.enableAppearAnimation, isFalse);
          expect(list.enableItemTransitions, isFalse);
          expect(list.transitionStyle, NixListTransitionStyle.none);
        }

        // Dynamic TracksPage -> animations stay enabled
        await tester.pumpWidget(
          wrapWithE2EProviders(
            TracksPage(
              title: 'All Songs',
              tracksSource: () => ctx.musicProvider.tracks,
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        final dynamicTrackList = tester.widget<NixListView>(
          find.byType(NixListView),
        );
        expect(dynamicTrackList.enableAppearAnimation, isTrue);
        expect(dynamicTrackList.enableItemTransitions, isTrue);
        expect(dynamicTrackList.transitionStyle, NixListTransitionStyle.nix);
      },
    );

    testWidgets(
      'Landscape NixBottomSpacer and calculateHeight clear bottom safe area with and without MiniPlayer',
      (tester) async {
        const bottomSafe = FakeViewPadding(bottom: 24);
        tester.setViewport(
          E2EResolutions.phoneLandscapeStandard,
          padding: bottomSafe,
        );
        tester.view.padding = bottomSafe;
        addTearDown(tester.view.resetPadding);
        ctx.currentMusicProvider.setTrackForTest(null);
        late BuildContext capturedContext;

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(
              body: Builder(
                builder: (context) {
                  capturedContext = context;
                  return const CustomScrollView(
                    slivers: [NixBottomSpacer.sliver()],
                  );
                },
              ),
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final spacerFinder = find.descendant(
          of: find.byType(NixBottomSpacer),
          matching: find.byType(SizedBox),
        );
        expect(tester.getSize(spacerFinder).height, closeTo(40.0, 0.1));
        expect(
          NixBottomSpacer.calculateHeight(capturedContext),
          closeTo(40.0, 0.1),
        );

        ctx.currentMusicProvider.setTrackForTest(ctx.musicProvider.tracks.first);
        await tester.pumpAndSettle();

        expect(tester.getSize(spacerFinder).height, closeTo(134.0, 0.1));
        expect(
          NixBottomSpacer.calculateHeight(capturedContext),
          closeTo(134.0, 0.1),
        );
      },
    );
  });
}
