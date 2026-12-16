import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:just_audio/just_audio.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';
import 'package:nix/ui/miniplayer/widgets/player_controls.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class _FakeCurrentMusicProvider extends CurrentMusicProvider {
  _FakeCurrentMusicProvider({
    this.fakeDuration = const Duration(seconds: 200),
    this.fakeShowMiniPlayer = false,
  });

  final Duration? fakeDuration;
  final bool fakeShowMiniPlayer;
  final StreamController<PlayerState> _stateController =
      StreamController<PlayerState>.broadcast();
  final StreamController<Duration> _positionController =
      StreamController<Duration>.broadcast();
  final List<Duration> seekCalls = [];

  @override
  Duration? get duration => fakeDuration;

  @override
  bool get showMiniPlayer => fakeShowMiniPlayer;

  @override
  Stream<PlayerState> get playerStateStream => _stateController.stream;

  @override
  Stream<Duration> get positionStream => _positionController.stream;

  @override
  Future<void> seek(Duration position) async {
    seekCalls.add(position);
  }

  void emitState({required bool playing}) {
    _stateController.add(PlayerState(playing, ProcessingState.ready));
  }

  void emitPosition(Duration position) {
    _positionController.add(position);
  }

  Future<void> closeStreams() async {
    await _stateController.close();
    await _positionController.close();
  }
}

PlayerAnimationData _expandedAnimationData() {
  return PlayerAnimationData(
    progress: 1.0,
    clampedProgress: 1.0,
    inverseProgress: 0.0,
    inverseClampedProgress: 0.0,
    reverseProgress: 1.0,
    reverseClampedProgress: 1.0,
    queueProgress: 0.0,
    queueClampedProgress: 0.0,
    bounceProgress: 1.0,
    bounceClampedProgress: 1.0,
    opacity: 1.0,
    fastOpacity: 1.0,
    topRowOpacity: 1.0,
    bottomOffset: 0.0,
    panelHeight: 400.0,
    borderRadius: BorderRadius.circular(26.0),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('nix_design_integ_');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveKeys.settingsBox);
  });

  tearDown(() async {
    NixSnackBar.dismiss(immediately: true);
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('PlayerControls NixWaveSlider integration', () {
    testWidgets('renders NixWaveSlider and seeks on drag', (tester) async {
      final music = _FakeCurrentMusicProvider(
        fakeDuration: const Duration(seconds: 200),
      );
      addTearDown(music.closeStreams);

      final playPauseAnim = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(playPauseAnim.dispose);
      final lyricsAnim = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(lyricsAnim.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<CurrentMusicProvider>.value(
          value: music,
          child: MaterialApp(
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 360,
                  child: PlayerControls(
                    maxOffset: 500,
                    topInset: 0,
                    bounceUp: false,
                    bounceDown: false,
                    onSecondary: Colors.white,
                    screenSize: const Size(844, 390),
                    onTogglePlay: () {},
                    playPauseAnim: playPauseAnim,
                    data: _expandedAnimationData(),
                    lyricsAnim: lyricsAnim,
                    isLandscape: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      final sliderFinder = find.byType(NixWaveSlider);
      expect(sliderFinder, findsOneWidget);

      music.emitPosition(const Duration(seconds: 40));
      await tester.pump();
      expect(find.text('0:40'), findsOneWidget);
      expect(find.text('3:20'), findsOneWidget);

      await tester.drag(sliderFinder, const Offset(80, 0));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(music.seekCalls, isNotEmpty);
      expect(music.seekCalls.last.inSeconds, greaterThan(40));
    });

    testWidgets(
      'smoothly animates current duration text on tap-to-seek like nix_design showcase',
      (tester) async {
        final music = _FakeCurrentMusicProvider(
          fakeDuration: const Duration(seconds: 200),
        );
        addTearDown(music.closeStreams);

        final playPauseAnim = AnimationController(
          vsync: const TestVSync(),
          value: 0.0,
        );
        addTearDown(playPauseAnim.dispose);
        final lyricsAnim = AnimationController(
          vsync: const TestVSync(),
          value: 0.0,
        );
        addTearDown(lyricsAnim.dispose);

        await tester.pumpWidget(
          ChangeNotifierProvider<CurrentMusicProvider>.value(
            value: music,
            child: MaterialApp(
              home: Scaffold(
                body: Center(
                  child: SizedBox(
                    width: 360,
                    child: PlayerControls(
                      maxOffset: 500,
                      topInset: 0,
                      bounceUp: false,
                      bounceDown: false,
                      onSecondary: Colors.white,
                      screenSize: const Size(844, 390),
                      onTogglePlay: () {},
                      playPauseAnim: playPauseAnim,
                      data: _expandedAnimationData(),
                      lyricsAnim: lyricsAnim,
                      isLandscape: true,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        music.emitPosition(const Duration(seconds: 40));
        await tester.pump();
        expect(find.text('0:40'), findsOneWidget);

        final sliderFinder = find.byType(NixWaveSlider);
        final sliderRect = tester.getRect(sliderFinder);
        // Tap near 80% along the slider (target ~160s = 2:40)
        await tester.tapAt(
          Offset(sliderRect.left + sliderRect.width * 0.8, sliderRect.center.dy),
        );
        await tester.pump();
        // Mid-way through the 240ms seek animation, current duration is mid-transition
        await tester.pump(const Duration(milliseconds: 120));
        expect(find.text('0:40'), findsNothing);
        expect(find.text('2:40'), findsNothing);

        // Complete tap animation and settle drag-end timer
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pump(const Duration(milliseconds: 350));
        await tester.pumpAndSettle();

        expect(music.seekCalls, isNotEmpty);
        expect(music.seekCalls.last.inSeconds, inInclusiveRange(150, 170));
      },
    );

    testWidgets('updates NixWaveSlider isPlaying state from stream', (
      tester,
    ) async {
      final music = _FakeCurrentMusicProvider();
      addTearDown(music.closeStreams);

      final playPauseAnim = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(playPauseAnim.dispose);
      final lyricsAnim = AnimationController(
        vsync: const TestVSync(),
        value: 0.0,
      );
      addTearDown(lyricsAnim.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<CurrentMusicProvider>.value(
          value: music,
          child: MaterialApp(
            home: Scaffold(
              body: PlayerControls(
                maxOffset: 500,
                topInset: 0,
                bounceUp: false,
                bounceDown: false,
                onSecondary: Colors.white,
                screenSize: const Size(844, 390),
                onTogglePlay: () {},
                playPauseAnim: playPauseAnim,
                data: _expandedAnimationData(),
                lyricsAnim: lyricsAnim,
                isLandscape: true,
              ),
            ),
          ),
        ),
      );

      expect(
        tester.widget<NixWaveSlider>(find.byType(NixWaveSlider)).isPlaying,
        isFalse,
      );

      music.emitState(playing: true);
      await tester.pump();
      expect(
        tester.widget<NixWaveSlider>(find.byType(NixWaveSlider)).isPlaying,
        isTrue,
      );

      music.emitState(playing: false);
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        tester.widget<NixWaveSlider>(find.byType(NixWaveSlider)).isPlaying,
        isFalse,
      );
    });
  });

  group('SnackBarService NixSnackBar integration', () {
    testWidgets('shows typed snackbars via nix_design NixSnackBar', (
      tester,
    ) async {
      final settings = SettingsProvider();
      final music = _FakeCurrentMusicProvider();
      addTearDown(music.closeStreams);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider<CurrentMusicProvider>.value(value: music),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    ElevatedButton(
                      onPressed: () => context.showSuccessSnackBar('Saved!'),
                      child: const Text('Success'),
                    ),
                    ElevatedButton(
                      onPressed: () => context.showErrorSnackBar('Failed!'),
                      child: const Text('Error'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Success'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byKey(const Key('nix_snack_bar_pill')), findsOneWidget);
      expect(find.text('Saved!'), findsOneWidget);
      expect(find.byIcon(FlutterRemix.checkbox_circle_fill), findsOneWidget);

      await tester.tap(find.text('Error'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Failed!'), findsOneWidget);
      expect(find.byIcon(FlutterRemix.error_warning_fill), findsOneWidget);

      SnackBarService.dismiss();
      await tester.pumpAndSettle();
    });

    testWidgets('respects top setting and miniplayer bottom clearance', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(844, 390);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final settings = SettingsProvider();
      final music = _FakeCurrentMusicProvider(fakeShowMiniPlayer: true);
      addTearDown(music.closeStreams);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider<CurrentMusicProvider>.value(value: music),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => context.showInfoSnackBar('Bottom toast'),
                  child: const Text('Show'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final bottomRect = tester.getRect(
        find.byKey(const Key('nix_snack_bar_pill')),
      );
      expect(bottomRect.bottom, lessThanOrEqualTo(390.0 - 96.0));

      await tester.runAsync(() async {
        settings.setSnackbarPosition(SnackBarPosition.top);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();

      await tester.tap(find.text('Show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      final topRect = tester.getRect(
        find.byKey(const Key('nix_snack_bar_pill')),
      );
      expect(topRect.top, greaterThanOrEqualTo(20.0));

      SnackBarService.dismiss(immediately: true);
      await tester.pump();
    });

    testWidgets('supports actionLabel and onAction inside NixSnackBar', (
      tester,
    ) async {
      bool moved = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => context.showInfoSnackBar(
                  'Already in queue',
                  actionLabel: 'MOVE',
                  onAction: () => moved = true,
                ),
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Trigger'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('MOVE'), findsOneWidget);
      await tester.tap(find.text('MOVE'));
      await tester.pumpAndSettle();

      expect(moved, isTrue);
      expect(find.text('Already in queue'), findsNothing);
    });
  });
}

