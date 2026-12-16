// test/e2e/challenger_m3_r2_verification_test.dart
//
// Empirical Verification Suite by Challenger m3_r2_1
// Verifies PlaylistViewPage layout switching, hierarchy, and overflow prevention
// across portrait (599x400) and landscape (600x400 and extreme viewports).

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nix_design/nix_design.dart' show NixListView;
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> baseTracks = E2EFixtures.createTrackList(10);
  final Playlist basePlaylist = E2EFixtures.createPlaylist(
    id: 'pl_r2_verify_1',
    name: 'R2 Verification Playlist',
    tracks: baseTracks,
  );

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: baseTracks,
      initialPlaylists: [basePlaylist],
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('M3-R2-EMPIRICAL: PlaylistViewPage Layout & Hierarchy Verification', () {
    testWidgets('1. Portrait mode (599x400) has exactly 1 NestedScrollView and 1 SliverAppBar', (tester) async {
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

      final nestedScrollViewFinder = find.byType(NestedScrollView);
      final sliverAppBarFinder = find.byType(SliverAppBar);

      expect(
        nestedScrollViewFinder,
        findsOneWidget,
        reason: 'Portrait mode must contain exactly 1 NestedScrollView',
      );
      expect(
        sliverAppBarFinder,
        findsOneWidget,
        reason: 'Portrait mode must contain exactly 1 SliverAppBar',
      );
    });

    testWidgets('2. Repeated breakpoint transition (599x400 <-> 600x400) switches cleanly without StackOverflowError or any exceptions', (tester) async {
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

      // Transition cycle 1: 599 -> 600
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(SliverAppBar), findsNothing);
      expect(find.byType(NixListView), findsOneWidget);

      // Transition cycle 2: 600 -> 599
      tester.setViewport(const Size(599, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // Transition cycle 3: 599 -> 600
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(SliverAppBar), findsNothing);
      expect(find.byType(NixListView), findsOneWidget);

      // Transition cycle 4: 600 -> 599
      tester.setViewport(const Size(599, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // Transition cycle 5: 599 -> 600
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(SliverAppBar), findsNothing);
      expect(find.byType(NixListView), findsOneWidget);
    });

    const landscapeViewports = [
      ('Breakpoint 600x400 (1.5:1)', Size(600, 400)),
      ('Ultra-Wide 1280x400 (3.2:1)', Size(1280, 400)),
      ('Ultra-Wide 1920x600 (3.2:1)', Size(1920, 600)),
      ('Ultra-Wide 2560x720 (3.55:1)', Size(2560, 720)),
      ('Short Landscape 800x320 (2.5:1)', Size(800, 320)),
      ('Short Landscape 720x300 (2.4:1)', Size(720, 300)),
      ('Compact Landscape 640x360 (1.77:1)', Size(640, 360)),
      ('Ultra-Short Split 960x320 (3.0:1)', Size(960, 320)),
    ];

    for (final (label, size) in landscapeViewports) {
      testWidgets('3. Landscape $label renders with 0 NestedScrollView, 0 SliverAppBar, and 0 overflows', (tester) async {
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

        // Check widget hierarchy constraints
        expect(
          find.byType(NestedScrollView),
          findsNothing,
          reason: 'Landscape mode ($label) must contain 0 NestedScrollView instances',
        );
        expect(
          find.byType(SliverAppBar),
          findsNothing,
          reason: 'Landscape mode ($label) must contain 0 SliverAppBar instances',
        );

        // Check required split view components
        expect(find.byType(BackButton), findsOneWidget);
        expect(find.byType(VerticalDivider), findsOneWidget);
        expect(find.byType(NixListView), findsOneWidget);

        // Scroll both columns to ensure no hidden overflow or scroll errors
        await tester.fling(find.byType(CustomScrollView).first, const Offset(0, -300), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.fling(find.byType(SingleChildScrollView).first, const Offset(0, -200), 800);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });
    }
  });
}
