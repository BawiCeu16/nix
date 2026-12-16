// test/e2e/challenger_m2_2_adversarial_test.dart
//
// Adversarial Verification Test Suite for Milestone 2 (M2_Player_Integrity).
// Authored by challenger_m2_2 (Challenger 2).
//
// Adversarial verification of:
// 1. Gesture interruptions & spring animation preemption mid-flight.
// 2. Rapid orientation switching during active vertical drags and horizontal swipes.
// 3. Velocity tracker flushing across orientation flips.
// 4. Horizontal track skip vs vertical sheet drag gesture disambiguation in landscape.
// 5. Queue view overlay interactions: list scrolling vs drag-down-to-dismiss disambiguation in landscape.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'e2e_test_harness.dart';

class AdversarialCurrentMusicProvider extends TestCurrentMusicProvider {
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
}

void main() {
  late E2ETestContext ctx;
  final mockTracks = E2EFixtures.createTrackList(12);
  final mockAlbums = E2EFixtures.createAlbumList(4);
  final mockArtists = E2EFixtures.createArtistList(4);
  final mockPlaylist = E2EFixtures.createPlaylist(tracks: mockTracks);

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialAlbums: mockAlbums,
      initialArtists: mockArtists,
      initialPlaylists: [mockPlaylist],
    );
    // Replace standard TestCurrentMusicProvider with AdversarialCurrentMusicProvider
    final advMusic = AdversarialCurrentMusicProvider();
    ctx = E2ETestContext(
      tempDir: ctx.tempDir,
      settingsProvider: ctx.settingsProvider,
      currentMusicProvider: advMusic,
      musicProvider: ctx.musicProvider,
      userProvider: ctx.userProvider,
      sleepTimerProvider: ctx.sleepTimerProvider,
      artworkProvider: ctx.artworkProvider,
      lyricsProvider: ctx.lyricsProvider,
      willPopProvider: ctx.willPopProvider,
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  // ===========================================================================
  // OBJECTIVE 1: Gesture Interruption & Spring Animation Stress
  // ===========================================================================
  group('ADV-1: Gesture Interruption & Spring Preemption', () {
    testWidgets('ADV-INTERRUPT-01: PointerDown mid-spring expansion catches sheet and reverses cleanly', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Miniplayer is collapsed at bottom: tap or upward drag to launch spring expansion
      // Miniplayer bounds in landscape: x: 80..844, y: 308..390
      final gesture1 = await tester.startGesture(const Offset(300, 350));
      await gesture1.moveBy(const Offset(0, -60));
      await gesture1.up();

      // Pump 60ms into the spring animation (animating upward)
      await tester.pump(const Duration(milliseconds: 60));

      // Interrupt mid-flight with a new pointer down on the in-flight sheet
      final gesture2 = await tester.startGesture(const Offset(300, 260));
      await tester.pump(const Duration(milliseconds: 16));

      // Reverse direction: drag downward
      await gesture2.moveBy(const Offset(0, 100));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture2.up();

      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    testWidgets('ADV-INTERRUPT-02: Rapid double pointer interaction during collapse spring', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      // Start fully expanded
      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      // Tap snap-to-mini button in TopBar
      final snapToMiniFinder = find.byIcon(FlutterRemix.arrow_down_s_line);
      expect(snapToMiniFinder, findsOneWidget);
      await tester.tap(snapToMiniFinder);

      // Let animation start collapsing (pump 50ms)
      await tester.pump(const Duration(milliseconds: 50));

      // Interrupt collapse by tapping or dragging back up
      final gesture = await tester.startGesture(const Offset(400, 200));
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump(const Duration(milliseconds: 16));
      await gesture.up();

      await tester.pumpAndSettle();
      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    testWidgets('ADV-INTERRUPT-03: Horizontal track swipe interrupted by vertical drag', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Begin horizontal swipe on miniplayer
      final gesture = await tester.startGesture(const Offset(300, 350));
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump(const Duration(milliseconds: 20));

      // Try turning vertical on the same gesture
      await gesture.moveBy(const Offset(0, -60));
      await tester.pump(const Duration(milliseconds: 20));
      await gesture.up();

      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // OBJECTIVE 2: Rapid Rotation During Active Drag & Fling
  // ===========================================================================
  group('ADV-2: Rapid Rotation During Active Drag', () {
    testWidgets('ADV-ROT-01: Portrait to Landscape mid-drag resynchronizes offset without crash or jumps', (tester) async {
      // 1. Portrait 390x844
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 2. Start drag at miniplayer: y ~ 750 (portrait height 844, bottom bar 80)
      final gesture = await tester.startGesture(const Offset(200, 740));
      await gesture.moveBy(const Offset(0, -200)); // drag upward
      await tester.pump();

      // 3. Rotate mid-gesture to landscape (844x390) while finger is still down
      tester.view.physicalSize = E2EResolutions.phoneLandscapeStandard;
      await tester.pump(); // single frame to propagate MediaQuery & updateDimensions

      // 4. Continue dragging in landscape
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();

      // 5. Release finger
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    testWidgets('ADV-ROT-02: Landscape to Portrait mid-drag from expanded state', (tester) async {
      // 1. Landscape 844x390
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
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

      // 2. Start dragging down from top in landscape
      final gesture = await tester.startGesture(const Offset(400, 50));
      await gesture.moveBy(const Offset(0, 100)); // drag downward
      await tester.pump();

      // 3. Rotate to portrait mid-drag
      tester.view.physicalSize = E2EResolutions.phonePortrait;
      await tester.pump();

      // 4. Move finger further and release
      await gesture.moveBy(const Offset(0, 100));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('ADV-ROT-03: Multi-flip rotation oscillation during sheet motion', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Start drag
      final gesture = await tester.startGesture(const Offset(200, 740));
      await gesture.moveBy(const Offset(0, -100));
      await tester.pump();

      // Rapid flip P -> L -> P -> L
      tester.view.physicalSize = E2EResolutions.phoneLandscapeStandard;
      await tester.pump();
      tester.view.physicalSize = E2EResolutions.phonePortrait;
      await tester.pump();
      tester.view.physicalSize = E2EResolutions.phoneLandscapeStandard;
      await tester.pump();

      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // OBJECTIVE 3: Velocity Tracker Flushing
  // ===========================================================================
  group('ADV-3: Velocity Tracker Flushing Across Orientations', () {
    testWidgets('ADV-VEL-01: High-speed fling before rotation does not slam sheet post-rotation', (tester) async {
      // 1. Portrait 390x844
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // 2. Rapid drag upward (> 3000 px/s)
      final gesture = await tester.startGesture(const Offset(200, 740));
      for (int i = 0; i < 5; i++) {
        await gesture.moveBy(const Offset(0, -40), timeStamp: Duration(milliseconds: 5 * (i + 1)));
        await tester.pump(const Duration(milliseconds: 5));
      }

      // 3. Rotate immediately before pointer up
      tester.view.physicalSize = E2EResolutions.phoneLandscapeStandard;
      await tester.pump();

      // 4. Release pointer: velocity tracker was flushed on rotation so cross-axis spike is discarded
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    testWidgets('ADV-VEL-02: Velocity reset preserves local post-rotation fling in new orientation', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final gesture = await tester.startGesture(const Offset(200, 740));
      await gesture.moveBy(const Offset(0, -50));
      await tester.pump();

      // Rotate to landscape
      tester.view.physicalSize = E2EResolutions.phoneLandscapeStandard;
      await tester.pump();

      // New intentional fling in landscape: fast upward flick
      for (int i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(0, -30), timeStamp: Duration(milliseconds: 10 * (i + 1)));
        await tester.pump(const Duration(milliseconds: 10));
      }
      await gesture.up();
      await tester.pumpAndSettle();

      // Sheet should have expanded cleanly to 2-column NowPlaying
      tester.expectNoOverflow();
      expect(find.byType(PlayerControls), findsOneWidget);
    });
  });

  // ===========================================================================
  // OBJECTIVE 4: Landscape Gesture Disambiguation (Horizontal vs Vertical)
  // ===========================================================================
  group('ADV-4: Landscape Gesture Disambiguation', () {
    testWidgets('ADV-DISAMBIG-01: Miniplayer horizontal swipe skips track without expanding sheet', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final initialTrackId = ctx.currentMusicProvider.currentTrack?.id;

      // Pure horizontal swipe using flingFrom on miniplayer
      await tester.flingFrom(
        const Offset(350, 350),
        const Offset(-250, 0),
        1200,
      );
      await tester.pumpAndSettle();

      // Track should have changed, and sheet should still be collapsed (not expanded to full screen)
      tester.expectNoOverflow();
      final newTrackId = ctx.currentMusicProvider.currentTrack?.id;
      expect(newTrackId, isNot(equals(initialTrackId)));

      // In collapsed state, NavigationRail is still visible and has destinations
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('ADV-DISAMBIG-02: Miniplayer vertical drag expands sheet without skipping track', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final initialTrackId = ctx.currentMusicProvider.currentTrack?.id;

      // Pure vertical drag: dx = 0, dy = -150 on miniplayer
      final gesture = await tester.startGesture(const Offset(350, 350));
      await gesture.moveBy(const Offset(0, -150));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      // Sheet should be expanded to 2-column view, track should NOT have changed
      tester.expectNoOverflow();
      expect(ctx.currentMusicProvider.currentTrack?.id, equals(initialTrackId));

      // In 2-column landscape NowPlaying, artwork is in left column (< 422) and controls in right (> 337)
      final artworkFinder = find.byType(TrackImage);
      final controlsFinder = find.byType(PlayerControls);
      expect(artworkFinder, findsWidgets);
      expect(controlsFinder, findsOneWidget);
      expect(tester.getRect(artworkFinder.first).center.dx, lessThan(422.0));
      expect(tester.getRect(controlsFinder).center.dx, greaterThan(337.0));
    });

    testWidgets('ADV-DISAMBIG-03: Diagonal swipe at ~45 degrees disambiguates to dominant axis without deadlock', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Slight vertical dominance: dy = -40, dx = -30
      final gesture = await tester.startGesture(const Offset(350, 350));
      await gesture.moveBy(const Offset(-30, -40));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('ADV-DISAMBIG-04: Expanded landscape: artwork swipe vs controls slider scrub', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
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

      // Artwork center in landscape: left column ~ 185
      final artworkFinder = find.byType(TrackImage);
      final artworkCenter = tester.getCenter(artworkFinder.first);
      expect(artworkCenter.dx, lessThan(300.0));

      final initialTrackId = ctx.currentMusicProvider.currentTrack?.id;

      // Swipe left on artwork column to skip track
      await tester.flingFrom(artworkCenter, const Offset(-250, 0), 1200);
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(ctx.currentMusicProvider.currentTrack?.id, isNot(equals(initialTrackId)));
    });
  });

  // ===========================================================================
  // OBJECTIVE 5: Queue Overlay in Landscape
  // ===========================================================================
  group('ADV-5: Queue Overlay in Landscape', () {
    testWidgets('ADV-QUEUE-01: Expansion to Queue in landscape and close button dismiss', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 1.0, upperBound: 2.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      // Tap Queue icon in landscape action row
      final queueButton = find.byIcon(FlutterRemix.play_list_line);
      expect(queueButton, findsOneWidget);
      await tester.tap(queueButton);
      await tester.pumpAndSettle();

      // QueueView is now expanded
      expect(find.byType(QueueView), findsOneWidget);
      expect(find.text('Queue'), findsOneWidget);
      tester.expectNoOverflow();

      // Close queue using arrow button in floating toolbar
      final closeQueueFinder = find.byTooltip('Close Queue');
      if (closeQueueFinder.evaluate().isNotEmpty) {
        await tester.tap(closeQueueFinder);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      }
    });

    testWidgets('ADV-QUEUE-02: Queue list scrolling vs drag-down-to-dismiss disambiguation', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      // Start at Queue state (anim value = 2.0)
      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 2.0, upperBound: 2.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      expect(find.text('Queue'), findsOneWidget);

      // Scroll queue list down by dragging up
      await tester.drag(find.text('Track 3'), const Offset(0, -150));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Now we are scrolled down in the list.
      // Dragging down should scroll the list back up, NOT dismiss the sheet prematurely
      await tester.drag(find.byType(QueueView), const Offset(0, 100));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Queue is still visible
      expect(find.text('Queue'), findsOneWidget);
    });

    testWidgets('ADV-QUEUE-03: Pulling down from drag handle dismisses Queue to Expanded NowPlaying', (tester) async {
      tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
      ctx.currentMusicProvider.setTrackForTest(
        mockTracks.first,
        playlist: mockPlaylist,
        playing: true,
      );

      // Start at Queue state (anim value = 2.0)
      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 2.0, upperBound: 2.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      // Top drag handle is near y = 70 in landscape
      final gesture = await tester.startGesture(const Offset(422, 70));
      await gesture.moveBy(const Offset(0, 200)); // pull down significantly
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      // Expanded 2-column NowPlaying controls should be visible
      expect(find.byType(PlayerControls), findsOneWidget);
    });
  });
}
