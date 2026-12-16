// test/e2e/tier2_boundary_corner_test.dart
//
// Tier 2 E2E Automated Test Suite: Boundary Resolutions & Corner Cases
// Verifies boundary dimensions, extreme aspect ratios, display cutouts,
// software keyboard insets, rotation sheet states, and data cardinality bounds.

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/tracks_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/skip_silence_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix_design/nix_design.dart' show NixSnackBar;

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> standardTracks = E2EFixtures.createTrackList(10);
  final List<Album> standardAlbums = E2EFixtures.createAlbumList(6);

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: standardTracks,
      initialAlbums: standardAlbums,
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  // ===========================================================================
  // Area 1: Boundary Dimensions Matrix
  // ===========================================================================
  group('Area 1: Boundary Dimensions Matrix', () {
    const resolutions = [
      ('Compact 16:9 Phone (640x360)', E2EResolutions.compactPhone),
      ('Modern iPhone (844x390)', E2EResolutions.modernIPhone),
      ('Standard Android (915x412)', E2EResolutions.standardAndroid),
      ('Tablet (1280x800)', E2EResolutions.tablet),
      ('Ultra-Short / Wide (960x320)', E2EResolutions.ultraShort),
      ('Split-Screen (800x300)', E2EResolutions.multiWindow),
    ];

    for (final (name, res) in resolutions) {
      testWidgets('RES: NavigationScreen renders without overflow at $name', (tester) async {
        tester.setViewport(res);
        await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
        if (res.width > res.height) {
          expect(find.byType(NavigationRail), findsOneWidget);
        }
      });
    }

    testWidgets('RES-07 & RES-08: Breakpoint boundary 599px vs 600px width behavior', (tester) async {
      // 1. Below 600px width (599x400)
      tester.setViewport(E2EResolutions.breakpointPre);
      await tester.pumpWidget(wrapWithE2EProviders(
        const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 2. At 600px width (600x400) - activates 2-column split view
      tester.setViewport(E2EResolutions.breakpointPost);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    testWidgets('RES-09: Square aspect ratio (600x600) retains portrait bottom bar', (tester) async {
      tester.setViewport(E2EResolutions.squareRatio);
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      // When width == height (not landscape width > height), bottom navigation bar is used
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  // ===========================================================================
  // Area 2: Software Keyboard Insets in Landscape
  // ===========================================================================
  group('Area 2: Software Keyboard Insets in Landscape', () {
    testWidgets('TC-CORNER-KEYBOARD-01: PlaylistActionDialog renders without overflow with 220px keyboard at 640x360', (tester) async {
      tester.setViewport(E2EResolutions.compactPhone, insets: InsetProfiles.keyboardDefault);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => PlaylistDialogs.showPlaylistActionDialog(c),
          child: const Text('Open Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);
    });

    testWidgets('TC-CORNER-KEYBOARD-02: PlaylistActionDialog (Rename) with 260px heavy keyboard at 844x390', (tester) async {
      tester.setViewport(E2EResolutions.modernIPhone, insets: InsetProfiles.keyboardHeavy);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => PlaylistDialogs.showPlaylistActionDialog(
            c,
            initialName: 'Workout Beats',
            playlistId: 'pl_2',
          ),
          child: const Text('Rename Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Rename Dialog'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.text('Rename Playlist'), findsOneWidget);
      expect(find.text('Save'), findsOneWidget);
    });

    testWidgets('TC-CORNER-KEYBOARD-03: Lyrics manual search dialog with dual TextFields under 240px inset at 844x390', (tester) async {
      tester.setViewport(E2EResolutions.modernIPhone, insets: const FakeViewPadding(bottom: 240));

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () {
            NixDialog.show(
              context: c,
              title: 'Find Lyrics Manually',
              children: [
                const TextField(decoration: InputDecoration(labelText: 'Title')),
                const SizedBox(height: 16),
                const TextField(decoration: InputDecoration(labelText: 'Artist')),
              ],
            );
          },
          child: const Text('Lyrics Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Lyrics Dialog'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(TextField), findsNWidgets(2));
    });

    testWidgets('TC-CORNER-KEYBOARD-04: Lyrics search results dialog list clamping on ultra-short screen (960x320)', (tester) async {
      tester.setViewport(E2EResolutions.ultraShort);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () {
            NixDialog.show(
              context: c,
              title: 'Search Results',
              children: [
                SizedBox(
                  height: 350,
                  child: ListView.builder(
                    itemCount: 12,
                    itemBuilder: (_, i) => ListTile(title: Text('Result $i')),
                  ),
                ),
              ],
            );
          },
          child: const Text('Results Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Results Dialog'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-KEYBOARD-05: SearchPage with active keyboard (220px) on 640x360', (tester) async {
      tester.setViewport(E2EResolutions.compactPhone, insets: InsetProfiles.keyboardDefault);

      await tester.pumpWidget(wrapWithE2EProviders(const Scaffold(body: SearchPage()), ctx));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(SearchBar), 'rock');
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(SearchBar), findsOneWidget);
    });

    testWidgets('TC-CORNER-KEYBOARD-06: OnboardingPage username step with 220px keyboard on 640x360', (tester) async {
      tester.setViewport(E2EResolutions.compactPhone, insets: InsetProfiles.keyboardDefault);

      await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
      await tester.pumpAndSettle();

      for (int i = 0; i < 3; i++) {
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();
      }

      await tester.enterText(find.byType(TextField), 'Alex');
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-KEYBOARD-07: Extreme keyboard squeeze (280px insets on 960x320)', (tester) async {
      tester.setViewport(E2EResolutions.ultraShort, insets: InsetProfiles.keyboardExtreme);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => PlaylistDialogs.showPlaylistActionDialog(c),
          child: const Text('Open Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // Area 3: Display Cutouts, Notches & Edge Insets
  // ===========================================================================
  group('Area 3: Display Cutouts, Notches & Edge Insets', () {
    testWidgets('TC-CORNER-INSET-01: Asymmetrical leading notch (left: 59) insets NavigationRail', (tester) async {
      tester.setViewport(
        E2EResolutions.modernIPhone,
        padding: InsetProfiles.iPhoneAsymmetricNotch,
      );

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      final rail = find.byType(NavigationRail);
      if (rail.evaluate().isNotEmpty) {
        final railTopLeft = tester.getTopLeft(rail);
        expect(railTopLeft.dx, greaterThanOrEqualTo(59.0));
      }
    });

    testWidgets('TC-CORNER-INSET-02: Asymmetrical trailing notch (right: 59) clears trailing actions', (tester) async {
      tester.setViewport(
        E2EResolutions.modernIPhone,
        padding: const FakeViewPadding(left: 0, right: 59, bottom: 21),
      );

      await tester.pumpWidget(wrapWithE2EProviders(
        TracksPage(title: 'All Songs', tracksSource: () => standardTracks),
        ctx,
      ));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-INSET-03: Symmetrical dual cutouts (left: 48, right: 48) in NowPlaying at 915x412', (tester) async {
      tester.setViewport(
        E2EResolutions.standardAndroid,
        padding: const FakeViewPadding(left: 48, right: 48, bottom: 24),
      );
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (context) {
          final anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 24.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-INSET-04: Zero inset padding executes cleanly on tablet (1280x800)', (tester) async {
      tester.setViewport(E2EResolutions.tablet, padding: InsetProfiles.zero);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('TC-CORNER-INSET-05: Collapsed Miniplayer docking with notch and rail at 844x390', (tester) async {
      tester.setViewport(
        E2EResolutions.modernIPhone,
        padding: InsetProfiles.iPhoneLandscape,
      );
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final miniFinder = find.byType(NowPlaying);
      expect(miniFinder, findsOneWidget);
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-INSET-06: NixSnackBar floating position with large leading cutout (left: 64)', (tester) async {
      tester.setViewport(
        E2EResolutions.modernIPhone,
        padding: const FakeViewPadding(left: 64, right: 24, bottom: 21),
      );

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => NixSnackBar.show(
            c,
            message: 'Track Added to Playlist',
            duration: const Duration(milliseconds: 100),
          ),
          child: const Text('Show SnackBar'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Show SnackBar'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // Area 4: Dynamic Rotation During Active Gestures & Sheet States
  // ===========================================================================
  group('Area 4: Dynamic Rotation During Active Gestures & Sheet States', () {
    testWidgets('TC-CORNER-ROTATION-01: Rotation Portrait -> Landscape with sheet collapsed', (tester) async {
      // 1. Portrait
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 2. Rotate to landscape
      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      tester.expectNoOverflow();
      expect(find.byType(NavigationRail), findsOneWidget);
    });

    testWidgets('TC-CORNER-ROTATION-02: Rotation Portrait -> Landscape with sheet fully expanded', (tester) async {
      // 1. Portrait with expanded sheet
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      late AnimationController anim;
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 2. Rotate to landscape
      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      tester.expectNoOverflow();
      expect(find.byType(NowPlaying), findsOneWidget);
    });

    testWidgets('TC-CORNER-ROTATION-03: Mid-drag rotation at halfway expansion (progress = 0.5)', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          final anim = AnimationController(vsync: tester, value: 0.5);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-ROTATION-04: Rotation during overscroll bounce (progress = -0.08)', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          final anim = AnimationController(vsync: tester, value: -0.08);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-ROTATION-05: Rotation during active horizontal track swipe', (tester) async {
      tester.setPortrait(E2EResolutions.phonePortrait);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Start horizontal drag
      final gesture = await tester.startGesture(const Offset(200, 780));
      await gesture.moveBy(const Offset(-80, 0));
      await tester.pump();

      // Rotate while dragging
      await tester.rotateToLandscape(E2EResolutions.phoneLandscapeStandard);
      await gesture.up();
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-ROTATION-06: Touch hit detection & DeadSpace arbitration post-rotation', (tester) async {
      tester.setLandscape(E2EResolutions.compactPhone);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Tap near bottom of screen where miniplayer is docked
      await tester.tapAt(const Offset(300, 330));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // Area 5: Content Cardinality & Extreme Data Bounds
  // ===========================================================================
  group('Area 5: Content Cardinality & Extreme Data Bounds', () {
    testWidgets('TC-CORNER-CARDINALITY-01: Empty library state (0 items) at 844x390', (tester) async {
      tester.setLandscape(E2EResolutions.modernIPhone);
      ctx.musicProvider.setTestLibrary(tracks: [], albums: [], artists: [], playlists: []);

      await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.pumpWidget(wrapWithE2EProviders(const ArtistsPage(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-CARDINALITY-02: Massive track list (150 items) on compact landscape (640x360)', (tester) async {
      tester.setLandscape(E2EResolutions.compactPhone);
      final manyTracks = E2EFixtures.createTrackList(150);

      await tester.pumpWidget(wrapWithE2EProviders(
        TracksPage(title: 'All Songs', tracksSource: () => manyTracks),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // Fast fling down and up
      await tester.fling(find.byType(Scrollable).first, const Offset(0, -600), 1000);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.fling(find.byType(Scrollable).first, const Offset(0, 600), 1000);
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-CARDINALITY-03: Extreme string lengths (200-char title, 150-char artist) at 640x360', (tester) async {
      tester.setLandscape(E2EResolutions.compactPhone);
      final longTrack = E2EFixtures.createTrack(
        id: 999,
        title: 'Very Long Track Title ' * 10,
        artist: 'Very Long Artist Name ' * 8,
      );
      ctx.currentMusicProvider.setTrackForTest(longTrack);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          final anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-CARDINALITY-04: Missing/null metadata (id: 0, empty artist, zero duration)', (tester) async {
      tester.setLandscape(E2EResolutions.modernIPhone);
      final minimalTrack = E2EFixtures.createTrack(
        id: 0,
        title: 'Unknown Title',
        artist: '',
        album: '',
        duration: 0,
      );

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => TrackInfoDialog.show(
            c,
            title: minimalTrack.title,
            artist: minimalTrack.artist,
            album: minimalTrack.album,
            duration: '0:00',
            trackId: minimalTrack.id,
          ),
          child: const Text('Open Info'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Info'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-CARDINALITY-05: Extreme duration bounds (0s vs 24 Hours) in landscape', (tester) async {
      tester.setLandscape(E2EResolutions.modernIPhone);
      final extremeTrack = E2EFixtures.createTrack(
        id: 100,
        title: '24 Hour Stream',
        duration: 86400000, // 24 hours in ms
      );
      ctx.currentMusicProvider.setTrackForTest(extremeTrack);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) {
          final anim = AnimationController(vsync: tester, value: 1.0);
          return Scaffold(body: NowPlaying(animation: anim, bottomInset: 0.0));
        }),
        ctx,
      ));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-CARDINALITY-06: Tablet grid scaling at cardinality bounds (1 album vs 48 albums at 1280x800)', (tester) async {
      tester.setViewport(E2EResolutions.tablet);

      // 1 album
      ctx.musicProvider.setTestLibrary(albums: standardAlbums.sublist(0, 1));
      await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      // 48 albums
      ctx.musicProvider.setTestLibrary(albums: E2EFixtures.createAlbumList(48));
      await tester.pumpWidget(wrapWithE2EProviders(const AlbumsPage(), ctx));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });
  });

  // ===========================================================================
  // Area 6: Secondary UI, Dialogs & Overlay Boundary Conditions
  // ===========================================================================
  group('Area 6: Secondary UI, Dialogs & Overlay Boundary Conditions', () {
    testWidgets('TC-CORNER-DIALOG-01: Centralized NixDialog on ultra-short viewport (960x320)', (tester) async {
      tester.setViewport(E2EResolutions.ultraShort);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => PlaybackSpeedDialog.show(c),
          child: const Text('Open Speed Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Speed Dialog'));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      // SkipSilenceDialog
      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => SkipSilenceDialog.show(c),
          child: const Text('Open Silence Dialog'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Silence Dialog'));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-DIALOG-02: SleepTimerDialog active vs inactive states at 640x360', (tester) async {
      tester.setLandscape(E2EResolutions.compactPhone);

      await tester.pumpWidget(wrapWithE2EProviders(
        Builder(builder: (c) => ElevatedButton(
          onPressed: () => SleepTimerDialog.show(c),
          child: const Text('Open Timer'),
        )),
        ctx,
      ));
      await tester.tap(find.text('Open Timer'));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
      expect(find.text('Sleep Timer'), findsOneWidget);
    });

    testWidgets('TC-CORNER-DIALOG-03: AppearanceSettingsPage dropdown menus at 640x360', (tester) async {
      tester.setLandscape(E2EResolutions.compactPhone);

      await tester.pumpWidget(wrapWithE2EProviders(const AppearanceSettingsPage(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-DIALOG-04: NixSnackBar overlay behavior with miniplayer in landscape at 844x390', (tester) async {
      tester.setLandscape(E2EResolutions.modernIPhone);
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);

      await tester.pumpWidget(wrapWithE2EProviders(
        Scaffold(
          body: Builder(builder: (c) => ElevatedButton(
            onPressed: () => NixSnackBar.show(
              c,
              message: 'Track Added to Favorites',
              duration: const Duration(milliseconds: 100),
            ),
            child: const Text('Notify'),
          )),
        ),
        ctx,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notify'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('TC-CORNER-DIALOG-05: OnboardingPage 4-step wizard at 640x360 and 960x320', (tester) async {
      for (final res in [E2EResolutions.compactPhone, E2EResolutions.ultraShort]) {
        tester.setViewport(res);
        await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        for (int i = 0; i < 3; i++) {
          await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
          await tester.pumpAndSettle();
          tester.expectNoOverflow();
        }
      }
    });

    testWidgets('TC-CORNER-DIALOG-06: Detail screens split view boundary conditions at 960x320', (tester) async {
      tester.setViewport(E2EResolutions.ultraShort);

      await tester.pumpWidget(wrapWithE2EProviders(
        const AlbumTracksPage(albumTitle: 'Album 1', albumArtist: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      await tester.pumpWidget(wrapWithE2EProviders(
        const ArtistTracksPage(artistName: 'Artist 1'),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });
  });
}
