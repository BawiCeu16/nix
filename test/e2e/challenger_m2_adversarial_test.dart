// test/e2e/challenger_m2_adversarial_test.dart
//
// Adversarial Verification Test Suite for Milestone 2 (M2_Player_Integrity).
// Authored by challenger_m2_1 (Empirical Challenger 1).
//
// Empirical Verification & Adversarial Stress Matrix:
// 1. Extreme landscape viewport dimensions & RenderFlex overflow verification
//    (1280x400, 1920x600, 2560x720, 800x320, 720x300, 640x360, 844x390, 926x428)
// 2. Safe area cutouts, asymmetric notches & virtual keyboard insets
// 3. Dynamic touch deadspace & touch responsiveness across bottom area
// 4. Miniplayer horizontal hit boundaries & NavigationRail exclusion
// 5. PlayerControls finder uniqueness contract across sheet morph lifecycle (progress 0.0 -> 2.0)
// 6. Proportional sheet rotation resynchronization at all snap points (0.0, 0.5, 1.0, 2.0)
// 7. Rapid orientation churning stress test (Portrait <-> Landscape)
// 8. 2-column landscape playback controls & action row interactivity

import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:m3e_buttons/m3e_buttons.dart';

import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix/ui/miniplayer/widgets/track_image.dart';
import 'package:nix/ui/miniplayer/widgets/top_bar.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/miniplayer/widgets/bouncing_skip_button.dart';
import 'package:nix/ui/screens/navigation_screen.dart';

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> mockTracks = E2EFixtures.createTrackList(10);
  final List<Album> mockAlbums = E2EFixtures.createAlbumList(6);
  final List<Artist> mockArtists = E2EFixtures.createArtistList(4);
  final List<Playlist> mockPlaylists = [
    E2EFixtures.createPlaylist(
      id: 'c2_p1',
      name: 'Challenger M2 Queue',
      tracks: mockTracks,
    ),
  ];

  setUp(() async {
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

  // ===========================================================================
  // GROUP 1: Extreme Landscape Resolutions & RenderFlex Overflow Hardening
  // ===========================================================================
  group('GROUP 1: Extreme Landscape Viewports & RenderFlex Overflow', () {
    const extremeResolutions = [
      Size(1280, 400), // Ultra-wide short tablet/desktop
      Size(1920, 600), // 32:10 super-wide monitor
      Size(2560, 720), // Double-wide external display
      Size(800, 320), // Ultra-short compact phone
      Size(720, 300), // Low-resolution compact phone
      Size(640, 360), // Classic 16:9 phone
      Size(844, 390), // Modern iPhone landscape
      Size(926, 428), // iPhone Pro Max landscape
      Size(800, 300), // Multi-window split screen
      Size(960, 320), // Sony Xperia 21:9 landscape
    ];

    for (final res in extremeResolutions) {
      testWidgets(
        'ADV-M2-01: Collapsed Miniplayer zero overflow at ${res.width.toInt()}x${res.height.toInt()}',
        (tester) async {
          tester.setLandscape(res);
          ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          final nowPlayingFinder = find.byType(NowPlaying);
          expect(nowPlayingFinder, findsOneWidget);

          // Verify miniplayer bottom alignment in landscape (flush with screen bottom)
          final npRect = tester.getRect(nowPlayingFinder);
          expect(npRect.bottom, closeTo(res.height, 1.0));
          expect(
            npRect.left,
            greaterThanOrEqualTo(72.0),
            reason: 'Must clear NavigationRail',
          );
          expect(npRect.right, lessThanOrEqualTo(res.width + 1.0));

          tester.expectNoOverflow();
        },
      );

      testWidgets(
        'ADV-M2-02: Expanded NowPlaying (2-Column) zero overflow at ${res.width.toInt()}x${res.height.toInt()}',
        (tester) async {
          tester.setLandscape(res);
          ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

          await tester.pumpWidget(
            wrapWithE2EProviders(
              Builder(
                builder: (context) {
                  final anim = AnimationController(vsync: tester, value: 1.0);
                  return Scaffold(
                    body: NowPlaying(
                      animation: anim,
                      bottomInset: 0.0,
                      navBarHeight: 0.0,
                      navRailWidth: 80.0,
                    ),
                  );
                },
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          // Verify single PlayerControls finder match
          expect(find.byType(PlayerControls), findsOneWidget);

          // Verify 2-column layout separation
          final artworkFinder = find.byType(TrackImage);
          final controlsFinder = find.byType(PlayerControls);
          expect(artworkFinder, findsWidgets);
          expect(controlsFinder, findsOneWidget);

          final artworkRect = tester.getRect(artworkFinder.first);
          final controlsRect = tester.getRect(controlsFinder);

          expect(
            artworkRect.center.dx,
            lessThan(res.width * 0.5),
            reason: 'Artwork must reside in left column',
          );
          expect(
            controlsRect.center.dx,
            greaterThan(res.width * 0.4),
            reason: 'Controls must reside in right column',
          );

          // Inner Artwork SizedBox verification:
          // Fills the left column Nix-style square within pane/screen bounds.
          final artworkBoxFinder = find.descendant(
            of: artworkFinder.first,
            matching: find.byType(SizedBox),
          );
          expect(artworkBoxFinder, findsWidgets);
          final innerBoxRect = tester.getRect(artworkBoxFinder.first);
          final double leftPaneMaxWidth = math.min(res.width, 1240.0) * 0.50;
          expect(
            innerBoxRect.width,
            closeTo(innerBoxRect.height, 0.5),
            reason: 'Artwork must remain a 1:1 square',
          );
          expect(
            innerBoxRect.width,
            lessThanOrEqualTo(leftPaneMaxWidth + 0.5),
            reason: 'Artwork must fit within left column',
          );
          expect(
            innerBoxRect.height,
            lessThanOrEqualTo(res.height + 0.5),
            reason: 'Artwork height must fit within viewport',
          );
          expect(
            innerBoxRect.width,
            greaterThanOrEqualTo(139.9),
            reason: 'Inner artwork width must remain >= 140',
          );

          tester.expectNoOverflow();
        },
      );

      testWidgets(
        'ADV-M2-03: Queue View zero overflow at ${res.width.toInt()}x${res.height.toInt()}',
        (tester) async {
          tester.setLandscape(res);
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
                    body: NowPlaying(
                      animation: anim,
                      bottomInset: 0.0,
                      navBarHeight: 0.0,
                      navRailWidth: 80.0,
                    ),
                  );
                },
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(QueueView), findsWidgets);
          tester.expectNoOverflow();
        },
      );
    }

    testWidgets(
      'ADV-M2-04: Expanded NowPlaying with notch and bottom safe area insets',
      (tester) async {
        tester.setLandscape(
          E2EResolutions.phoneLandscapeStandard,
          InsetProfiles.iPhoneLandscape, // left: 48, right: 48, bottom: 21
        );
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(
                    animation: anim,
                    bottomInset: 21.0,
                    navBarHeight: 0.0,
                    navRailWidth: 80.0,
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PlayerControls), findsOneWidget);
        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // GROUP 2: Dynamic DeadSpace & Touch Responsiveness Bounds
  // ===========================================================================
  group('GROUP 2: Dynamic DeadSpace & Touch Bounds Arbitration', () {
    test('ADV-M2-05: NowPlayingPhysics.getDeadSpace calculation oracle', () {
      // Portrait cases (navBarHeight > 0 reserves bottom bar)
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 80.0, bottomInset: 0.0),
        equals(80.0),
      );
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 80.0, bottomInset: 20.0),
        equals(100.0),
      );
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 80.0, bottomInset: 34.0),
        equals(114.0),
      );

      // Landscape cases (navBarHeight == 0 reserves only bottomInset or 0.0)
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 0.0, bottomInset: 0.0),
        equals(0.0),
      );
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 0.0, bottomInset: 21.0),
        equals(21.0),
      );
      expect(
        NowPlayingPhysics.getDeadSpace(navBarHeight: 0.0, bottomInset: 24.0),
        equals(24.0),
      );
    });

    testWidgets(
      'ADV-M2-06: Tap in bottom 100px of landscape screen activates expansion',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Find the NowPlaying widget
        final np = find.byType(NowPlaying);
        expect(np, findsOneWidget);

        // In landscape 844x390, bottom 100px is y in [290, 390].
        // In portrait, this would be deadSpace. In landscape, it must NOT be ignored.
        // Tap at x: 400 (middle), y: 350 (well inside the 74px miniplayer height).
        await tester.tapAt(const Offset(400, 350));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Verify that tapping expanded NowPlaying (artwork is now large / 2-column)
        final artworkFinder = find.byType(TrackImage);
        expect(artworkFinder, findsWidgets);
        final artworkRect = tester.getRect(artworkFinder.first);
        // In expanded state, artwork height is clamped between 140 and 240, far larger than miniplayer (48px)
        expect(artworkRect.height, greaterThan(100.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-07: Upward drag from bottom region lifts miniplayer sheet',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Start drag at y = 355 (bottom 35px of screen) and drag up by 150px
        final gesture = await tester.startGesture(const Offset(400, 355));
        await tester.pump(const Duration(milliseconds: 20));
        await gesture.moveBy(const Offset(0, -150));
        await tester.pump();

        // Now release and settle
        await gesture.up();
        await tester.pumpAndSettle();

        // Sheet should now be expanded
        final artworkFinder = find.byType(TrackImage);
        expect(artworkFinder, findsWidgets);
        final artworkRect = tester.getRect(artworkFinder.first);
        expect(artworkRect.height, greaterThan(100.0));
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-08: Miniplayer hit boundaries respect NavigationRail left clearance',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Tap on NavigationRail destination at x = 40, y = 350 (should NOT hit miniplayer)
        // Tapping rail icon or rail background
        await tester.tapAt(const Offset(40, 200));
        await tester.pumpAndSettle();

        // Miniplayer should still be collapsed (TopBar is unmounted when progress == 0.0)
        expect(
          find.byType(TopBar),
          findsNothing,
          reason: 'Miniplayer must remain collapsed',
        );
        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // GROUP 3: PlayerControls Finder Uniqueness Contract
  // ===========================================================================
  group('GROUP 3: PlayerControls Finder Uniqueness Contract', () {
    const progressSnapshots = [0.0, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0];

    for (final progress in progressSnapshots) {
      testWidgets(
        'ADV-M2-09: Exactly one PlayerControls widget at landscape progress $progress',
        (tester) async {
          tester.setLandscape(const Size(844, 390));
          ctx.currentMusicProvider.setTrackForTest(
            mockTracks.first,
            playlist: mockPlaylists.first,
          );

          await tester.pumpWidget(
            wrapWithE2EProviders(
              Builder(
                builder: (context) {
                  final anim = AnimationController(
                    vsync: tester,
                    value: progress,
                  );
                  return Scaffold(
                    body: NowPlaying(
                      animation: anim,
                      bottomInset: 0.0,
                      navBarHeight: 0.0,
                      navRailWidth: 80.0,
                    ),
                  );
                },
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          // Authoritative invariant: exactly one PlayerControls widget in tree
          expect(
            find.byType(PlayerControls),
            findsOneWidget,
            reason:
                'PlayerControls must be unique across all sheet progress states to prevent duplicate key/provider bugs',
          );
          tester.expectNoOverflow();
        },
      );

      testWidgets(
        'ADV-M2-10: Exactly one PlayerControls widget at portrait progress $progress',
        (tester) async {
          tester.setPortrait(const Size(390, 844));
          ctx.currentMusicProvider.setTrackForTest(
            mockTracks.first,
            playlist: mockPlaylists.first,
          );

          await tester.pumpWidget(
            wrapWithE2EProviders(
              Builder(
                builder: (context) {
                  final anim = AnimationController(
                    vsync: tester,
                    value: progress,
                  );
                  return Scaffold(
                    body: NowPlaying(
                      animation: anim,
                      bottomInset: 0.0,
                      navBarHeight: 80.0,
                      navRailWidth: 0.0,
                    ),
                  );
                },
              ),
              ctx,
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(PlayerControls), findsOneWidget);
          tester.expectNoOverflow();
        },
      );
    }
  });

  // ===========================================================================
  // GROUP 4: Sheet Rotation Resynchronization & Dynamic Scaling
  // ===========================================================================
  group('GROUP 4: Sheet Rotation Resynchronization Across Orientations', () {
    testWidgets(
      'ADV-M2-11: Rotation Portrait -> Landscape with sheet collapsed (progress 0.0)',
      (tester) async {
        tester.setPortrait(const Size(390, 844));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Check initial portrait miniplayer position (docked above 80px navBar)
        final npInit = tester.getRect(find.byType(NowPlaying));
        expect(npInit.bottom, closeTo(844.0, 1.0));

        // Rotate to landscape
        await tester.rotateToLandscape(const Size(844, 390));

        // In landscape, miniplayer is flush at bottom: 390.0
        final npLand = tester.getRect(find.byType(NowPlaying));
        expect(npLand.bottom, closeTo(390.0, 1.0));
        expect(npLand.left, greaterThanOrEqualTo(72.0));

        // Rotate back to portrait
        await tester.rotateToPortrait(const Size(390, 844));
        final npPort2 = tester.getRect(find.byType(NowPlaying));
        expect(npPort2.bottom, closeTo(844.0, 1.0));

        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-12: Rotation Portrait -> Landscape with sheet fully expanded (progress 1.0)',
      (tester) async {
        tester.setPortrait(const Size(390, 844));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        late AnimationController animCtrl;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                animCtrl = AnimationController(vsync: tester, value: 1.0);
                final isLand =
                    MediaQuery.sizeOf(context).width >
                    MediaQuery.sizeOf(context).height;
                return Scaffold(
                  body: NowPlaying(
                    animation: animCtrl,
                    bottomInset: 0.0,
                    navBarHeight: isLand ? 0.0 : 80.0,
                    navRailWidth: isLand ? 80.0 : 0.0,
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        // Portrait: single column expanded
        expect(find.byType(PlayerControls), findsOneWidget);

        // Rotate to landscape
        await tester.rotateToLandscape(const Size(844, 390));

        // Landscape: 2-column layout active
        expect(find.byType(PlayerControls), findsOneWidget);
        final artworkRect = tester.getRect(find.byType(TrackImage).first);
        final controlsRect = tester.getRect(find.byType(PlayerControls));
        expect(artworkRect.center.dx, lessThan(844 * 0.5));
        expect(controlsRect.center.dx, greaterThan(844 * 0.4));

        // Rotate back to portrait
        await tester.rotateToPortrait(const Size(390, 844));
        expect(find.byType(PlayerControls), findsOneWidget);

        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-13: Rotation Portrait -> Landscape with sheet in queue (progress 2.0)',
      (tester) async {
        tester.setPortrait(const Size(390, 844));
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylists.first,
        );

        late AnimationController animCtrl;
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                animCtrl = AnimationController(vsync: tester, value: 2.0);
                final isLand =
                    MediaQuery.sizeOf(context).width >
                    MediaQuery.sizeOf(context).height;
                return Scaffold(
                  body: NowPlaying(
                    animation: animCtrl,
                    bottomInset: 0.0,
                    navBarHeight: isLand ? 0.0 : 80.0,
                    navRailWidth: isLand ? 80.0 : 0.0,
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(QueueView), findsWidgets);

        // Rotate to landscape
        await tester.rotateToLandscape(const Size(844, 390));
        expect(find.byType(QueueView), findsWidgets);

        // Rotate back to portrait
        await tester.rotateToPortrait(const Size(390, 844));
        expect(find.byType(QueueView), findsWidgets);

        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-14: Rapid alternating rotation flip-flop stress test (6 cycles)',
      (tester) async {
        tester.setPortrait(const Size(390, 844));
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        for (int i = 0; i < 6; i++) {
          if (i % 2 == 0) {
            await tester.rotateToLandscape(const Size(844, 390));
          } else {
            await tester.rotateToPortrait(const Size(390, 844));
          }
          tester.expectNoOverflow();
        }

        // After 6 cycles, ensure miniplayer still responds to tap
        await tester.tapAt(const Offset(200, 750));
        await tester.pump();
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
      },
    );
  });

  // ===========================================================================
  // GROUP 5: 2-Column Controls & Interactivity in Landscape
  // ===========================================================================
  group('GROUP 5: 2-Column Controls & Interactivity in Landscape', () {
    testWidgets('ADV-M2-15: Play/Pause toggle in 2-column landscape layout', (
      tester,
    ) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first, playing: true);

      await tester.pumpWidget(
        wrapWithE2EProviders(
          Builder(
            builder: (context) {
              final anim = AnimationController(vsync: tester, value: 1.0);
              return Scaffold(
                body: NowPlaying(
                  animation: anim,
                  bottomInset: 0.0,
                  navBarHeight: 0.0,
                  navRailWidth: 80.0,
                ),
              );
            },
          ),
          ctx,
        ),
      );
      await tester.pumpAndSettle();

      // Find FAB inside PlayerControls
      final fabFinder = find.byType(FloatingActionButton);
      expect(fabFinder, findsOneWidget);

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(ctx.currentMusicProvider.isPlaying, isFalse);

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(ctx.currentMusicProvider.isPlaying, isTrue);
      tester.expectNoOverflow();
    });

    testWidgets(
      'ADV-M2-16: BouncingSkipButton Next & Previous in 2-column landscape layout',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks[1],
          playlist: mockPlaylists.first,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            Builder(
              builder: (context) {
                final anim = AnimationController(vsync: tester, value: 1.0);
                return Scaffold(
                  body: NowPlaying(
                    animation: anim,
                    bottomInset: 0.0,
                    navBarHeight: 0.0,
                    navRailWidth: 80.0,
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        // Verify BouncingSkipButton widgets
        final skipButtons = find.byType(BouncingSkipButton);
        expect(skipButtons, findsNWidgets(2));

        // Tap Next button (second button)
        await tester.tap(skipButtons.last);
        await tester.pump();
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Tap Previous button (first button)
        await tester.tap(skipButtons.first);
        await tester.pump();
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-17: Action row (Shuffle, Favorite, Repeat) in 2-column landscape layout',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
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
                  body: NowPlaying(
                    animation: anim,
                    bottomInset: 0.0,
                    navBarHeight: 0.0,
                    navRailWidth: 80.0,
                  ),
                );
              },
            ),
            ctx,
          ),
        );
        await tester.pumpAndSettle();

        final toggleGroupFinder = find.byType(M3EToggleButtonGroup);
        expect(toggleGroupFinder, findsOneWidget);

        // Verify Shuffle button
        final shuffleIcon = find.byIcon(FlutterRemix.shuffle_line);
        expect(shuffleIcon, findsWidgets);
        await tester.tap(shuffleIcon.first);
        await tester.pumpAndSettle();

        expect(ctx.currentMusicProvider.isShuffleEnabled, isTrue);

        // Verify Repeat button
        final repeatIcon = find.byIcon(FlutterRemix.repeat_2_line);
        expect(repeatIcon, findsWidgets);
        await tester.tap(repeatIcon.first);
        await tester.pumpAndSettle();

        expect(ctx.currentMusicProvider.isRepeatEnabled, isTrue);
        tester.expectNoOverflow();
      },
    );

    testWidgets(
      'ADV-M2-18: TopBar snap-to-mini and queue button navigation in landscape',
      (tester) async {
        tester.setLandscape(const Size(844, 390));
        ctx.currentMusicProvider.setTrackForTest(
          mockTracks.first,
          playlist: mockPlaylists.first,
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(const NavigationScreen(), ctx),
        );
        await tester.pumpAndSettle();

        // Open NowPlaying by tapping miniplayer
        await tester.tapAt(const Offset(400, 350));
        await tester.pump();
        await tester.pumpAndSettle();

        // Verify expanded landscape view
        expect(find.byType(TopBar), findsOneWidget);

        // Tap Queue button in landscape action row
        final queueButton = find.byIcon(FlutterRemix.play_list_line);
        expect(queueButton, findsOneWidget);
        await tester.tap(queueButton);
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(QueueView), findsWidgets);

        // Drag downward from top area to collapse queue back to expanded player
        await tester.dragFrom(const Offset(400, 70), const Offset(0, 250));
        await tester.pump();
        await tester.pumpAndSettle();

        // In expanded view, tap arrow down in TopBar to collapse back to miniplayer
        final snapMiniButton = find.byIcon(FlutterRemix.arrow_down_s_line);
        expect(snapMiniButton, findsWidgets);
        await tester.tap(snapMiniButton.first);
        await tester.pump();
        await tester.pumpAndSettle();

        // Verify collapsed miniplayer (TopBar unmounted when progress == 0.0)
        expect(
          find.byType(TopBar),
          findsNothing,
          reason: 'Miniplayer must collapse back to progress 0.0',
        );

        tester.expectNoOverflow();
      },
    );
  });
}
