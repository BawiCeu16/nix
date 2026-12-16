import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/track_info.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/settings/about_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/stats_page.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart' show NixListItem;

import '../e2e/e2e_test_harness.dart';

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
        expect(
          midInfoRect.center.dy,
          greaterThan(expandedInfoRect.center.dy),
        );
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
        final settingsTileRect = tester.getRect(
          find.byType(NixListItem).last,
        );
        expect(settingsTileRect.left, closeTo(railRect.right + 16.0, 0.5));
        expect(settingsTileRect.right, closeTo(844.0 - 48.0 - 16.0, 0.5));
        tester.expectNoOverflow();
      },
    );
  });
}
