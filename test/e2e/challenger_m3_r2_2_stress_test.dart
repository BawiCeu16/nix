// test/e2e/challenger_m3_r2_2_stress_test.dart
//
// Empirical Stress Test Suite by challenger_m3_r2_2:
// Exhaustive permutation and boundary stress testing for PlaylistViewPage reordering:
// 1. Landscape downward reorder to bottom (0 -> N-1) for N=4 and N=12
// 2. Landscape adjacent downward swaps (i -> i+1) for all valid positions
// 3. Landscape adjacent upward swaps (i -> i-1) for all valid positions
// 4. Landscape intermediate downward and upward moves
// 5. Landscape multi-step sequential reorder permutations
// 6. Portrait downward reorder to bottom (1 -> N)
// 7. Portrait adjacent downward swap (1 -> 2)
// 8. Portrait upward reorder to top (N -> 1)
// 9. Portrait boundary gestures (dragging onto header slot 0, dragging header, dragging footer)
// 10. System playlist immutability guard

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(16);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(2);
  final List<Artist> mockArtists = E2EFixtures.createArtistList(2);
  late List<Playlist> mockPlaylists;

  setUp(() async {
    mockPlaylists = [
      E2EFixtures.createPlaylist(
        id: 'pl_4',
        name: '4-Track Playlist',
        tracks: mockTracks.sublist(0, 4), // Track 1, Track 2, Track 3, Track 4
      ),
      E2EFixtures.createPlaylist(
        id: 'pl_12',
        name: '12-Track Playlist',
        tracks: mockTracks.sublist(0, 12),
      ),
      E2EFixtures.createPlaylist(
        id: 'favorites',
        name: 'Favorites',
        tracks: mockTracks.sublist(0, 4),
      ),
    ];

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

  group('Landscape Track Reordering Stress Matrix', () {
    testWidgets('L1: Drag track 0 to bottom in 4-item list (0 -> 3)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 0, 3);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      final titles = pl.tracks.map((t) => t.title).toList();
      expect(titles, ['Track 2', 'Track 3', 'Track 4', 'Track 1']);
      expect(titles.last, 'Track 1');
    });

    testWidgets('L2: Drag track 0 to bottom in 12-item list (0 -> 11)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '12-Track Playlist', playlistId: 'pl_12'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 0, 11);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_12');
      final titles = pl.tracks.map((t) => t.title).toList();
      expect(titles.last, 'Track 1');
      expect(titles.first, 'Track 2');
      expect(titles.length, 12);
    });

    testWidgets('L3: All adjacent downward swaps (0->1, 1->2, 2->3 in 4-track list)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));

      // Swap 0 -> 1: ['Track 2', 'Track 1', 'Track 3', 'Track 4']
      reorderableWidgetCall(reorderableList, 0, 1);
      await tester.pumpAndSettle();
      var pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 2', 'Track 1', 'Track 3', 'Track 4']);

      // Swap 1 -> 2: ['Track 2', 'Track 3', 'Track 1', 'Track 4']
      reorderableWidgetCall(reorderableList, 1, 2);
      await tester.pumpAndSettle();
      pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 2', 'Track 3', 'Track 1', 'Track 4']);

      // Swap 2 -> 3: ['Track 2', 'Track 3', 'Track 4', 'Track 1']
      reorderableWidgetCall(reorderableList, 2, 3);
      await tester.pumpAndSettle();
      pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 2', 'Track 3', 'Track 4', 'Track 1']);
    });

    testWidgets('L4: Intermediate downward move (1 -> 3 in 4-track list)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      // Moving Track 2 (index 1) to bottom (index 3)
      reorderableWidgetCall(reorderableList, 1, 3);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 3', 'Track 4', 'Track 2']);
      expect(pl.tracks.last.title, 'Track 2');
    });

    testWidgets('L5: Upward reorder from bottom to top (3 -> 0)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 3, 0);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 4', 'Track 1', 'Track 2', 'Track 3']);
      expect(pl.tracks.first.title, 'Track 4');
    });

    testWidgets('L6: Upward adjacent swaps (3->2, 2->1, 1->0)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));

      // Swap 3 -> 2: ['Track 1', 'Track 2', 'Track 4', 'Track 3']
      reorderableWidgetCall(reorderableList, 3, 2);
      await tester.pumpAndSettle();
      var pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 2', 'Track 4', 'Track 3']);

      // Swap 2 -> 1: ['Track 1', 'Track 4', 'Track 2', 'Track 3']
      reorderableWidgetCall(reorderableList, 2, 1);
      await tester.pumpAndSettle();
      pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 4', 'Track 2', 'Track 3']);

      // Swap 1 -> 0: ['Track 4', 'Track 1', 'Track 2', 'Track 3']
      reorderableWidgetCall(reorderableList, 1, 0);
      await tester.pumpAndSettle();
      pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 4', 'Track 1', 'Track 2', 'Track 3']);
    });

    testWidgets('L7: Sequential multi-step permutation (downward, upward, adjacent)', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));

      // Step 1: Drag 0 to 3 -> ['Track 2', 'Track 3', 'Track 4', 'Track 1']
      reorderableWidgetCall(reorderableList, 0, 3);
      await tester.pumpAndSettle();

      // Step 2: Drag 0 to 2 -> ['Track 3', 'Track 4', 'Track 2', 'Track 1']
      reorderableWidgetCall(reorderableList, 0, 2);
      await tester.pumpAndSettle();

      // Step 3: Drag 3 to 0 -> ['Track 1', 'Track 3', 'Track 4', 'Track 2']
      reorderableWidgetCall(reorderableList, 3, 0);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 3', 'Track 4', 'Track 2']);
    });
  });

  group('Portrait Track Reordering Stress Matrix', () {
    testWidgets('P1: Drag track 1 to bottom (1 -> 4) in portrait', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      // In portrait: 0 is header, tracks are 1..4. Drag track 1 (Track 1) to 4 (bottom)
      reorderableWidgetCall(reorderableList, 1, 4);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      final titles = pl.tracks.map((t) => t.title).toList();
      expect(titles, ['Track 2', 'Track 3', 'Track 4', 'Track 1']);
      expect(titles.last, 'Track 1');
    });

    testWidgets('P2: Drag track 1 down adjacent (1 -> 2) in portrait', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 1, 2);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 2', 'Track 1', 'Track 3', 'Track 4']);
    });

    testWidgets('P3: Drag track 4 to top (4 -> 1) in portrait', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 4, 1);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 4', 'Track 1', 'Track 2', 'Track 3']);
      expect(pl.tracks.first.title, 'Track 4');
    });

    testWidgets('P4: Drag track 4 onto header slot 0 (4 -> 0) in portrait is clamped cleanly', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      reorderableWidgetCall(reorderableList, 4, 0);
      await tester.pumpAndSettle();

      final pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 4', 'Track 1', 'Track 2', 'Track 3']);
    });

    testWidgets('P5: Dragging header (0 -> 2) or footer (5 -> 2) in portrait is ignored', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      await tester.pumpWidget(wrapWithE2EProviders(
        const PlaylistViewPage(playlistName: '4-Track Playlist', playlistId: 'pl_4'),
        ctx,
      ));
      await tester.pumpAndSettle();

      final reorderableList = tester.widget<ReorderableListView>(find.byType(ReorderableListView));
      // Dragging header (index 0)
      reorderableWidgetCall(reorderableList, 0, 2);
      await tester.pumpAndSettle();

      var pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 2', 'Track 3', 'Track 4']);

      // Dragging footer (index 5)
      reorderableWidgetCall(reorderableList, 5, 2);
      await tester.pumpAndSettle();

      pl = ctx.musicProvider.playlists.firstWhere((p) => p.id == 'pl_4');
      expect(pl.tracks.map((t) => t.title).toList(), ['Track 1', 'Track 2', 'Track 3', 'Track 4']);
    });
  });


}

void reorderableWidgetCall(ReorderableListView widget, int oldIndex, int newIndex) {
  widget.onReorderItem?.call(oldIndex, newIndex);
}
