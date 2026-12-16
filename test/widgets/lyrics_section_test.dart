import 'dart:async';

import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/services/lyrics_service.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';
import 'package:nix/ui/miniplayer/widgets/lyrics_section.dart';

import '../e2e/e2e_test_harness.dart';

class _StreamedCurrentMusicProvider extends TestCurrentMusicProvider {
  final StreamController<Duration> _posController =
      StreamController<Duration>.broadcast();
  Duration _pos = Duration.zero;

  @override
  Duration get position => _pos;

  @override
  Stream<Duration> get positionStream => _posController.stream;

  void emitPosition(Duration pos) {
    _pos = pos;
    _posController.add(pos);
    notifyListeners();
  }

  @override
  Future<void> seek(Duration position) async {
    emitPosition(position);
  }

  @override
  void dispose() {
    _posController.close();
    super.dispose();
  }
}

class _DelayedFakeLyricsService extends LyricsService {
  final Map<int, Completer<Map<String, dynamic>?>> pending = {};

  @override
  Future<Map<String, dynamic>?> fetchLyrics(
    Track track, {
    required bool saveOffline,
  }) {
    final completer = Completer<Map<String, dynamic>?>();
    pending[track.id] = completer;
    return completer.future;
  }
}

void main() {
  group('LyricsService parseLrc', () {
    final service = LyricsService();

    test(
      'parses multi-timestamp lines, normalizes precision, applies offset, strips inline tags, and sorts chronologically',
      () {
        const lrc = '''
[ar:Test Artist]
[ti:Test Title]
[offset:500]
[00:25.5]Second line 1-digit frac
[00:10.00][00:40.00]Chorus repeats
[00:15:250]Colon ms separator <00:15.400>karaoke
[00:05.00]
''';
        final lines = service.parseLrc(lrc);
        expect(lines.length, 4);
        expect(lines[0].text, 'Chorus repeats');
        expect(lines[0].time, const Duration(milliseconds: 10500));
        expect(lines[1].text, 'Colon ms separator karaoke');
        expect(lines[1].time, const Duration(milliseconds: 15750));
        expect(lines[2].text, 'Second line 1-digit frac');
        expect(lines[2].time, const Duration(milliseconds: 26000));
        expect(lines[3].text, 'Chorus repeats');
        expect(lines[3].time, const Duration(milliseconds: 40500));
      },
    );

    test('clamps negative offset timestamps to Duration.zero cleanly', () {
      const lrc = '''
[offset:-5000]
[00:02.00]Intro line
[00:08.50]Later line
''';
      final lines = service.parseLrc(lrc);
      expect(lines.length, 2);
      expect(lines[0].time, Duration.zero);
      expect(lines[1].time, const Duration(milliseconds: 3500));
    });
  });

  group('LyricsProvider state & race safety', () {
    late E2ETestContext ctx;

    setUp(() async {
      ctx = await setUpE2ETest(initialTracks: E2EFixtures.createTrackList(4));
    });

    tearDown(() async {
      await tearDownE2ETest(ctx);
    });

    test(
      'ignores stale async fetchLyrics responses after track changes',
      () async {
        final fakeService = _DelayedFakeLyricsService();
        final music = _StreamedCurrentMusicProvider()
          ..updateSettings(ctx.settingsProvider);
        final provider = LyricsProvider(service: fakeService)
          ..update(ctx.settingsProvider, music);

        final trackA = ctx.musicProvider.tracks[0];
        final trackB = ctx.musicProvider.tracks[1];

        music.setTrackForTest(trackA);
        provider.update(ctx.settingsProvider, music);
        provider.setActiveSync(true);

        // Switch quickly to Track B before Track A resolves
        music.setTrackForTest(trackB);
        provider.update(ctx.settingsProvider, music);
        await Future<void>.delayed(Duration.zero);

        // Complete Track B first, then stale Track A later
        fakeService.pending[trackB.id]!.complete({
          'plainLyrics': 'Lyrics for Track B',
        });
        await Future<void>.delayed(Duration.zero);
        expect(provider.plainLyrics, 'Lyrics for Track B');

        fakeService.pending[trackA.id]!.complete({
          'plainLyrics': 'Stale Lyrics for Track A',
        });
        await Future<void>.delayed(Duration.zero);
        expect(provider.plainLyrics, 'Lyrics for Track B');

        provider.dispose();
        music.dispose();
      },
    );

    test(
      'resets currentIndex to -1 when seeking back before first timestamp and formats instrumental tracks',
      () async {
        final music = _StreamedCurrentMusicProvider()
          ..updateSettings(ctx.settingsProvider);
        final provider = LyricsProvider()..update(ctx.settingsProvider, music);
        final track = ctx.musicProvider.tracks[0];
        music.setTrackForTest(track);
        provider.update(ctx.settingsProvider, music);

        provider.setActiveSync(true);
        provider.selectManualLyrics({
          'syncedLyrics': '''
[00:10.00]Line 0
[00:20.00]Line 1
''',
        }, provider.getCacheKey(track.title, track.artist));

        music.emitPosition(const Duration(seconds: 22));
        await Future<void>.delayed(Duration.zero);
        expect(provider.currentIndex, 1);

        // Seek back into pre-lyric intro before 00:10.00
        music.emitPosition(const Duration(seconds: 3));
        await Future<void>.delayed(Duration.zero);
        expect(provider.currentIndex, -1);

        // Instrumental metadata fallback
        provider.selectManualLyrics({
          'instrumental': true,
          'plainLyrics': '',
        }, '${provider.getCacheKey(track.title, track.artist)}_inst');
        expect(provider.syncedLyrics, isNull);
        expect(provider.plainLyrics, 'Instrumental track.');

        provider.dispose();
        music.dispose();
      },
    );

    test(
      'advances currentIndex proactively while playing via anticipatory lead and sub-tick boundary scheduling',
      () async {
        final music = _StreamedCurrentMusicProvider()
          ..updateSettings(ctx.settingsProvider);
        final provider = LyricsProvider()..update(ctx.settingsProvider, music);
        final track = ctx.musicProvider.tracks[0];
        music.setTrackForTest(track, playing: true);
        provider.update(ctx.settingsProvider, music);

        provider.setActiveSync(true);
        provider.selectManualLyrics({
          'syncedLyrics': '''
[00:04.00]Line 0
[00:08.00]Line 1
''',
        }, provider.getCacheKey(track.title, track.artist));

        // Well before lead window -> still intro (-1)
        music.emitPosition(const Duration(milliseconds: 3450));
        await Future<void>.delayed(Duration.zero);
        expect(provider.currentIndex, -1);

        // Sub-tick timer fires right as position enters the 220ms lead window (~330ms later at 3.78s)
        await Future<void>.delayed(const Duration(milliseconds: 360));
        expect(provider.currentIndex, 0);

        // Approaching next line inside the lead window immediately advances on position tick
        music.emitPosition(const Duration(milliseconds: 7850));
        await Future<void>.delayed(Duration.zero);
        expect(provider.currentIndex, 1);

        provider.dispose();
        music.dispose();
      },
    );
  });

  group('LyricsSection motor waterfall scrolling & interactions', () {
    late E2ETestContext ctx;

    setUp(() async {
      final tracks = E2EFixtures.createTrackList(4);
      ctx = await setUpE2ETest(
        initialTracks: tracks,
        initialPlaylists: [E2EFixtures.createPlaylist(tracks: tracks)],
      );
    });

    tearDown(() async {
      await tearDownE2ETest(ctx);
    });

    Future<
      ({
        _StreamedCurrentMusicProvider music,
        LyricsProvider lyricsProvider,
        E2ETestContext testCtx,
        AnimationController lyricsAnim,
        PlayerAnimationData data,
      })
    >
    mountSyncedLyrics(
      WidgetTester tester, {
      required String syncedLrc,
      Duration initialPosition = Duration.zero,
    }) async {
      final music = _StreamedCurrentMusicProvider()
        ..updateSettings(ctx.settingsProvider);
      addTearDown(music.dispose);
      final track = ctx.musicProvider.tracks.first;
      music.setTrackForTest(
        track,
        playlist: ctx.musicProvider.playlists.first,
        playing: true,
      );
      final lyricsProvider = LyricsProvider()
        ..update(ctx.settingsProvider, music);
      addTearDown(lyricsProvider.dispose);

      await tester.runAsync(() async {
        lyricsProvider.selectManualLyrics({
          'syncedLyrics': syncedLrc,
        }, lyricsProvider.getCacheKey(track.title, track.artist));
        await Future<void>.delayed(const Duration(milliseconds: 40));
      });

      final testCtx = E2ETestContext(
        tempDir: ctx.tempDir,
        settingsProvider: ctx.settingsProvider,
        currentMusicProvider: music,
        musicProvider: ctx.musicProvider,
        userProvider: ctx.userProvider,
        sleepTimerProvider: ctx.sleepTimerProvider,
        artworkProvider: ctx.artworkProvider,
        lyricsProvider: lyricsProvider,
        willPopProvider: ctx.willPopProvider,
      );

      final lyricsAnim = AnimationController(
        vsync: tester,
        duration: const Duration(milliseconds: 300),
        value: 1.0,
      );
      addTearDown(lyricsAnim.dispose);

      final data = NowPlayingPhysics.calculateAnimationData(
        progressValue: 1.0,
        maxOffset: 800.0,
        topInset: 0.0,
        bottomInset: 0.0,
        bounceUp: false,
        bounceDown: false,
      );

      tester.setLandscape(const Size(800, 420));
      if (initialPosition != Duration.zero) {
        music.emitPosition(initialPosition);
      }
      await tester.pumpWidget(
        wrapWithE2EProviders(
          Scaffold(
            body: SizedBox(
              width: 400,
              height: 380,
              child: LyricsSection(
                lyricsAnim: lyricsAnim,
                data: data,
                maxOffset: 800.0,
                topInset: 0.0,
                track: track,
                isLandscape: true,
              ),
            ),
          ),
          testCtx,
        ),
      );
      await tester.pumpAndSettle();

      return (
        music: music,
        lyricsProvider: lyricsProvider,
        testCtx: testCtx,
        lyricsAnim: lyricsAnim,
        data: data,
      );
    }

    testWidgets(
      'staggers visible lines top-first with motor motion on position advance and recenter button works',
      (tester) async {
        final syncedLrc = List.generate(
          24,
          (i) => '[00:${(i * 4).toString().padLeft(2, '0')}.00] Line $i',
        ).join('\n');
        final env = await mountSyncedLyrics(tester, syncedLrc: syncedLrc);
        final music = env.music;
        final lyricsProvider = env.lyricsProvider;
        final testCtx = env.testCtx;
        final lyricsAnim = env.lyricsAnim;
        final data = env.data;

        final lyricsBox = tester.getRect(find.byType(LyricsSection));
        expect(
          tester.getRect(find.text('Line 0')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        final topBefore = tester.getRect(find.text('Line 0')).center.dy;
        final midBefore = tester.getRect(find.text('Line 2')).center.dy;
        final lowerBefore = tester.getRect(find.text('Line 5')).center.dy;

        // Advance active line downward -> scroll up smoothly with top moving first
        music.emitPosition(const Duration(seconds: 24)); // Line 6
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));

        final topMovedUp =
            topBefore - tester.getRect(find.text('Line 0')).center.dy;
        final midMovedUp =
            midBefore - tester.getRect(find.text('Line 2')).center.dy;
        final lowerMovedUp =
            lowerBefore - tester.getRect(find.text('Line 5')).center.dy;

        expect(topMovedUp, greaterThan(4.0));
        expect(topMovedUp, greaterThan(midMovedUp));
        expect(midMovedUp, greaterThanOrEqualTo(lowerMovedUp));

        // Settle completely -> active line 6 lands dead center
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Line 6')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        // User drags down manually -> reveals Scroll to playing arrow_up_line button
        await tester.drag(find.byType(LyricsSection), const Offset(0, -260));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsOneWidget);

        // Tapping Scroll to playing re-centers Line 6 cleanly
        await tester.tap(find.byIcon(FlutterRemix.arrow_up_line));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Line 6')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        // Tap lyric Line 9 to seek forward & center cleanly
        await tester.tap(find.text('Line 9'));
        await tester.pumpAndSettle();
        expect(music.position, const Duration(seconds: 36));
        expect(
          tester.getRect(find.text('Line 9')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        // Backward seek to Line 2 smoothly cascades top-first downward without overlapping
        final upTopBefore = tester.getRect(find.text('Line 6')).center.dy;
        final upMidBefore = tester.getRect(find.text('Line 9')).center.dy;
        music.emitPosition(const Duration(seconds: 8)); // Line 2
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));
        final topMovedDown =
            tester.getRect(find.text('Line 6')).center.dy - upTopBefore;
        final midMovedDown =
            tester.getRect(find.text('Line 9')).center.dy - upMidBefore;
        expect(topMovedDown, greaterThan(4.0));
        expect(topMovedDown, greaterThanOrEqualTo(midMovedDown));
        expect(
          tester.getRect(find.text('Line 9')).top -
              tester.getRect(find.text('Line 8')).bottom,
          greaterThan(0.0),
        );

        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Line 2')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        // Switching tracks while open resets userScrolled & centers new track lyrics
        await tester.drag(find.byType(LyricsSection), const Offset(0, 160));
        await tester.pump(const Duration(milliseconds: 100));
        final track2 = ctx.musicProvider.tracks[1];
        music.emitPosition(Duration.zero);
        music.setTrackForTest(
          track2,
          playlist: ctx.musicProvider.playlists.first,
          playing: true,
        );
        lyricsProvider.update(ctx.settingsProvider, music);
        await tester.runAsync(() async {
          lyricsProvider.selectManualLyrics({
            'syncedLyrics':
                '[00:00.00] Next Song Verse 0\n[00:05.00] Next Song Verse 1',
          }, lyricsProvider.getCacheKey(track2.title, track2.artist));
          await Future<void>.delayed(const Duration(milliseconds: 40));
        });
        await tester.pumpWidget(
          wrapWithE2EProviders(
            Scaffold(
              body: SizedBox(
                width: 400,
                height: 380,
                child: LyricsSection(
                  lyricsAnim: lyricsAnim,
                  data: data,
                  maxOffset: 800.0,
                  topInset: 0.0,
                  track: track2,
                  isLandscape: true,
                ),
              ),
            ),
            testCtx,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Next Song Verse 0'), findsOneWidget);
        expect(
          tester.getRect(find.text('Next Song Verse 0')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );
      },
    );

    testWidgets(
      'Scroll to playing icon tracks viewport drag, playback progression past scroll, and intro seek accurately',
      (tester) async {
        Future<void> pumpSpring([int frames = 8]) async {
          for (int i = 0; i < frames; i++) {
            await tester.pump(const Duration(milliseconds: 60));
          }
        }

        // Start lines at 00:04.00 so Duration.zero exercises intro (currentIndex == -1).
        final syncedLrc = List.generate(
          24,
          (i) => '[00:${((i + 1) * 4).toString().padLeft(2, '0')}.00] Line $i',
        ).join('\n');
        final env = await mountSyncedLyrics(
          tester,
          syncedLrc: syncedLrc,
          initialPosition: const Duration(seconds: 28), // Line 6
        );
        final music = env.music;
        final lyricsProvider = env.lyricsProvider;

        final lyricsBox = tester.getRect(find.byType(LyricsSection));
        expect(
          tester.getRect(find.text('Line 6')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );

        // 1. Scroll down past active Line 6 -> active line is above -> arrow_up_line.
        await tester.drag(find.byType(LyricsSection), const Offset(0, -240));
        await pumpSpring();
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsOneWidget);
        expect(find.byIcon(FlutterRemix.arrow_down_line), findsNothing);

        // 2. Playback advances past the user's scrolled viewport -> flips automatically to arrow_down_line.
        music.emitPosition(
          const Duration(seconds: 76),
        ); // Line 18 (below viewport)
        await pumpSpring();
        expect(find.byIcon(FlutterRemix.arrow_down_line), findsOneWidget);
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsNothing);

        // 3. Drag down past Line 18 -> Line 18 is now above -> flips to arrow_up_line.
        await tester.drag(find.byType(LyricsSection), const Offset(0, -340));
        await pumpSpring();
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsOneWidget);
        expect(find.byIcon(FlutterRemix.arrow_down_line), findsNothing);

        // 4. Drag back up above Line 18 -> flips cleanly back to arrow_down_line.
        await tester.drag(find.byType(LyricsSection), const Offset(0, 320));
        await pumpSpring();
        expect(find.byIcon(FlutterRemix.arrow_down_line), findsOneWidget);
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsNothing);

        // 5. Seek backward to intro (currentIndex == -1, before Line 0) while scrolled down -> arrow_up_line.
        music.emitPosition(Duration.zero);
        await pumpSpring();
        expect(lyricsProvider.currentIndex, -1);
        expect(find.byIcon(FlutterRemix.arrow_up_line), findsOneWidget);
        expect(find.byIcon(FlutterRemix.arrow_down_line), findsNothing);

        // 6. Tapping Scroll to playing returns smoothly to Line 0 centered.
        await tester.tap(find.byIcon(FlutterRemix.arrow_up_line));
        await tester.pumpAndSettle();
        expect(
          tester.getRect(find.text('Line 0')).center.dy,
          closeTo(lyricsBox.center.dy, 1.5),
        );
      },
    );
  });
}
