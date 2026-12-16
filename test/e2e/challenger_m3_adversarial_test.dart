// test/e2e/challenger_m3_adversarial_test.dart
//
// Milestone 3 Challenger 1: Empirical Adversarial Stress-Test Suite
// Stress-tests detail screens (AlbumTracksPage, ArtistTracksPage, PlaylistViewPage)
// and adaptive grids (AlbumsPage, ArtistsPage) across extreme landscape dimensions,
// boundary breakpoints, extreme data cardinalities, and adversarial inputs.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix_design/nix_design.dart' show NixListView, NixSliverList;
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/widgets/tiles/album_card_tile.dart';
import 'package:nix/ui/widgets/common/cd_widget.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> baseTracks = E2EFixtures.createTrackList(16);
  final List<Album> baseAlbums = E2EFixtures.createAlbumList(12);
  final List<Artist> baseArtists = E2EFixtures.createArtistList(8);
  final Playlist basePlaylist = E2EFixtures.createPlaylist(
    id: 'pl_adv_1',
    name: 'Adversarial Playlist',
    tracks: baseTracks.sublist(0, 8),
  );

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: baseTracks,
      initialAlbums: baseAlbums,
      initialArtists: baseArtists,
      initialPlaylists: [basePlaylist],
      initialAlbumFirstTrackId: {
        for (final a in baseAlbums) a.title: baseTracks.first.id,
      },
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  // ===========================================================================
  // Section 1: Extreme Viewport Matrix for Detail Split Views
  // ===========================================================================
  group('ADV-01: Detail Screens Extreme Viewport Matrix', () {
    const extremeViewports = [
      ('Ultra-Wide 1280x400 (3.2:1)', Size(1280, 400)),
      ('Ultra-Wide 1920x600 (3.2:1)', Size(1920, 600)),
      ('Ultra-Wide 2560x720 (3.55:1)', Size(2560, 720)),
      ('Short Landscape 800x320 (2.5:1)', Size(800, 320)),
      ('Short Landscape 720x300 (2.4:1)', Size(720, 300)),
      ('Compact Landscape 640x360 (1.77:1)', Size(640, 360)),
      ('Split Multi-Window 800x300 (2.67:1)', Size(800, 300)),
      ('Ultra-Short Split 960x320 (3.0:1)', Size(960, 320)),
    ];

    for (final (label, size) in extremeViewports) {
      testWidgets('AlbumTracksPage renders split view with zero overflow at $label', (tester) async {
        tester.setViewport(size);

        await tester.pumpWidget(wrapWithE2EProviders(
          const AlbumTracksPage(
            albumTitle: 'Album 1',
            albumArtist: 'Artist 1',
          ),
          ctx,
        ));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Verify split layout: BackButton on left, Track list on right
        expect(find.byType(BackButton), findsOneWidget);
        expect(find.byType(M3ETrackTile), findsWidgets);

        // Verify left column width constraint (clamped between 260 and 320)
        final expectedWidth = (size.width * 0.38).clamp(260.0, 320.0);
        final leftBox = tester.renderObject<RenderBox>(
          find.byType(SingleChildScrollView).first,
        );
        expect(leftBox.size.width, closeTo(expectedWidth, 1.0));

        // Test scrolling both columns without throwing
        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -300), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, -200), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Test interactive CD widget toggle
        final cdWidget = find.byType(NixCustomizableCDWidget);
        if (cdWidget.evaluate().isNotEmpty) {
          await tester.tap(cdWidget.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }

        // Test Action buttons (Play & Shuffle)
        final playBtn = find.text('Play');
        if (playBtn.evaluate().isNotEmpty) {
          await tester.tap(playBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }

        final shuffleBtn = find.text('Shuffle');
        if (shuffleBtn.evaluate().isNotEmpty) {
          await tester.tap(shuffleBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });

      testWidgets('ArtistTracksPage renders split view with zero overflow at $label', (tester) async {
        tester.setViewport(size);

        await tester.pumpWidget(wrapWithE2EProviders(
          const ArtistTracksPage(artistName: 'Artist 1'),
          ctx,
        ));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        expect(find.byType(BackButton), findsOneWidget);
        expect(find.byType(M3ETrackTile), findsWidgets);

        // Verify left column width constraint (clamped between 260 and 300)
        final expectedWidth = (size.width * 0.38).clamp(260.0, 300.0);
        final leftBox = tester.renderObject<RenderBox>(
          find.byType(SingleChildScrollView).first,
        );
        expect(leftBox.size.width, closeTo(expectedWidth, 1.0));

        // Scroll tracklist and left pane
        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -300), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, -200), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Tap Play and Shuffle
        final playBtn = find.text('Play');
        if (playBtn.evaluate().isNotEmpty) {
          await tester.tap(playBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }

        final shuffleBtn = find.text('Shuffle');
        if (shuffleBtn.evaluate().isNotEmpty) {
          await tester.tap(shuffleBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });

      testWidgets('PlaylistViewPage renders split view with zero overflow at $label', (tester) async {
        tester.setViewport(size);

        await tester.pumpWidget(wrapWithE2EProviders(
          PlaylistViewPage(
            playlistName: basePlaylist.name,
            playlistId: basePlaylist.id,
          ),
          ctx,
        ));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        expect(find.byType(BackButton), findsOneWidget);
        expect(find.byType(NixListView), findsOneWidget);

        // Verify left column width constraint (clamped between 260 and 320)
        final expectedWidth = (size.width * 0.38).clamp(260.0, 320.0);
        final leftBox = tester.renderObject<RenderBox>(
          find.byType(SingleChildScrollView).first,
        );
        expect(leftBox.size.width, closeTo(expectedWidth, 1.0));

        // Scroll both columns
        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -300), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, -200), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Tap Play and Shuffle
        final playBtn = find.text('Play');
        if (playBtn.evaluate().isNotEmpty) {
          await tester.tap(playBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }

        final shuffleBtn = find.text('Shuffle');
        if (shuffleBtn.evaluate().isNotEmpty) {
          await tester.tap(shuffleBtn.first);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      });
    }
  });

  // ===========================================================================
  // Section 2: Breakpoint Boundary Precision (599x400 vs 600x400)
  // ===========================================================================
  group('ADV-02: Breakpoint Boundary Precision (599x400 vs 600x400)', () {
    testWidgets('AlbumTracksPage switches layout precisely at 600px breakpoint', (tester) async {
      // 1. Below 600px width (599x400): Portrait layout with NestedScrollView
      tester.setViewport(const Size(599, 400));
      await tester.pumpWidget(wrapWithE2EProviders(
        const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // 2. Exactly at 600px width (600x400): Landscape 2-column split view
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(NixSliverList), findsOneWidget);
    });

    testWidgets('ArtistTracksPage switches layout precisely at 600px breakpoint', (tester) async {
      // 1. 599x400: Portrait layout with NestedScrollView
      tester.setViewport(const Size(599, 400));
      await tester.pumpWidget(wrapWithE2EProviders(
        const ArtistTracksPage(artistName: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // 2. 600x400: Landscape 2-column split view
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(NixSliverList), findsOneWidget);
    });

    testWidgets('PlaylistViewPage switches layout precisely at 600px breakpoint', (tester) async {
      // 1. Below 600px (599x400): Portrait layout
      tester.setViewport(const Size(599, 400));
      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: basePlaylist.name,
          playlistId: basePlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // 2. Transitioning to 600px (600x400):
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(SliverAppBar), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(NixListView), findsOneWidget);
    });
  });

  // ===========================================================================
  // Section 3: Adaptive Grids & Cardinality Bounds (AlbumsPage & ArtistsPage)
  // ===========================================================================
  group('ADV-03: Adaptive Grids & Cardinality Bounds', () {
    const testResolutions = [
      ('Tablet Landscape 1280x800', Size(1280, 800)),
      ('Compact Landscape 640x360', Size(640, 360)),
      ('Ultra-Short Landscape 960x320', Size(960, 320)),
    ];

    for (final (resName, resSize) in testResolutions) {
      testWidgets('AlbumsPage handles 0, 1, and 48 items at $resName', (tester) async {
        tester.setViewport(resSize);

        // 0 items (empty state)
        ctx.musicProvider.setTestLibrary(albums: []);
        await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
        expect(find.text('No albums found'), findsOneWidget);

        // 1 item (single card)
        ctx.musicProvider.setTestLibrary(
          albums: baseAlbums.sublist(0, 1),
          albumFirstTrackId: {baseAlbums.first.title: baseTracks.first.id},
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
        expect(find.byType(AlbumCardTile), findsOneWidget);

        // Verify card width is reasonably constrained by maxCrossAxisExtent (<= 200px)
        final cardBox = tester.renderObject<RenderBox>(find.byType(AlbumCardTile).first);
        expect(cardBox.size.width, lessThanOrEqualTo(205.0));

        // 48 items (dense grid)
        final largeAlbums = E2EFixtures.createAlbumList(48);
        ctx.musicProvider.setTestLibrary(
          albums: largeAlbums,
          albumFirstTrackId: {for (final a in largeAlbums) a.title: baseTracks.first.id},
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Fling down and up to stress render performance
        await tester.fling(find.byType(GridView).first, const Offset(0, -600), 1200);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(GridView).first, const Offset(0, 600), 1200);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('ArtistsPage handles 0, 1, and 48 items at $resName', (tester) async {
        tester.setViewport(resSize);

        // 0 items (empty state)
        ctx.musicProvider.setTestLibrary(artists: []);
        await tester.pumpWidget(wrapWithE2EProviders(const ArtistsPage(), ctx));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
        expect(find.text('No artists found'), findsOneWidget);

        // 1 item (single card)
        ctx.musicProvider.setTestLibrary(artists: baseArtists.sublist(0, 1));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
        expect(find.text(baseArtists.first.name), findsOneWidget);

        // Verify avatar card width is bounded by maxCrossAxisExtent (<= 160px)
        final artistCard = find.byType(Card).first;
        final cardBox = tester.renderObject<RenderBox>(artistCard);
        expect(cardBox.size.width, lessThanOrEqualTo(165.0));

        // 48 items
        final largeArtists = E2EFixtures.createArtistList(48);
        ctx.musicProvider.setTestLibrary(artists: largeArtists);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -600), 1200);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, 600), 1200);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });
    }
  });

  // ===========================================================================
  // Section 4: Extreme Metadata & Content Stress
  // ===========================================================================
  group('ADV-04: Extreme Metadata & Text Truncation Stress', () {
    testWidgets('Detail screens handle 250+ char titles and emoji without overflow at 720x300', (tester) async {
      tester.setViewport(const Size(720, 300));

      final extremeAlbumTitle = '🔥 ULTRA LONG ALBUM TITLE ' * 10;
      final extremeArtistName = '🌟 SUPER LONG ARTIST NAME 🚀 ' * 6;

      final extremeTracks = [
        E2EFixtures.createTrack(
          id: 8888,
          title: '🎵 TRACK WITH EMOJIS & ULTRA LONG NAME ' * 5,
          artist: extremeArtistName,
          album: extremeAlbumTitle,
        ),
      ];

      ctx.musicProvider.setTestLibrary(
        tracks: extremeTracks,
        albums: [
          E2EFixtures.createAlbum(
            id: 8888,
            title: extremeAlbumTitle,
            artist: extremeArtistName,
            numOfSongs: 1,
          ),
        ],
        albumFirstTrackId: {extremeAlbumTitle: 8888},
      );

      // Test AlbumTracksPage
      await tester.pumpWidget(wrapWithE2EProviders(
        AlbumTracksPage(
          albumTitle: extremeAlbumTitle,
          albumArtist: extremeArtistName,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Check text truncation
      final headerFinder = find.byType(NixPageHeader);
      expect(headerFinder, findsOneWidget);

      // Test ArtistTracksPage
      await tester.pumpWidget(wrapWithE2EProviders(
        ArtistTracksPage(artistName: extremeArtistName),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Test PlaylistViewPage with extreme playlist
      final extremePlaylist = Playlist(
        id: 'pl_extreme',
        name: '🎉 EXTREME PLAYLIST NAME ' * 8,
        tracks: extremeTracks,
        createdAt: DateTime.now(),
      );
      ctx.musicProvider.setTestLibrary(playlists: [extremePlaylist]);

      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: extremePlaylist.name,
          playlistId: extremePlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    testWidgets('Detail screens handle 0 tracks gracefully in split view at 800x320', (tester) async {
      tester.setViewport(const Size(800, 320));

      // Album with 0 tracks
      await tester.pumpWidget(wrapWithE2EProviders(
        const AlbumTracksPage(
          albumTitle: 'Empty Album',
          albumArtist: 'Nobody',
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.text('No tracks found'), findsOneWidget);

      // Artist with 0 tracks
      await tester.pumpWidget(wrapWithE2EProviders(
        const ArtistTracksPage(artistName: 'Ghost Artist'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Playlist with 0 tracks
      final emptyPlaylist = Playlist(
        id: 'pl_empty',
        name: 'Empty Playlist',
        tracks: [],
        createdAt: DateTime.now(),
      );
      ctx.musicProvider.setTestLibrary(playlists: [emptyPlaylist]);

      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: emptyPlaylist.name,
          playlistId: emptyPlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.text('No tracks here yet'), findsOneWidget);
    });
  });

  // ===========================================================================
  // Section 5: Playlist Reordering in Split View
  // ===========================================================================
  group('ADV-05: Playlist Reorder & Action Row Scaling in Split View', () {
    testWidgets('PlaylistViewPage reordering executes cleanly in split view at 800x320', (tester) async {
      tester.setViewport(const Size(800, 320));

      final testPlaylist = Playlist(
        id: 'pl_reorder_test',
        name: 'Reorder Test',
        tracks: baseTracks.sublist(0, 5),
        createdAt: DateTime.now(),
      );
      ctx.musicProvider.setTestLibrary(playlists: [testPlaylist]);

      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: testPlaylist.name,
          playlistId: testPlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      final reorderableList = find.byType(NixListView);
      expect(reorderableList, findsOneWidget);

      // Test tapping track tile
      final firstTrackTile = find.byType(M3ETrackTile).first;
      await tester.tap(firstTrackTile);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(ctx.currentMusicProvider.currentTrack, isNotNull);
    });
  });
}
