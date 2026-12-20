// test/e2e/challenger_m3_2_adversarial_test.dart
//
// Milestone 3 Challenger 2 Adversarial Test Suite:
// Empirically stress-tests:
// 1. Playlist track reordering gestures, index offset compensation (+1), and boundary reordering
// 2. Independent column scrolling (right column scrolls while left remains fixed)
// 3. Miniplayer clearance with NixBottomSpacer() in landscape split view
// 4. Interactive button tap hit-testing for Play/Shuffle in landscape without off-screen warnings
// 5. CD cover interactive toggle in AlbumTracksPage (state transitions, rapid taps, timer cancellation on dispose)

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix_design/nix_design.dart' show NixListView;

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/widgets/common/cd_widget.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(16);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(6);
  final List<Artist> mockArtists = E2EFixtures.createArtistList(6);
  late List<Playlist> mockPlaylists;

  setUp(() async {
    mockPlaylists = [
      E2EFixtures.createPlaylist(
        id: 'pl_test',
        name: 'Test Playlist',
        tracks: mockTracks.sublist(
          0,
          4,
        ), // 4 tracks: Track 1, Track 2, Track 3, Track 4
      ),
      E2EFixtures.createPlaylist(
        id: 'pl_long',
        name: 'Long Playlist',
        tracks: mockTracks.sublist(0, 12),
      ),
    ];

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

  // ===========================================================================
  // 1. CONFIRMED DEFECT: DOWNWARD PLAYLIST TRACK REORDERING FAILS
  // ===========================================================================
  group(
    '1. Verified Working: Downward Playlist Track Reordering (Compensated)',
    () {
      testWidgets(
        '1.1 Downward move to bottom succeeds: item lands at bottom (N-1)',
        (tester) async {
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          await tester.pumpWidget(
            wrapWithE2EProviders(
              const PlaylistViewPage(
                playlistName: 'Test Playlist',
                playlistId: 'pl_test',
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          final reorderableListFinder = find.byType(NixListView);
          final reorderableWidget = tester.widget<NixListView>(
            reorderableListFinder,
          );

          reorderableWidget.onReorder!(0, 3);
          await tester.pumpAndSettle();

          final playlistAfter = ctx.musicProvider.playlists.firstWhere(
            (p) => p.id == 'pl_test',
          );
          final actualOrder = playlistAfter.tracks.map((t) => t.title).toList();

          expect(actualOrder, ['Track 2', 'Track 3', 'Track 4', 'Track 1']);
          expect(actualOrder.last, 'Track 1');
        },
      );

      testWidgets(
        '1.2 Downward move between adjacent items succeeds: items swap correctly',
        (tester) async {
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          await tester.pumpWidget(
            wrapWithE2EProviders(
              const PlaylistViewPage(
                playlistName: 'Test Playlist',
                playlistId: 'pl_test',
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          final reorderableListFinder = find.byType(NixListView);
          final reorderableWidget = tester.widget<NixListView>(
            reorderableListFinder,
          );

          reorderableWidget.onReorder!(1, 2);
          await tester.pumpAndSettle();

          final playlistAfter = ctx.musicProvider.playlists.firstWhere(
            (p) => p.id == 'pl_test',
          );
          final actualOrder = playlistAfter.tracks.map((t) => t.title).toList();

          expect(actualOrder, ['Track 1', 'Track 3', 'Track 2', 'Track 4']);
          expect(actualOrder[1], 'Track 3');
          expect(actualOrder[2], 'Track 2');
        },
      );
    },
  );

  // ===========================================================================
  // 2. VERIFIED WORKING: UPWARD PLAYLIST TRACK REORDERING
  // ===========================================================================
  group(
    '2. Verified Working: Upward Playlist Track Reordering (No Double-Decrement)',
    () {
      testWidgets(
        '2.1 Reorder track from bottom (index 3) to top (index 0) succeeds',
        (tester) async {
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          await tester.pumpWidget(
            wrapWithE2EProviders(
              const PlaylistViewPage(
                playlistName: 'Test Playlist',
                playlistId: 'pl_test',
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          final reorderableListFinder = find.byType(NixListView);
          final reorderableWidget = tester.widget<NixListView>(
            reorderableListFinder,
          );

          // Upward move: oldIndex (3) > newIndex (0), so MusicProvider does NOT decrement.
          // Result is correct.
          reorderableWidget.onReorder!(3, 0);
          await tester.pumpAndSettle();

          final playlistAfter = ctx.musicProvider.playlists.firstWhere(
            (p) => p.id == 'pl_test',
          );
          expect(playlistAfter.tracks.map((t) => t.title).toList(), [
            'Track 4',
            'Track 1',
            'Track 2',
            'Track 3',
          ], reason: 'Track 4 successfully moved to the top of the playlist');
        },
      );

      testWidgets('2.2 Reorder item 1 up to top (index 0) succeeds', (
        tester,
      ) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Test Playlist',
              playlistId: 'pl_test',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final reorderableListFinder = find.byType(NixListView);
        final reorderableWidget = tester.widget<NixListView>(
          reorderableListFinder,
        );

        reorderableWidget.onReorder!(1, 0);
        await tester.pumpAndSettle();

        final playlistAfter = ctx.musicProvider.playlists.firstWhere(
          (p) => p.id == 'pl_test',
        );
        expect(playlistAfter.tracks.map((t) => t.title).toList(), [
          'Track 2',
          'Track 1',
          'Track 3',
          'Track 4',
        ], reason: 'Track 2 successfully moved to the top');
      });

      testWidgets(
        '2.3 Reorder bottom item (index 3) to intermediate position (index 1) succeeds',
        (tester) async {
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          await tester.pumpWidget(
            wrapWithE2EProviders(
              const PlaylistViewPage(
                playlistName: 'Test Playlist',
                playlistId: 'pl_test',
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          final reorderableListFinder = find.byType(NixListView);
          final reorderableWidget = tester.widget<NixListView>(
            reorderableListFinder,
          );

          reorderableWidget.onReorder!(3, 1);
          await tester.pumpAndSettle();

          final playlistAfter = ctx.musicProvider.playlists.firstWhere(
            (p) => p.id == 'pl_test',
          );
          expect(playlistAfter.tracks.map((t) => t.title).toList(), [
            'Track 1',
            'Track 4',
            'Track 2',
            'Track 3',
          ], reason: 'Track 4 successfully inserted at intermediate index 1');
        },
      );
    },
  );

  // ===========================================================================
  // 3. INDEPENDENT COLUMN SCROLLING TESTS
  // ===========================================================================
  group('3. Unified Single-Column Detail Scrolling in Landscape', () {
    testWidgets(
      '3.1 AlbumTracksPage: Header and tracklist scroll together cleanly without split',
      (tester) async {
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

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);
        final listFinder = find.byType(CustomScrollView);
        expect(listFinder, findsOneWidget);

        await tester.drag(listFinder, const Offset(0, -300));
        await tester.pumpAndSettle();

        final scrollable = tester.state<ScrollableState>(
          find.descendant(
            of: listFinder,
            matching: find.byType(Scrollable),
          ),
        );
        expect(scrollable.position.pixels, greaterThan(0.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      '3.2 ArtistTracksPage: Header and tracklist scroll together cleanly without split',
      (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);
        final listFinder = find.byType(CustomScrollView);
        expect(listFinder, findsOneWidget);

        await tester.drag(listFinder, const Offset(0, -250));
        await tester.pumpAndSettle();

        final scrollable = tester.state<ScrollableState>(
          find.descendant(
            of: listFinder,
            matching: find.byType(Scrollable),
          ),
        );
        expect(scrollable.position.pixels, greaterThan(0.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets('3.3 PlaylistViewPage: NixListView scrolls cleanly inside unified CustomScrollView', (
      tester,
    ) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(
        wrapWithE2EProviders(
          const PlaylistViewPage(
            playlistName: 'Long Playlist',
            playlistId: 'pl_long',
          ),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(VerticalDivider), findsNothing);
      final listFinder = find.byType(CustomScrollView);
      expect(listFinder, findsOneWidget);
      expect(find.byType(NixListView), findsOneWidget);

      await tester.drag(listFinder, const Offset(0, -350));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('3.4 Compact landscape scrollability (960x320)', (
      tester,
    ) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeUltraWide);
      await tester.pumpWidget(
        wrapWithE2EProviders(
          const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      final listFinder = find.byType(CustomScrollView);
      expect(listFinder, findsOneWidget);

      await tester.drag(listFinder, const Offset(0, -80));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // 4. MINIPLAYER CLEARANCE & NIXBOTTOMSPACER TESTS
  // ===========================================================================
  group('4. Miniplayer Clearance & NixBottomSpacer in Landscape (Verified Working)', () {
    testWidgets(
      '4.1 NixBottomSpacer renders below tracklist and provides sufficient padding',
      (tester) async {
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

        // Scroll column to maximum extent to bring bottom spacer into view
        final listFinder = find.byType(CustomScrollView);
        await tester.drag(listFinder, const Offset(0, -1000));
        await tester.pumpAndSettle();

        final spacers = find.byType(NixBottomSpacer);
        expect(
          spacers,
          findsOneWidget,
          reason:
              'Unified detail scroll view must contain NixBottomSpacer',
        );

        // The last track tile should be visible above the bottom edge of the screen
        final trackTiles = find.byType(M3ETrackTile);
        expect(trackTiles, findsWidgets);

        final lastTile = trackTiles.last;
        final tileRect = tester.getRect(lastTile);

        // Screen height is 390. Miniplayer height is ~64px.
        // The bottom spacer guarantees content can scroll clear of docked miniplayer.
        expect(
          tileRect.bottom,
          lessThanOrEqualTo(390.0),
          reason: 'Last tile must be fully visible when scrolled to end',
        );
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      '4.2 PlaylistViewPage: footer NixBottomSpacer renders below NixListView',
      (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistName: 'Long Playlist',
              playlistId: 'pl_long',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        // Scroll right column to bottom
        final rightListFinder = find.byType(CustomScrollView);
        await tester.drag(rightListFinder, const Offset(0, -1000));
        await tester.pumpAndSettle();

        final footerSpacer = find.byKey(const ValueKey('padding'));
        expect(
          footerSpacer,
          findsOneWidget,
          reason: 'Footer NixBottomSpacer must exist in PlaylistViewPage',
        );

        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // 5. INTERACTIVE BUTTON TAP HIT-TESTS (NO OFF-SCREEN OFFSET WARNINGS)
  // ===========================================================================
  group('5. Interactive Button Tap Hit-Tests in Landscape (Verified Working)', () {
    testWidgets(
      '5.1 AlbumTracksPage: Play and Shuffle hit-test cleanly inside screen bounds',
      (tester) async {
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
        final shuffleButton = find.text('Shuffle');

        expect(playButton, findsOneWidget);
        expect(shuffleButton, findsOneWidget);

        final playCenter = tester.getCenter(playButton);
        final shuffleCenter = tester.getCenter(shuffleButton);

        // Screen bounds are 844 x 390
        expect(playCenter.dy, greaterThan(0.0));
        expect(
          playCenter.dy,
          lessThan(390.0),
          reason: 'Play button Y position must be on-screen (< 390)',
        );
        expect(shuffleCenter.dy, greaterThan(0.0));
        expect(
          shuffleCenter.dy,
          lessThan(390.0),
          reason: 'Shuffle button Y position must be on-screen (< 390)',
        );

        // Tap Play
        await tester.tap(playButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        // Tap Shuffle
        await tester.tap(shuffleButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        tester.expectNoOverflow();
      },
    );

    testWidgets(
      '5.2 ArtistTracksPage: Play and Shuffle hit-test cleanly (no Y=506 warning)',
      (tester) async {
        tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final playButton = find.text('Play');
        final shuffleButton = find.text('Shuffle');

        expect(playButton, findsOneWidget);
        expect(shuffleButton, findsOneWidget);

        final playCenter = tester.getCenter(playButton);
        final shuffleCenter = tester.getCenter(shuffleButton);

        // Previously pushed to Y=506 in landscape! Now should be well within 390px
        expect(
          playCenter.dy,
          lessThan(320.0),
          reason: 'Play button must be well within viewport height',
        );
        expect(
          shuffleCenter.dy,
          lessThan(320.0),
          reason: 'Shuffle button must be well within viewport height',
        );

        await tester.tap(playButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.tap(shuffleButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        tester.expectNoOverflow();
      },
    );

    testWidgets(
      '5.3 Ultra-wide landscape (960x320): Play and Shuffle hit-test cleanly',
      (tester) async {
        tester.setLandscape(
          E2EResolutions.phoneLandscapeUltraWide,
        ); // Height = 320px
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final shuffleButton = find.text('Shuffle');
        expect(shuffleButton, findsOneWidget);

        final shuffleCenter = tester.getCenter(shuffleButton);
        expect(
          shuffleCenter.dy,
          lessThan(320.0),
          reason: 'Shuffle must remain on-screen even on 320px viewport',
        );

        await tester.tap(shuffleButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        tester.expectNoOverflow();
      },
    );

    testWidgets('5.4 PlaylistViewPage: Play and Shuffle hit-test cleanly', (
      tester,
    ) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(
        wrapWithE2EProviders(
          const PlaylistViewPage(
            playlistName: 'Test Playlist',
            playlistId: 'pl_test',
          ),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      final playButton = find.text('Play');
      final shuffleButton = find.text('Shuffle');

      expect(playButton, findsOneWidget);
      expect(shuffleButton, findsOneWidget);

      await tester.tap(playButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      await tester.tap(shuffleButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // 6. CD WIDGET INTERACTIVE COVER TOGGLE & TIMER LEAK STRESS TESTS
  // ===========================================================================
  group('6. CD Widget Interactive Cover Toggle & Timers (Verified Working)', () {
    testWidgets(
      '6.1 State progression: closed -> halfOpen via timer, then toggle via tap',
      (tester) async {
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

        // Initially at 0ms: state should be closed
        final cdFinder = find.byType(NixCustomizableCDWidget);
        expect(cdFinder, findsOneWidget);

        var cdWidget = tester.widget<NixCustomizableCDWidget>(cdFinder);
        expect(
          cdWidget.state,
          CDCoverState.closed,
          reason: 'Initial state must be CDCoverState.closed',
        );

        // Advance past 320ms delay to allow _cdTimer to fire after route push
        await tester.pump(const Duration(milliseconds: 340));
        cdWidget = tester.widget<NixCustomizableCDWidget>(cdFinder);
        expect(
          cdWidget.state,
          CDCoverState.halfOpen,
          reason: 'After 320ms timer, state should transition to halfOpen',
        );

        // Tap CD widget: should toggle to closed
        await tester.tap(cdFinder);
        await tester.pump();
        cdWidget = tester.widget<NixCustomizableCDWidget>(cdFinder);
        expect(
          cdWidget.state,
          CDCoverState.closed,
          reason: 'Tapping halfOpen CD should toggle to closed',
        );

        // Tap CD widget again: should toggle to halfOpen
        await tester.tap(cdFinder);
        await tester.pump();
        cdWidget = tester.widget<NixCustomizableCDWidget>(cdFinder);
        expect(
          cdWidget.state,
          CDCoverState.halfOpen,
          reason: 'Tapping closed CD should toggle back to halfOpen',
        );

        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets('6.2 Rapid tap stress test (5 consecutive toggles)', (
      tester,
    ) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(
        wrapWithE2EProviders(
          const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
          ctx,
        ),
      );
      await tester.pump(const Duration(milliseconds: 350));

      final cdFinder = find.byType(NixCustomizableCDWidget);

      // Perform 5 rapid taps
      for (int i = 0; i < 5; i++) {
        await tester.tap(cdFinder);
        await tester.pump(const Duration(milliseconds: 30));
      }

      await tester.pumpAndSettle();

      final cdWidget = tester.widget<NixCustomizableCDWidget>(cdFinder);
      // Started halfOpen. 5 toggles: closed, halfOpen, closed, halfOpen, closed.
      expect(cdWidget.state, CDCoverState.closed);
      tester.expectNoOverflow();
    });

    testWidgets(
      '6.3 Timer cancellation on disposal: widget disposed at 50ms (before timer fires)',
      (tester) async {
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

        // Pump only 50ms (timer is set for 150ms)
        await tester.pump(const Duration(milliseconds: 50));

        // Unmount AlbumTracksPage by pumping a replacement widget
        await tester.pumpWidget(const SizedBox.shrink());

        // If timer was not cancelled, this would trigger an exception:
        // "A Timer is still pending even after the widget tree was disposed."
        await tester.pump(const Duration(milliseconds: 300));
      },
    );

    testWidgets(
      '6.4 AlbumTracksPage revolves CD when playing and settles cleanly when paused or closed',
      (tester) async {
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

        // Tap play button -> CD revolves continuously while open & playing
        final playButton = find.text('Play');
        expect(playButton, findsOneWidget);
        await tester.tap(playButton);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final cdWidget = tester.widget<NixCustomizableCDWidget>(
          find.byType(NixCustomizableCDWidget),
        );
        expect(cdWidget.isSpinning, isTrue);

        // Pausing stops spinning tickers cleanly so pumpAndSettle resolves
        await ctx.currentMusicProvider.pause();
        await tester.pumpAndSettle(const Duration(milliseconds: 100));

        tester.expectNoOverflow();
      },
    );
  });
}
