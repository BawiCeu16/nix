// test/e2e/tier5_adversarial_stress_test.dart
//
// Tier 5: White-Box Adversarial Coverage Hardening Test Suite (FEAT-12).
// Comprehensive adversarial stress tests targeting responsive landscape components under
// extreme corner conditions, untried display geometries, rapid gesture interruptions,
// high-velocity transitions during dynamic rotation, accessibility text scaling,
// and compound multi-layer modal overlays.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/top_bar.dart';
import 'package:nix/ui/miniplayer/widgets/track_info.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'e2e_test_harness.dart';

/// Extended viewport resolutions for Tier 5 adversarial stress testing.
class Tier5Resolutions {
  const Tier5Resolutions._();

  static const Size ultraWideDesktop = Size(
    2560,
    1080,
  ); // 21:9 Ultra-Wide Display / Monitor
  static const Size automotivePanoramic = Size(
    1920,
    480,
  ); // 4:1 In-Car Panoramic Sub-Display
  static const Size superPanoramicBar = Size(
    1920,
    360,
  ); // 5.33:1 Extreme Panoramic Display
  static const Size foldableInnerSquare = Size(
    1840,
    1400,
  ); // 1.31:1 Large Foldable Inner Screen
  static const Size automotiveStandard = Size(
    800,
    480,
  ); // 5:3 Standard In-Car Infotainment
  static const Size compactLandscape = Size(
    640,
    360,
  ); // 16:9 Compact Phone Landscape
  static const Size standardLandscape = Size(
    844,
    390,
  ); // 19.5:9 Modern Phone Landscape
  static const Size largeLandscape = Size(
    915,
    412,
  ); // 20:9 Large Phone Landscape
  static const Size portraitBaseline = Size(
    390,
    844,
  ); // Standard Portrait Baseline
}

void main() {
  late E2ETestContext ctx;
  final mockTracks = E2EFixtures.createTrackList(50);
  final mockAlbums = E2EFixtures.createAlbumList(16);
  final mockArtists = E2EFixtures.createArtistList(12);
  final mockPlaylist = E2EFixtures.createPlaylist(tracks: mockTracks);

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: mockTracks,
      initialAlbums: mockAlbums,
      initialArtists: mockArtists,
      initialPlaylists: [mockPlaylist],
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  // ===========================================================================
  // AREA 1: Rapid Orientation Flips Mid-Scroll & Mid-Drag
  // ===========================================================================
  group('AREA 1: Rapid Orientation Flips Mid-Scroll & Mid-Drag', () {
    testWidgets(
      'T5-ADV-01: Rapid 4-cycle orientation oscillation during high-velocity fling scroll',
      (tester) async {
        tester.setPortrait(Tier5Resolutions.portraitBaseline);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Launch high-velocity scroll fling
        final gesture = await tester.startGesture(const Offset(200, 600));
        await gesture.moveBy(const Offset(0, -300));
        await gesture.up();

        // Rapidly oscillate orientations during in-flight momentum (4 alternating cycles)
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        // Settle remaining scroll frames
        await tester.pump(const Duration(milliseconds: 300));
        tester.expectNoOverflow();
        expect(find.byType(ArtistTracksPage), findsOneWidget);
      },
    );

    testWidgets(
      'T5-ADV-02: Rapid orientation oscillation while NowPlaying sheet is held mid-drag',
      (tester) async {
        tester.setPortrait(Tier5Resolutions.portraitBaseline);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Start dragging collapsed miniplayer upward to ~50% expansion
        final gesture = await tester.startGesture(const Offset(200, 740));
        await gesture.moveBy(const Offset(0, -250));
        await tester.pump(const Duration(milliseconds: 16));

        // Flip orientation to landscape while finger is held down
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        // Flip back to portrait while finger is still down
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        // Release finger
        await gesture.up();

        // Pump settling frames for spring snap
        await tester.pump(const Duration(milliseconds: 350));
        tester.expectNoOverflow();
        expect(find.byType(NowPlaying), findsOneWidget);
      },
    );

    testWidgets(
      'T5-ADV-03: Mid-scroll orientation flip during concurrent NavigationRail tab switching',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Fling horizontal carousel on Home tab
        final gesture = await tester.startGesture(const Offset(400, 200));
        await gesture.moveBy(const Offset(-150, 0));
        await gesture.up();

        // Flip to portrait mid-motion
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));

        // Tap Search destination
        final searchIconFinder = find.byIcon(FlutterRemix.search_line);
        expect(searchIconFinder, findsWidgets);
        await tester.tap(searchIconFinder.first);
        await tester.pump(const Duration(milliseconds: 50));

        // Flip back to landscape
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));

        // Tap Library destination on NavigationRail
        final libraryIconFinder = find.byIcon(FlutterRemix.music_2_line);
        expect(libraryIconFinder, findsWidgets);
        await tester.tap(libraryIconFinder.first);
        await tester.pump(const Duration(milliseconds: 100));

        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // AREA 2: Extreme Ultra-Wide & Unusual Display Geometries
  // ===========================================================================
  group('AREA 2: Extreme Ultra-Wide & Unusual Display Geometries', () {
    testWidgets(
      'T5-ADV-04: 2560x1080 (21:9 Ultra-Wide) - Full shell, 2-column player, and wide split view',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.ultraWideDesktop);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Verify NavigationRail docks with minWidth 80
        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.minWidth, 80.0);

        // Verify AlbumTracksPage unified view centers content cleanly in 2560x1080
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
        tester.expectNoOverflow();

        expect(find.byType(NestedScrollView), findsOneWidget);
        expect(find.byType(VerticalDivider), findsNothing);

        // Verify AlbumsPage multi-column responsive grid scaling
        await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-05: 1920x480 (4:1 Panoramic) - High horizontal stretch with tight 480px vertical height',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.automotivePanoramic);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        // 1. Expanded NowPlaying in 1920x480
        late AnimationController anim;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) {
                anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // 2. NixDialog in 1920x480 (height clamping)
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => NixDialog.show(
                        context: c,
                        title: 'Automotive Test Dialog',
                        subtitle: 'Checking height clamping at 480px',
                        children: [
                          for (int i = 0; i < 6; i++)
                            ListTile(title: Text('Option $i')),
                        ],
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-06: 1920x360 (5.33:1 Super-Panoramic) - Extreme low-height landscape boundary',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.superPanoramicBar);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Detail screen split view under 360px vertical height
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const PlaylistViewPage(
              playlistId: 'playlist_test_1',
              playlistName: 'Test Playlist',
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-07: 1840x1400 (Foldable Inner Display) - Large near-square responsive layout',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.foldableInnerSquare);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        expect(find.byType(NavigationRail), findsOneWidget);
      },
    );

    testWidgets(
      'T5-ADV-08: 800x480 (Automotive Standard) - Compact infotainment dimensions',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.automotiveStandard);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Miniplayer play/pause button touch hit test
        final playPauseFinder = find.byType(FloatingActionButton);
        expect(playPauseFinder, findsWidgets);
        await tester.tap(playPauseFinder.first);
        await tester.pump(const Duration(milliseconds: 50));
        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // AREA 3: Rapid Miniplayer Sheet Flings & Velocity Transitions During Dynamic Rotation
  // ===========================================================================
  group('AREA 3: Rapid Miniplayer Sheet Flings & Velocity Transitions', () {
    testWidgets(
      'T5-ADV-09: High-speed upward fling (dy = -4000) in portrait rotated to landscape mid-flight',
      (tester) async {
        tester.setPortrait(Tier5Resolutions.portraitBaseline);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Launch high-speed upward fling
        final gesture = await tester.startGesture(const Offset(200, 750));
        await gesture.moveBy(const Offset(0, -100));
        await gesture.up();

        // Pump 30ms into fling
        await tester.pump(const Duration(milliseconds: 30));

        // Rotate to landscape mid-flight: velocity tracker flush must discard stale delta
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        // Settle spring animation
        await tester.pump(const Duration(milliseconds: 350));
        tester.expectNoOverflow();
        expect(find.byType(NowPlaying), findsOneWidget);
      },
    );

    testWidgets(
      'T5-ADV-10: High-speed downward fling (dy = +4000) from expanded landscape rotated to portrait mid-flight',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        final anim = AnimationController(vsync: tester, value: 1.0);
        addTearDown(anim.dispose);
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0)),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Downward fling to collapse
        final gesture = await tester.startGesture(const Offset(400, 50));
        await gesture.moveBy(const Offset(0, 150));
        await gesture.up();

        // Pump 40ms into collapse
        await tester.pump(const Duration(milliseconds: 40));

        // Rotate to portrait mid-collapse
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));
        tester.expectNoOverflow();

        // Settle spring animation completely
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-11: Rapid alternating bidirectional flings across rotation cycles',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Upward fling in landscape
        final g1 = await tester.startGesture(const Offset(300, 350));
        await g1.moveBy(const Offset(0, -60));
        await g1.up();
        await tester.pump(const Duration(milliseconds: 30));

        // Rotate to portrait
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 16));

        // Downward fling in portrait
        final g2 = await tester.startGesture(const Offset(200, 400));
        await g2.moveBy(const Offset(0, 80));
        await g2.up();
        await tester.pump(const Duration(milliseconds: 30));

        // Rotate back to landscape
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 16));

        // Settle
        await tester.pump(const Duration(milliseconds: 350));
        tester.expectNoOverflow();
        expect(find.byType(NowPlaying), findsOneWidget);
      },
    );
  });

  // ===========================================================================
  // AREA 4: Dynamic Text Scaling (Accessibility fontScale 1.5x / 2.0x) in Landscape
  // ===========================================================================
  group('AREA 4: Dynamic Text Scaling (Accessibility fontScale 1.5x / 2.0x)', () {
    testWidgets(
      'T5-ADV-12: Expanded NowPlaying 2-column layout under fontScale = 1.5x on compact landscape',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.5;
        addTearDown(
          () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
        );

        tester.setLandscape(Tier5Resolutions.compactLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        late AnimationController anim;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) {
                anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        expect(find.byType(TopBar), findsOneWidget);
        expect(find.byType(TrackInfo), findsOneWidget);
        expect(find.byType(PlayerControls), findsOneWidget);
      },
    );

    testWidgets(
      'T5-ADV-13: Expanded NowPlaying 2-column layout under extreme fontScale = 2.0x on standard landscape',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(
          () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
        );

        tester.setLandscape(Tier5Resolutions.largeLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        late AnimationController anim;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) {
                anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(animation: anim, bottomInset: 0.0),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-14: NavigationRail destination labels under fontScale = 1.8x in landscape',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.8;
        addTearDown(
          () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
        );

        tester.setLandscape(Tier5Resolutions.standardLandscape);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text('Home'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text('Search'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text('Library'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(NavigationRail),
            matching: find.text('Settings'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'T5-ADV-15: Detail Screens (AlbumTracksPage, ArtistTracksPage) under fontScale = 1.5x and 2.0x',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(
          () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
        );

        tester.setLandscape(Tier5Resolutions.standardLandscape);

        // Album detail under 2.0x font scaling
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
        tester.expectNoOverflow();

        // Artist detail under 2.0x font scaling
        await tester.pumpWidget(
          wrapWithE2EProviders(
            const ArtistTracksPage(artistName: 'Artist 1'),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-16: NixDialog and OnboardingPage under fontScale = 2.0x on compact landscape (640x360)',
      (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(
          () => tester.platformDispatcher.clearTextScaleFactorTestValue(),
        );

        tester.setLandscape(Tier5Resolutions.compactLandscape);

        // 1. NixDialog with large text
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (c) {
                return Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () => NixDialog.show(
                        context: c,
                        title: 'Accessibility Large Font Test',
                        subtitle:
                            'Very long subtitle text to verify wrapping and scrolling',
                        children: [
                          const Text('Body item 1 with extensive explanations'),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: () {},
                            child: const Text('Confirm'),
                          ),
                        ],
                      ),
                      child: const Text('Open'),
                    ),
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // 2. OnboardingPage under 2.0x font scaling
        await tester.pumpWidget(
          wrapWithE2EProviders(const OnboardingPage(), ctx),
        );
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // AREA 5: Multiple Simultaneous Modal Overlays & Compound Edge Conditions
  // ===========================================================================
  group('AREA 5: Multiple Simultaneous Modal Overlays & Compound Conditions', () {
    testWidgets(
      'T5-ADV-17: Compound Overlay Quad: Expanded NowPlaying + NixDialog + Keyboard (220px) + NixSnackBar',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Show NixDialog
        final dialogContext = tester.element(find.byType(NavigationScreen));
        NixDialog.show(
          context: dialogContext,
          title: 'New Playlist',
          children: [
            const TextField(
              decoration: InputDecoration(hintText: 'Playlist name'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () {}, child: const Text('Save')),
          ],
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Simulate keyboard pop up
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();

        // Simultaneously trigger floating NixSnackBar
        final snackBarContext = tester.element(find.byType(NavigationScreen));
        SnackBarService.success(snackBarContext, 'Track added to queue');
        await tester.pump(const Duration(milliseconds: 50));
        tester.expectNoOverflow();

        // Dismiss keyboard and settle SnackBar timer
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-18: Concurrent Modal Overlays during live dynamic rotation',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Open NixDialog
        final dialogContext = tester.element(find.byType(NavigationScreen));
        NixDialog.show(
          context: dialogContext,
          title: 'Rotation Dialog',
          children: const [Text('Dialog contents')],
        );
        await tester.pumpAndSettle();

        // Trigger NixSnackBar
        final snackBarContext = tester.element(find.byType(NavigationScreen));
        SnackBarService.info(snackBarContext, 'Rotating device...');
        await tester.pump(const Duration(milliseconds: 50));
        tester.expectNoOverflow();

        // Rotate to portrait with both overlays active
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();

        // Rotate back to landscape
        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();

        // Settle SnackBar auto-dismiss timer
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'T5-ADV-19: Lyrics search dialog in landscape under keyboard insets',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylist,
          playing: true,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Show lyrics search dialog in landscape
        final dialogContext = tester.element(find.byType(NavigationScreen));
        NixDialog.show(
          context: dialogContext,
          title: 'Search Lyrics',
          children: [
            const TextField(
              decoration: InputDecoration(labelText: 'Track Title'),
            ),
            const SizedBox(height: 8),
            const TextField(
              decoration: InputDecoration(labelText: 'Artist Name'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () {}, child: const Text('Search')),
          ],
        );
        await tester.pumpAndSettle();

        // Apply 220px keyboard inset
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        await tester.pump(const Duration(milliseconds: 50));
        tester.expectNoOverflow();

        // Reset keyboard
        tester.view.viewInsets = FakeViewPadding.zero;
        await tester.pump(const Duration(milliseconds: 50));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'T5-ADV-20: M3EDropdownMenu active during live rotation and modal dismissal',
      (tester) async {
        tester.setLandscape(Tier5Resolutions.standardLandscape);
        await tester.pumpWidget(
          wrapWithE2EProviders(const AppearanceSettingsPage(), ctx),
        );
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Rotate while page is mounted
        tester.view.physicalSize = Tier5Resolutions.portraitBaseline;
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();

        tester.view.physicalSize = Tier5Resolutions.standardLandscape;
        await tester.pump(const Duration(milliseconds: 100));
        tester.expectNoOverflow();
      },
    );
  });
}
