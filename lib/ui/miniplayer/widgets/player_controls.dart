import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:nix/core/format.dart';
import 'package:provider/provider.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:just_audio/just_audio.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix_design/nix_design.dart';
import 'package:nix/core/math_utils.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';
import 'package:nix/ui/miniplayer/widgets/bouncing_skip_button.dart';

class PlayerControls extends StatelessWidget {
  final double maxOffset;
  final double topInset;
  final double bottomInset;
  final bool bounceUp;
  final bool bounceDown;
  final Color onSecondary;
  final Size screenSize;
  final VoidCallback onTogglePlay;
  final Animation<double> playPauseAnim;
  final PlayerAnimationData data;
  final Animation<double> lyricsAnim;
  final VoidCallback? onNext;
  final VoidCallback? onPrevious;
  final bool isLandscape;
  final double landscapeProgress;
  final double? expandedLandscapeWidth;
  final double? expandedLandscapeFabSize;
  final double? expandedLandscapeSliderHeight;

  const PlayerControls({
    super.key,
    required this.maxOffset,
    required this.topInset,
    this.bottomInset = 0.0,
    required this.bounceUp,
    required this.bounceDown,
    required this.onSecondary,
    required this.screenSize,
    required this.onTogglePlay,
    required this.playPauseAnim,
    required this.data,
    required this.lyricsAnim,
    this.onNext,
    this.onPrevious,
    this.isLandscape = false,
    this.landscapeProgress = 1.0,
    this.expandedLandscapeWidth,
    this.expandedLandscapeFabSize,
    this.expandedLandscapeSliderHeight,
  });

  @override
  Widget build(BuildContext context) {
    final duration = context.select<CurrentMusicProvider, Duration?>(
      (p) => p.duration,
    );
    final currentMusic = context.read<CurrentMusicProvider>();

    if (isLandscape) {
      final double morphT = landscapeProgress.clamp(0.0, 1.0);
      final double targetFabSize = expandedLandscapeFabSize ?? 80.0;
      final double expandedIconScale =
          ((targetFabSize - 56.0) / 24.0).clamp(0.0, 1.0);
      final double fabProgress =
          data.progress > 1.0 ? data.reverseClampedProgress : morphT;
      final double fabSize = rangeProgress(
        a: 60.0,
        b: targetFabSize,
        c: fabProgress,
      );
      final double playIconSize = rangeProgress(
        a: 32.0,
        b: rangeProgress(
          a: 32.0,
          b: 46.0,
          c: expandedIconScale,
        ),
        c: fabProgress,
      );
      final double skipIconSize = rangeProgress(
        a: 32.0,
        b: 36.0,
        c: expandedIconScale,
      );
      final double revealT = data.fastOpacity;
      final double skipSpread = 28.0 * (1.0 - revealT);
      final double sliderSlotHeight = expandedLandscapeSliderHeight ?? 60.0;

      final Widget fab = SizedBox(
        height: fabSize,
        width: fabSize,
        child: FloatingActionButton(
          onPressed: onTogglePlay,
          elevation: 0,
          focusElevation: 0,
          hoverElevation: 0,
          highlightElevation: 0,
          disabledElevation: 0,
          backgroundColor: Theme.of(context).colorScheme.primaryContainer,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(100.0),
          ),
          child: AnimatedIcon(
            progress: playPauseAnim,
            icon: AnimatedIcons.play_pause,
            size: playIconSize,
          ),
        ),
      );

      return LayoutBuilder(
        builder: (context, constraints) {
          final double targetWidth =
              expandedLandscapeWidth ??
              (constraints.hasBoundedWidth ? constraints.maxWidth : 360.0);
          final double sliderInnerWidth = math.max(0.0, targetWidth - 20.0);
          final double boundedHeight = constraints.hasBoundedHeight
              ? constraints.maxHeight
              : 120.0;

          if (!constraints.hasBoundedHeight) {
            // Standalone unbounded vertical column fallback (e.g. unit test)
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (revealT > 0.01)
                  Opacity(
                    opacity: revealT,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10.0),
                      child: _PlayerSlider(
                        currentMusic: currentMusic,
                        duration: duration,
                        onSecondary: onSecondary,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Opacity(
                        opacity: revealT,
                        child: BouncingSkipButton.previous(
                          iconSize: 32.0,
                          icon: FlutterRemix.skip_back_fill,
                          color: onSecondary,
                          onPressed:
                              onPrevious ?? () => currentMusic.playPrevious(),
                        ),
                      ),
                      const SizedBox(width: 24),
                      fab,
                      const SizedBox(width: 24),
                      Opacity(
                        opacity: revealT,
                        child: BouncingSkipButton.next(
                          iconSize: 32.0,
                          icon: FlutterRemix.skip_forward_fill,
                          color: onSecondary,
                          onPressed: onNext ?? () => currentMusic.playNext(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }

          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Seekbar glides/fades cleanly above the centered playback row
              if (revealT > 0.01)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: math.min(boundedHeight, sliderSlotHeight),
                  child: Opacity(
                    opacity: revealT,
                    child: Transform.translate(
                      offset: Offset(0, 16.0 * (1.0 - revealT)),
                      child: OverflowBox(
                        alignment: Alignment.topCenter,
                        minWidth: targetWidth,
                        maxWidth: targetWidth,
                        minHeight: sliderSlotHeight,
                        maxHeight: sliderSlotHeight,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10.0),
                          child: SizedBox(
                            height: sliderSlotHeight,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.topCenter,
                              child: SizedBox(
                                width: sliderInnerWidth,
                                child: _PlayerSlider(
                                  currentMusic: currentMusic,
                                  duration: duration,
                                  onSecondary: onSecondary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

              // Play FAB anchored bottomCenter so Rect.lerp glides it straight into [Prev | Play | Next]
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: fabSize,
                child: revealT <= 0.01
                    ? Center(child: fab)
                    : OverflowBox(
                        alignment: Alignment.bottomCenter,
                        minWidth: targetWidth,
                        maxWidth: targetWidth,
                        minHeight: fabSize,
                        maxHeight: fabSize,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Opacity(
                                opacity: revealT,
                                child: Transform.translate(
                                  offset: Offset(skipSpread, 0),
                                  child: BouncingSkipButton.previous(
                                    iconSize: skipIconSize,
                                    icon: FlutterRemix.skip_back_fill,
                                    color: onSecondary,
                                    onPressed:
                                        onPrevious ??
                                        () => currentMusic.playPrevious(),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              fab,
                              const SizedBox(width: 24),
                              Opacity(
                                opacity: revealT,
                                child: Transform.translate(
                                  offset: Offset(-skipSpread, 0),
                                  child: BouncingSkipButton.next(
                                    iconSize: skipIconSize,
                                    icon: FlutterRemix.skip_forward_fill,
                                    color: onSecondary,
                                    onPressed:
                                        onNext ?? () => currentMusic.playNext(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      );
    }

    return AnimatedBuilder(
      animation: lyricsAnim,
      builder: (context, child) {
        final double lyricsT = lyricsAnim.value;
        final portraitLyrics = NowPlayingPhysics.portraitLyricsOffsets(
          maxOffset: maxOffset,
          bottomInset: bottomInset,
        );
        final double lyricsControlsDelta =
            (maxOffset / 7.5) - portraitLyrics.controlsBottom;
        final double lyricsSliderDelta =
            (maxOffset / 4.3) - portraitLyrics.sliderBottom;
        final double expandedFabSize = 80.0 - (10.0 * lyricsT);
        final double fabSize = rangeProgress(
          a: 60.0,
          b: expandedFabSize,
          c: data.reverseProgress,
        );
        // Subtle 4px inward nudge per skip button toward center when lyrics toggle open.
        final double expandedSkipHPad = 64.0 + (4.0 * lyricsT);

        return Stack(
          clipBehavior: Clip.none,
          children: [
            // CONTROLS & PLAY BUTTON
            Material(
              type: MaterialType.transparency,
              child: Transform.translate(
                offset: Offset(
                  0,
                  data.bottomOffset +
                      (-maxOffset / 7.5 * data.bounceProgress) +
                      ((-maxOffset + topInset + 80.0) *
                          (!bounceUp
                              ? !bounceDown
                                    ? data.queueProgress
                                    : (1 - data.bounceProgress)
                              : 0.0)) +
                      (lyricsControlsDelta *
                          lyricsT *
                          data.bounceClampedProgress),
                ),
                child: Padding(
                  padding: EdgeInsets.all(12.0 * data.inverseClampedProgress),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Stack(
                      alignment: Alignment.centerRight,
                      children: [
                        // Next/Previous Buttons
                        if (data.fastOpacity > 0.0)
                          Opacity(
                            opacity: data.fastOpacity,
                            child: Padding(
                              padding: EdgeInsets.symmetric(
                                horizontal:
                                    expandedSkipHPad *
                                    (2 *
                                            (!bounceDown
                                                ? data.inverseClampedProgress
                                                : 0.0) +
                                        1),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  BouncingSkipButton.previous(
                                    iconSize: 36.0,
                                    icon: FlutterRemix.skip_back_fill,
                                    color: onSecondary,
                                    onPressed:
                                        onPrevious ??
                                        () => currentMusic.playPrevious(),
                                  ),
                                  BouncingSkipButton.next(
                                    iconSize: 36.0,
                                    icon: FlutterRemix.skip_forward_fill,
                                    color: onSecondary,
                                    onPressed:
                                        onNext ?? () => currentMusic.playNext(),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // Play/Pause Button
                        Padding(
                          padding:
                              EdgeInsets.all(
                                12.0 * data.inverseClampedProgress,
                              ).add(
                                EdgeInsets.only(
                                  right: !bounceDown
                                      ? !bounceUp
                                            ? (screenSize.width -
                                                          expandedFabSize) *
                                                      data.reverseClampedProgress *
                                                      0.5 +
                                                  (data.queueProgress * 24.0)
                                            : (screenSize.width -
                                                      expandedFabSize) *
                                                  data.clampedProgress *
                                                  0.5
                                      : (screenSize.width - expandedFabSize) *
                                                data.bounceClampedProgress *
                                                0.5 +
                                            (data.queueProgress * 24.0),
                                ),
                              ),
                          child: SizedBox(
                            height: fabSize,
                            width: fabSize,
                            child: FloatingActionButton(
                              onPressed: onTogglePlay,
                              elevation: 0,
                              focusElevation: 0,
                              hoverElevation: 0,
                              highlightElevation: 0,
                              disabledElevation: 0,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primaryContainer,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(100.0),
                              ),
                              child: AnimatedIcon(
                                progress: playPauseAnim,
                                icon: AnimatedIcons.play_pause,
                                size: rangeProgress(
                                  a: 32.0,
                                  b: 46.0 - (5.0 * lyricsT),
                                  c: data.reverseProgress,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // SLIDER
            if (data.fastOpacity > 0.0)
              Opacity(
                opacity: data.fastOpacity,
                child: Transform.translate(
                  offset: Offset(
                    0,
                    data.bottomOffset +
                        (-maxOffset / 4.3 * data.progress) +
                        (lyricsSliderDelta *
                            lyricsT *
                            data.bounceClampedProgress),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: _PlayerSlider(
                        currentMusic: currentMusic,
                        duration: duration,
                        onSecondary: onSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _PlayerSlider extends StatefulWidget {
  final CurrentMusicProvider currentMusic;
  final Duration? duration;
  final Color onSecondary;

  const _PlayerSlider({
    required this.currentMusic,
    required this.duration,
    required this.onSecondary,
  });

  @override
  State<_PlayerSlider> createState() => _PlayerSliderState();
}

class _PlayerSliderState extends State<_PlayerSlider> {
  bool _isDragging = false;
  double _dragValue = 0.0;
  DateTime? _lastSeekTime;
  Timer? _dragEndTimer;

  void _onSliderChangeStart(double seconds) {
    setState(() {
      _isDragging = true;
      _dragValue = seconds;
    });
  }

  void _onSliderChanged(double seconds, Duration dur) {
    setState(() {
      _isDragging = true;
      _dragValue = seconds;
    });

    final now = DateTime.now();
    if (_lastSeekTime == null ||
        now.difference(_lastSeekTime!) > const Duration(milliseconds: 100)) {
      _lastSeekTime = now;
      if (dur.inMilliseconds > 0) {
        widget.currentMusic.seek(
          Duration(milliseconds: (seconds * 1000).round()),
        );
      }
    }
  }

  void _onSliderChangeEnd(double seconds, Duration dur) {
    final double finalSeconds = _isDragging ? _dragValue : seconds;
    if (dur.inMilliseconds > 0) {
      widget.currentMusic.seek(
        Duration(milliseconds: (finalSeconds * 1000).round()),
      );
    }
    _dragEndTimer?.cancel();
    _dragEndTimer = Timer(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isDragging = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _dragEndTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final timestampStyle = TextStyle(
      color: widget.onSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return StreamBuilder<PlayerState>(
      stream: widget.currentMusic.playerStateStream,
      builder: (context, stateSnap) {
        final isPlaying =
            (stateSnap.data?.playing ?? false) &&
            stateSnap.data?.processingState != ProcessingState.completed;

        return StreamBuilder<Duration>(
          stream: widget.currentMusic.positionStream,
          builder: (context, posSnap) {
            final realPos = posSnap.data ?? Duration.zero;
            final dur = widget.duration ?? Duration.zero;
            final double totalSeconds = dur.inMilliseconds / 1000.0;

            if (totalSeconds <= 0.0) {
              return NixWaveSlider.music(
                value: 0.0,
                max: 1.0,
                isPlaying: false,
                enabled: false,
                height: 36.0,
                activeColor: colorScheme.primary,
                thumbColor: colorScheme.primary,
                inactiveColor: colorScheme.primary.withValues(alpha: .3),
                timestampStyle: timestampStyle,
                formatDuration: (_) => Duration.zero.shortFormat(),
                onChanged: null,
              );
            }

            final double realSeconds = (realPos.inMilliseconds / 1000.0)
                .clamp(0.0, totalSeconds);
            final double targetSeconds = (_isDragging
                    ? _dragValue
                    : realSeconds)
                .clamp(0.0, totalSeconds);

            return NixWaveSlider.music(
              value: targetSeconds,
              max: totalSeconds,
              isPlaying: isPlaying,
              height: 36.0,
              activeColor: colorScheme.primary,
              thumbColor: colorScheme.primary,
              inactiveColor: colorScheme.primary.withValues(alpha: .3),
              timestampStyle: timestampStyle,
              formatDuration: (d) => d.shortFormat(),
              onChangeStart: _onSliderChangeStart,
              onChanged: (sec) => _onSliderChanged(sec, dur),
              onChangeEnd: (sec) => _onSliderChangeEnd(sec, dur),
            );
          },
        );
      },
    );
  }
}
