import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/screens/music/playlists_page.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/widgets/tiles/queue_tile.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

import '../e2e/e2e_test_harness.dart';

class _QueueMutableMusicProvider extends TestCurrentMusicProvider {
  @override
  void removeFromQueue(int index) {
    final pl = currentPlaylist;
    if (pl == null || index < 0 || index >= pl.tracks.length) return;
    final nextTracks = List<Track>.from(pl.tracks)..removeAt(index);
    setTrackForTest(
      currentTrack,
      playlist: pl.copyWith(tracks: nextTracks),
      playing: isPlaying,
    );
  }

  @override
  void reorderQueue(int oldIndex, int newIndex) {
    final pl = currentPlaylist;
    if (pl == null) return;
    final nextTracks = List<Track>.from(pl.tracks);
    if (oldIndex < 0 || oldIndex >= nextTracks.length) return;
    if (newIndex < 0 || newIndex >= nextTracks.length) return;
    final moved = nextTracks.removeAt(oldIndex);
    nextTracks.insert(newIndex, moved);
    setTrackForTest(
      currentTrack,
      playlist: pl.copyWith(tracks: nextTracks),
      playing: isPlaying,
    );
  }
}

void main() {
  group('QueueView nix_design polish & interactions', () {
    late E2ETestContext ctx;
    late _QueueMutableMusicProvider queueMusic;

    setUp(() async {
      final tracks = E2EFixtures.createTrackList(8);
      final playlist = E2EFixtures.createPlaylist(
        id: 'q1',
        name: 'Queue',
        tracks: tracks,
      );
      queueMusic = _QueueMutableMusicProvider();
      ctx = await setUpE2ETest(
        initialTracks: tracks,
        initialPlaylists: [playlist],
      );
      ctx.settingsProvider.setIsQueueLocked(false);
      queueMusic.setTrackForTest(
        tracks.first,
        playlist: Playlist(
          id: 'q1',
          name: 'Queue',
          tracks: List.of(tracks),
          createdAt: DateTime.now(),
        ),
        playing: true,
      );
    });

    tearDown(() async {
      queueMusic.dispose();
      await tearDownE2ETest(ctx);
    });

    Widget wrapQueue(Widget child) {
      return wrapWithE2EProviders(
        ChangeNotifierProvider<CurrentMusicProvider>.value(
          value: queueMusic,
          child: Scaffold(body: child),
        ),
        ctx,
      );
    }

    testWidgets(
      'QueueView renders full-height ListView with scrollPadding bottom clearance and track badge',
      (tester) async {
        tester.setViewport(const Size(412, 820));
        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapQueue(
            QueueView(
              queueProgressValue: 1.0,
              maxOffset: 820.0,
              topInset: 0.0,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Queue'), findsOneWidget);
        expect(find.text('8 tracks'), findsOneWidget);

        final sheetRect = tester.getRect(find.byType(NixListView));
        final listRect = tester.getRect(find.byType(ListView));
        expect(listRect.bottom, closeTo(sheetRect.bottom, 1.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'QueueView swipe left reveals Nix pill dismiss slide and removes item cleanly',
      (tester) async {
        tester.setViewport(const Size(412, 820));
        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapQueue(
            QueueView(
              queueProgressValue: 1.0,
              maxOffset: 820.0,
              topInset: 0.0,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Track 2'), findsOneWidget);
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Track 2')),
        );
        await gesture.moveBy(const Offset(-24.0, 0.0));
        await tester.pump();
        await gesture.moveBy(const Offset(-100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.delete_bin_line), findsOneWidget);
        expect(find.text('Remove'), findsNothing);

        await gesture.moveBy(const Offset(-140.0, 0.0));
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.text('Track 2'), findsNothing);
        expect(find.text('7 tracks'), findsOneWidget);
        expect(queueMusic.currentPlaylist?.tracks.length, equals(7));
      },
    );

    testWidgets(
      'QueueView reorder handle fires onReorderBegin/onReorderEnd and reorders queue',
      (tester) async {
        tester.setViewport(const Size(412, 820));
        final controller = ScrollController();
        addTearDown(controller.dispose);
        bool beginCalled = false;
        bool endCalled = false;

        await tester.pumpWidget(
          wrapQueue(
            QueueView(
              queueProgressValue: 1.0,
              maxOffset: 820.0,
              topInset: 0.0,
              controller: controller,
              onReorderBegin: () => beginCalled = true,
              onReorderEnd: () => endCalled = true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final firstHandle = find.byType(NixReorderHandle).first;
        final gesture = await tester.startGesture(
          tester.getCenter(firstHandle),
        );
        await gesture.moveBy(const Offset(0.0, 24.0));
        await tester.pump();
        await gesture.moveBy(const Offset(0.0, 90.0));
        await tester.pump();
        expect(beginCalled, isTrue);

        await gesture.up();
        await tester.pumpAndSettle();
        expect(endCalled, isTrue);
        expect(
          queueMusic.currentPlaylist?.tracks.first.title,
          isNot(equals('Track 1')),
        );
      },
    );

    testWidgets(
      'QueueView swipe left then swipe back right cancels removal cleanly',
      (tester) async {
        tester.setViewport(const Size(412, 820));
        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapQueue(
            QueueView(
              queueProgressValue: 1.0,
              maxOffset: 820.0,
              topInset: 0.0,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final initialX = tester.getTopLeft(find.text('Track 2')).dx;
        final gesture = await tester.startGesture(
          tester.getCenter(find.text('Track 2')),
        );
        await gesture.moveBy(const Offset(-25.0, 0.0));
        await tester.pump();
        await gesture.moveBy(const Offset(-200.0, 0.0));
        await tester.pump();
        expect(
          tester.getTopLeft(find.text('Track 2')).dx,
          lessThan(initialX - 140.0),
        );

        await gesture.moveBy(const Offset(180.0, 0.0));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();

        expect(find.text('Track 2'), findsOneWidget);
        expect(find.text('8 tracks'), findsOneWidget);
        expect(queueMusic.currentPlaylist?.tracks.length, equals(8));
        expect(
          tester.getTopLeft(find.text('Track 2')).dx,
          closeTo(initialX, 1.0),
        );
      },
    );

    testWidgets(
      'QueueView scrolls smoothly even during sheet settle below 0.98 progress',
      (tester) async {
        tester.setViewport(const Size(412, 420));
        final controller = ScrollController();
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          wrapQueue(
            QueueView(
              queueProgressValue: 0.95,
              maxOffset: 420.0,
              topInset: 0.0,
              controller: controller,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(controller.hasClients, isTrue);
        expect(controller.position.maxScrollExtent, greaterThan(0.0));

        await tester.drag(find.byType(NixListView), const Offset(0.0, -140.0));
        await tester.pumpAndSettle();

        expect(controller.offset, greaterThan(40.0));
      },
    );

    testWidgets(
      'QueueTile and M3ETrackTile and PlaylistsPage swipe actions render icon only without text',
      (tester) async {
        tester.setViewport(const Size(412, 820));
        final track = E2EFixtures.createTrack(id: 99, title: 'Swipe Song');

        // 1. QueueTile swipe left -> delete icon only, no 'Remove' text.
        await tester.pumpWidget(
          wrapQueue(
            QueueTile(title: 'Queue Item', subtitle: 'Artist', onRemove: () {}),
          ),
        );
        await tester.pumpAndSettle();

        final qGesture = await tester.startGesture(
          tester.getCenter(find.text('Queue Item')),
        );
        await qGesture.moveBy(const Offset(-24.0, 0.0));
        await tester.pump();
        await qGesture.moveBy(const Offset(-100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.delete_bin_line), findsOneWidget);
        expect(find.text('Remove'), findsNothing);
        await qGesture.up();
        await tester.pumpAndSettle();

        // 2. M3ETrackTile swipe right (Play Next) & left (Remove) -> icons only.
        await tester.pumpWidget(
          wrapQueue(
            M3ETrackTile(
              track: track,
              showSwipeOverride: true,
              onRemove: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        final rightSwipe = await tester.startGesture(
          tester.getCenter(find.text('Swipe Song')),
        );
        await rightSwipe.moveBy(const Offset(24.0, 0.0));
        await tester.pump();
        await rightSwipe.moveBy(const Offset(100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.skip_forward_fill), findsOneWidget);
        expect(find.text('Play Next'), findsNothing);
        expect(find.text('Play Now'), findsNothing);
        await rightSwipe.up();
        await tester.pumpAndSettle();

        final leftSwipe = await tester.startGesture(
          tester.getCenter(find.text('Swipe Song')),
        );
        await leftSwipe.moveBy(const Offset(-24.0, 0.0));
        await tester.pump();
        await leftSwipe.moveBy(const Offset(-100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.delete_bin_line), findsOneWidget);
        expect(find.text('Remove'), findsNothing);
        await leftSwipe.up();
        await tester.pumpAndSettle();

        // 3. M3ETrackTile swipe right when miniplayer hidden (Play Now icon) -> icon only.
        queueMusic.setTrackForTest(null, playlist: null, playing: false);
        await tester.pumpAndSettle();
        final playNowSwipe = await tester.startGesture(
          tester.getCenter(find.text('Swipe Song')),
        );
        await playNowSwipe.moveBy(const Offset(24.0, 0.0));
        await tester.pump();
        await playNowSwipe.moveBy(const Offset(100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.play_fill), findsOneWidget);
        expect(find.text('Play Now'), findsNothing);
        await playNowSwipe.up();
        await tester.pumpAndSettle();

        // 4. PlaylistsPage swipe left -> delete icon only, no 'Delete' text.
        await tester.pumpWidget(wrapQueue(const PlaylistsPage()));
        await tester.pumpAndSettle();

        final plGesture = await tester.startGesture(
          tester.getCenter(find.text('Queue')),
        );
        await plGesture.moveBy(const Offset(-24.0, 0.0));
        await tester.pump();
        await plGesture.moveBy(const Offset(-100.0, 0.0));
        await tester.pump();
        expect(find.byIcon(FlutterRemix.delete_bin_line), findsOneWidget);
        expect(find.text('Delete'), findsNothing);
        await plGesture.up();
        await tester.pumpAndSettle();
      },
    );
  });
}
