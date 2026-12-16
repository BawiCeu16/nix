// test/e2e/challenger_m1_adversarial_test.dart
//
// Adversarial Verification Test Suite for Milestone 1 (M1_Navigation_Shell).
// Authored by challenger_m1_2_gen1.
//
// Empirical verification of:
// 1. NavigationRail clearance and NowPlaying left offset (>= 72px)
// 2. NavigationRail translation offscreen during NowPlaying sheet expansion
// 3. NavigationScreen and NavigationScreenController unmount / deactivation safety
// 4. RenderFlex overflow resilience across boundary dimensions:
//    640x360, 844x390, 915x412, 1280x800, 960x320, 800x300, 599x800, 600x600.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/controllers/navigation_controller.dart';
import 'e2e_test_harness.dart';

void main() {
  late E2ETestContext ctx;
  final mockTracks = E2EFixtures.createTrackList(10);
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
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('CHALLENGE 1: NowPlaying Left Offset & Rail Clearance in Landscape', () {
    const landscapeResolutions = [
      Size(640, 360), // Compact 16:9
      Size(844, 390), // Modern iPhone
      Size(915, 412), // Standard Android
      Size(1280, 800), // Tablet
      Size(960, 320), // Ultra-Short / Wide
      Size(800, 300), // Split-screen
    ];

    for (final res in landscapeResolutions) {
      testWidgets('NowPlaying left offset >= 72px at ${res.width.toInt()}x${res.height.toInt()}', (tester) async {
        tester.setLandscape(res);
        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        await tester.pumpAndSettle();

        // 1. Verify NavigationRail is rendered
        final railFinder = find.byType(NavigationRail);
        expect(railFinder, findsOneWidget, reason: 'NavigationRail must be present in landscape');
        final railRect = tester.getRect(railFinder);
        expect(railRect.width, greaterThanOrEqualTo(72.0), reason: 'Rail width must be at least 72px');

        // 2. Verify NowPlaying is rendered and does not occlude the rail
        final nowPlayingFinder = find.byType(NowPlaying);
        expect(nowPlayingFinder, findsOneWidget, reason: 'NowPlaying must be rendered when track is active');
        final npRect = tester.getRect(nowPlayingFinder);

        expect(npRect.left, greaterThanOrEqualTo(72.0),
            reason: 'NowPlaying left edge (${npRect.left}) must clear NavigationRail width (>= 72px)');
        expect(npRect.left, greaterThanOrEqualTo(railRect.right - 0.5),
            reason: 'NowPlaying left edge must be at or to the right of NavigationRail right edge');

        // 3. Miniplayer must be docked at bottom
        expect(npRect.bottom, closeTo(res.height, 1.0),
            reason: 'Miniplayer must sit flush at screen bottom in landscape');

        tester.expectNoOverflow();
      });
    }

    testWidgets('Asymmetrical leading notch (59px) shifts rail and NowPlaying proportionally', (tester) async {
      tester.setLandscape(
        const Size(844, 390),
        const FakeViewPadding(left: 59, bottom: 21),
      );
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final railFinder = find.byType(NavigationRail);
      expect(railFinder, findsOneWidget);
      final railRect = tester.getRect(railFinder);
      expect(railRect.left, greaterThanOrEqualTo(59.0),
          reason: 'NavigationRail must clear the 59px left notch cutout');

      final nowPlayingFinder = find.byType(NowPlaying);
      final npRect = tester.getRect(nowPlayingFinder);
      expect(npRect.left, greaterThanOrEqualTo(railRect.right - 0.5),
          reason: 'NowPlaying must clear both the notch and the NavigationRail');

      tester.expectNoOverflow();
    });

    testWidgets('Absence of track collapses Miniplayer smoothly without rail interference', (tester) async {
      tester.setLandscape(const Size(844, 390));
      // No active track initially
      ctx.currentMusicProvider.setTrackForTest(null);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationRail), findsOneWidget);
      // Miniplayer should not be visible when currentTrack == null
      expect(find.byType(NowPlaying), findsNothing);

      // Now introduce a track dynamically
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);
      await tester.pumpAndSettle();

      expect(find.byType(NowPlaying), findsOneWidget);
      final npRect = tester.getRect(find.byType(NowPlaying));
      expect(npRect.left, greaterThanOrEqualTo(72.0));

      tester.expectNoOverflow();
    });
  });

  group('CHALLENGE 2: NowPlaying Sheet Expansion & Rail Translation', () {
    testWidgets('NavigationRail translates offscreen proportionally as NowPlaying sheet expands', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final railFinder = find.byType(NavigationRail);
      expect(railFinder, findsOneWidget);

      final initialTopLeft = tester.getTopLeft(railFinder);
      expect(initialTopLeft.dx, closeTo(0.0, 0.1), reason: 'Rail initial visual offset should be 0');

      // Access the AnimationController driving NowPlaying and NavigationRail
      final NowPlaying nowPlaying = tester.widget(find.byType(NowPlaying));
      final AnimationController anim = nowPlaying.animation;

      // At value = 0.0: rail at 0
      expect(anim.value, closeTo(0.0, 0.01));
      expect(tester.getTopLeft(railFinder).dx, closeTo(0.0, 0.1));

      // At value = 0.5: rail translated by -40px
      anim.value = 0.5;
      await tester.pump();
      expect(tester.getTopLeft(railFinder).dx, closeTo(-40.0, 0.1),
          reason: 'Rail must translate by -40px at halfway expansion (progress = 0.5)');

      // At value = 1.0: rail fully translated offscreen by -80px
      anim.value = 1.0;
      await tester.pump();
      expect(tester.getTopLeft(railFinder).dx, closeTo(-80.0, 0.1),
          reason: 'Rail must be translated completely offscreen (-80px) at full sheet expansion (progress = 1.0)');

      // Returning to 0.0 restores rail
      anim.value = 0.0;
      await tester.pump();
      expect(tester.getTopLeft(railFinder).dx, closeTo(0.0, 0.1),
          reason: 'Rail must return to original position when sheet collapses');

      tester.expectNoOverflow();
    });

    testWidgets('Continuous animation sweeps translate rail smoothly without layout exceptions', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final NowPlaying nowPlaying = tester.widget(find.byType(NowPlaying));
      final AnimationController anim = nowPlaying.animation;

      // Animate to expanded state (1.0) smoothly over multiple frames
      anim.animateTo(1.0, duration: const Duration(milliseconds: 300));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final currentDx = tester.getTopLeft(find.byType(NavigationRail)).dx;
        expect(currentDx, lessThanOrEqualTo(0.0));
      }
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(NavigationRail)).dx, closeTo(-80.0, 0.1));

      // Animate back to collapsed state (0.0) smoothly
      anim.animateTo(0.0, duration: const Duration(milliseconds: 300));
      for (int i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final currentDx = tester.getTopLeft(find.byType(NavigationRail)).dx;
        expect(currentDx, lessThanOrEqualTo(0.1));
      }
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byType(NavigationRail)).dx, closeTo(0.0, 0.1));

      // Test extreme bounds: Queue view (value = 2.0) translates rail further offscreen
      anim.value = 2.0;
      await tester.pump();
      expect(tester.getTopLeft(find.byType(NavigationRail)).dx, closeTo(-160.0, 0.1),
          reason: 'At queue view (progress 2.0), rail is translated further offscreen (-160px)');

      tester.expectNoOverflow();
    });
  });

  group('CHALLENGE 3: Unmounting NavigationScreen Lifecycle & Deactivation Safety', () {
    testWidgets('Unmount NavigationScreen while collapsed causes zero FlutterError', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Unmount by replacing with empty Container
      await tester.pumpWidget(wrapWithE2EProviders(const SizedBox(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationScreen), findsNothing);
      tester.expectNoOverflow();
    });

    testWidgets('Unmount NavigationScreen midway through sheet expansion animation', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final NowPlaying nowPlaying = tester.widget(find.byType(NowPlaying));
      nowPlaying.animation.forward();
      await tester.pump(const Duration(milliseconds: 100));

      // Unmount mid-animation
      await tester.pumpWidget(wrapWithE2EProviders(const SizedBox(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationScreen), findsNothing);
      tester.expectNoOverflow();
    });

    testWidgets('Unmount NavigationScreen when sheet is fully expanded', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final NowPlaying nowPlaying = tester.widget(find.byType(NowPlaying));
      nowPlaying.animation.value = 1.0;
      await tester.pumpAndSettle();

      // Unmount
      await tester.pumpWidget(wrapWithE2EProviders(const SizedBox(), ctx));
      await tester.pumpAndSettle();

      expect(find.byType(NavigationScreen), findsNothing);
      tester.expectNoOverflow();
    });

    testWidgets('CurrentMusicProvider events post-unmount do not invoke listeners on deactivated controller', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Unmount
      await tester.pumpWidget(wrapWithE2EProviders(const SizedBox(), ctx));
      await tester.pumpAndSettle();

      // Trigger changes in CurrentMusicProvider after unmount
      ctx.currentMusicProvider.setTrackForTest(mockTracks[1], playing: false);
      await tester.pumpAndSettle();
      await ctx.currentMusicProvider.play();
      await tester.pumpAndSettle();
      await ctx.currentMusicProvider.pause();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('Rapid mount-unmount stress test (10 iterations)', (tester) async {
      tester.setLandscape(const Size(844, 390));
      ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

      for (int i = 0; i < 10; i++) {
        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        await tester.pump(const Duration(milliseconds: 16));

        await tester.pumpWidget(wrapWithE2EProviders(const SizedBox(), ctx));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('Direct NavigationScreenController double disposal guard after initialization', (tester) async {
      final controller = NavigationScreenController();

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (context) {
          controller.init(tester, context);
          return const SizedBox();
        }),
        ctx,
      ));

      // Test double disposal without error
      controller.disposeController();
      expect(controller.isDisposed, isTrue);
      controller.disposeController(); // Idempotent call
      expect(controller.isDisposed, isTrue);
    });
  });

  group('CHALLENGE 4: RenderFlex Overflow Matrix Across Boundary Dimensions', () {
    final matrix = <String, Size>{
      'Compact 16:9 Phone (640x360)': const Size(640, 360),
      'Modern iPhone (844x390)': const Size(844, 390),
      'Standard Android (915x412)': const Size(915, 412),
      'Tablet (1280x800)': const Size(1280, 800),
      'Ultra-Short / Wide (960x320)': const Size(960, 320),
      'Split-Screen (800x300)': const Size(800, 300),
      'Portrait Narrow / Tablet (599x800)': const Size(599, 800),
      'Square Aspect Ratio (600x600)': const Size(600, 600),
    };

    matrix.forEach((name, size) {
      testWidgets('Resolution Matrix: NavigationScreen at $name', (tester) async {
        final bool isLandscape = size.width > size.height;
        if (isLandscape) {
          tester.setLandscape(size);
        } else {
          tester.setPortrait(size);
        }

        ctx.currentMusicProvider.setTrackForTest(mockTracks.first);

        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        await tester.pumpAndSettle();

        if (isLandscape) {
          expect(find.byType(NavigationRail), findsOneWidget,
              reason: 'Landscape ($size) must render NavigationRail');
          expect(find.byType(NavigationBar), findsNothing,
              reason: 'Landscape ($size) must not render bottom NavigationBar');
        } else {
          expect(find.byType(NavigationBar), findsOneWidget,
              reason: 'Portrait or square ($size) must render NavigationBar');
          expect(find.byType(NavigationRail), findsNothing,
              reason: 'Portrait or square ($size) must not render NavigationRail');
        }

        // Test tab switching across all 4 destinations to verify child tab screens don't overflow
        // Tab 1: Search
        final searchIcon = find.byIcon(FlutterRemix.search_line);
        if (searchIcon.evaluate().isNotEmpty) {
          await tester.tap(searchIcon.first);
          await tester.pumpAndSettle();
        }

        // Tab 2: Library
        final libraryIcon = isLandscape
            ? find.descendant(of: find.byType(NavigationRail), matching: find.byIcon(FlutterRemix.music_2_line))
            : find.descendant(of: find.byType(NavigationBar), matching: find.byIcon(FlutterRemix.music_2_line));
        if (libraryIcon.evaluate().isNotEmpty) {
          await tester.tap(libraryIcon.first);
          await tester.pumpAndSettle();
        }

        // Tab 3: Settings
        final settingsIcon = find.byIcon(FlutterRemix.settings_3_line);
        if (settingsIcon.evaluate().isNotEmpty) {
          await tester.tap(settingsIcon.first);
          await tester.pumpAndSettle();
        }

        // Tab 0: Home
        final homeIcon = find.byIcon(FlutterRemix.home_line);
        if (homeIcon.evaluate().isNotEmpty) {
          await tester.tap(homeIcon.first);
          await tester.pumpAndSettle();
        }

        tester.expectNoOverflow();
      });
    });
  });
}
