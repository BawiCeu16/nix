import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/models/settings/timer_gesture.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_up_next_indicator.dart';
import 'package:nix/core/format.dart';
import 'package:nix/core/math_utils.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';

class TrackImage extends StatefulWidget {
  final AnimationController sAnim;
  final double sMaxOffset;
  final double siParallax;
  final bool bounceUp;
  final double maxOffset;
  final double topInset;
  final double bottomInset;
  final bool bounceDown;
  final Size screenSize;
  final PlayerAnimationData data;
  final Animation<double> lyricsAnim;
  final bool isLandscape;
  final double landscapeProgress;
  final double? explicitLandscapeSize;
  final bool disableHorizontalSwipe;

  const TrackImage({
    super.key,
    required this.sAnim,
    required this.sMaxOffset,
    required this.siParallax,
    required this.bounceUp,
    required this.maxOffset,
    required this.topInset,
    this.bottomInset = 0.0,
    required this.bounceDown,
    required this.screenSize,
    required this.data,
    required this.lyricsAnim,
    this.isLandscape = false,
    this.landscapeProgress = 1.0,
    this.explicitLandscapeSize,
    this.disableHorizontalSwipe = false,
  });

  /// Builds a standalone artwork tile (or music icon fallback) at [radius].
  static Widget buildArtworkTile(
    BuildContext context,
    Track? song,
    BorderRadius radius, {
    double fallbackIconSize = 40.0,
    double? cacheExtent,
  }) {
    return song != null
        ? RepaintBoundary(
            child: NixArtwork(
              id: song.id,
              type: ArtworkType.AUDIO,
              borderRadius: radius,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              cacheExtent: cacheExtent,
            ),
          )
        : RepaintBoundary(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: radius,
              ),
              child: Center(
                child: Icon(
                  FlutterRemix.music_2_fill,
                  size: fallbackIconSize,
                  color: Theme.of(
                    context,
                  ).colorScheme.onPrimaryContainer.withValues(alpha: .5),
                ),
              ),
            ),
          );
  }

  @override
  State<TrackImage> createState() => _TrackImageState();
}

class _TrackImageState extends State<TrackImage> {
  Track? _lastNonNullSong;

  Widget _buildSingleArtwork(
    BuildContext context,
    Track? song,
    BorderRadius radius, {
    double? cacheExtent,
  }) {
    return TrackImage.buildArtworkTile(
      context,
      song,
      radius,
      cacheExtent: cacheExtent,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentSong = context.select<CurrentMusicProvider, Track?>(
      (p) => p.currentTrack,
    );
    if (currentSong != null) {
      _lastNonNullSong = currentSong;
    }
    final effectiveSong = currentSong ?? _lastNonNullSong;

    final nextSong = context.select<CurrentMusicProvider, Track?>(
      (p) => p.nextTrack,
    );
    final previousSong = context.select<CurrentMusicProvider, Track?>(
      (p) => p.previousTrack,
    );
    final isRepeatOne = context.select<CurrentMusicProvider, bool>(
      (p) => p.isRepeatOne,
    );

    if (widget.isLandscape) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final double morphT = widget.landscapeProgress.clamp(0.0, 1.0);
          final double artSize;
          if (widget.explicitLandscapeSize != null) {
            artSize = widget.explicitLandscapeSize!;
          } else {
            final double availW = constraints.hasBoundedWidth
                ? constraints.maxWidth
                : widget.screenSize.width * 0.48;
            final double availH = constraints.hasBoundedHeight
                ? constraints.maxHeight
                : math.max(0.0, widget.screenSize.height - widget.topInset);
            final double edgePadding = availH < 440.0 ? 18.0 : 28.0;
            final double minSize = math.min(availW, availH).clamp(0.0, 120.0);
            artSize = math
                .min(availW - edgePadding, availH - edgePadding)
                .clamp(minSize, 560.0);
          }

          // Morph padding (12 -> 0) and corner radius (100 -> 15) cleanly
          // across sheet expansion, matching portrait TrackImage transitions.
          final double innerPad = 12.0 * (1.0 - morphT);
          final double expandedCornerRadius = rangeProgress(
            a: 15.0,
            b: 10.0,
            c: widget.lyricsAnim.value,
          );
          final double radiusVal = rangeProgress(
            a: 100.0,
            b: expandedCornerRadius,
            c: morphT,
          );
          final borderRadius = BorderRadius.circular(radiusVal);
          final double overlayOpacity =
              ((widget.data.opacity - widget.data.queueClampedProgress) *
                      (1.0 - widget.lyricsAnim.value))
                  .clamp(0.0, 1.0);

          if (widget.disableHorizontalSwipe) {
            return Center(
              child: SizedBox(
                height: artSize,
                width: artSize,
                child: Padding(
                  padding: EdgeInsets.all(innerPad),
                  child: _buildSingleArtwork(
                    context,
                    effectiveSong,
                    borderRadius,
                    cacheExtent: artSize,
                  ),
                ),
              ),
            );
          }

          return AnimatedBuilder(
            animation: Listenable.merge([widget.sAnim, widget.lyricsAnim]),
            builder: (context, child) {
              final double sVal = widget.sAnim.value;
              final double absSVal = sVal.abs().clamp(0.0, 1.0);
              final double currentOpacity = (1.0 - absSVal).clamp(0.0, 1.0);
              final double incomingOpacity = absSVal;
              final Widget currentArt = _buildSingleArtwork(
                context,
                effectiveSong,
                borderRadius,
                cacheExtent: artSize,
              );

              return Center(
                child: SizedBox(
                  height: artSize,
                  width: artSize,
                  child: Padding(
                    padding: EdgeInsets.all(innerPad),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(
                          child: Opacity(
                            opacity:
                                currentOpacity >= 0.999 ? 1.0 : currentOpacity,
                            child: currentArt,
                          ),
                        ),
                        if (sVal > 0.001)
                          Positioned.fill(
                            child: Opacity(
                              opacity:
                                  incomingOpacity >= 0.999
                                      ? 1.0
                                      : incomingOpacity,
                              child: _buildSingleArtwork(
                                context,
                                nextSong,
                                borderRadius,
                                cacheExtent: artSize,
                              ),
                            ),
                          ),
                        if (sVal < -0.001)
                          Positioned.fill(
                            child: Opacity(
                              opacity:
                                  incomingOpacity >= 0.999
                                      ? 1.0
                                      : incomingOpacity,
                              child: _buildSingleArtwork(
                                context,
                                previousSong,
                                borderRadius,
                                cacheExtent: artSize,
                              ),
                            ),
                          ),
                        if (overlayOpacity > 0.001)
                          Selector<
                            SleepTimerProvider,
                            ({bool isActive, String formatted})
                          >(
                            selector: (_, t) => (
                              isActive: t.isActive,
                              formatted: t.remainingTime?.shortFormat() ?? '00:00',
                            ),
                            builder: (context, timerState, _) {
                              if (!timerState.isActive) {
                                return const SizedBox.shrink();
                              }
                              final Widget pill = GestureDetector(
                                onTap:
                                    context
                                            .read<SettingsProvider>()
                                            .timerGesture ==
                                        TimerGesture.tap
                                    ? () => SleepTimerDialog.show(context)
                                    : null,
                                onLongPress:
                                    context
                                            .read<SettingsProvider>()
                                            .timerGesture ==
                                        TimerGesture.longPress
                                    ? () => SleepTimerDialog.show(context)
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        FlutterRemix.timer_2_line,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        timerState.formatted,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              return Positioned(
                                top: 10,
                                left: 10,
                                child: Opacity(
                                  opacity:
                                      overlayOpacity >= 0.999
                                          ? 1.0
                                          : overlayOpacity,
                                  child: pill,
                                ),
                              );
                            },
                          ),
                        if (!isRepeatOne && overlayOpacity > 0.001)
                          Positioned(
                            bottom: 8,
                            left: 8,
                            right: 8,
                            child: Opacity(
                              opacity:
                                  overlayOpacity >= 0.999
                                      ? 1.0
                                      : overlayOpacity,
                              child: NixUpNextIndicator(data: widget.data),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      );
    }

    final double maxStandardSize = widget.screenSize.width - 30.0;
    final double availableHeight =
        widget.screenSize.height -
        (widget.maxOffset / 2.30) -
        (widget.topInset + 80.0) -
        14.0;
    final double expandedSize = availableHeight < maxStandardSize
        ? availableHeight.clamp(120.0, maxStandardSize)
        : maxStandardSize;

    return AnimatedBuilder(
      animation: Listenable.merge([widget.sAnim, widget.lyricsAnim]),
      builder: (context, child) {
        final double sVal = widget.sAnim.value;
        final double absSVal = sVal.abs().clamp(0.0, 1.0);
        final double currentOpacity = (1.0 - absSVal).clamp(0.0, 1.0);
        final double incomingOpacity = absSVal;

        final borderRadius = BorderRadius.circular(
          rangeProgress(
            a: 100.0,
            b: 15.0,
            c: widget.data.bounceClampedProgress,
          ),
        );

        final portraitLyrics = NowPlayingPhysics.portraitLyricsOffsets(
          maxOffset: widget.maxOffset,
          bottomInset: widget.bottomInset,
        );
        final double bp = widget.data.bounceProgress.clamp(0, 2);

        return Transform.translate(
          offset: Offset(
            -sVal * widget.sMaxOffset / widget.siParallax,
            !widget.bounceUp
                ? (-widget.maxOffset + widget.topInset + 108.0) *
                      (!widget.bounceDown
                          ? widget.data.queueProgress
                          : (1 - widget.data.bounceProgress))
                : 0.0,
          ),
          child: Transform.translate(
            offset: Offset(
              0,
              widget.data.bottomOffset +
                  rangeProgress(
                    a: -widget.maxOffset / 2.30 * bp,
                    b: -portraitLyrics.artBottom * bp,
                    c: widget.lyricsAnim.value,
                  ),
            ),
            child: Padding(
              padding:
                  EdgeInsets.all(
                    12.0 * (1 - widget.data.bounceClampedProgress),
                  ).add(
                    EdgeInsets.only(
                      left: rangeProgress(
                        a:
                            22.0 *
                            widget.data.bounceClampedProgress *
                            widget.lyricsAnim.value,
                        b: 14.0 * widget.data.bounceClampedProgress,
                        c: widget.lyricsAnim.value,
                      ),
                    ),
                  ),
              child: Align(
                alignment:
                    Alignment.lerp(
                      Alignment.bottomLeft,
                      Alignment.bottomCenter,
                      widget.data.bounceClampedProgress *
                          (1 - widget.lyricsAnim.value),
                    ) ??
                    Alignment.bottomLeft,
                child: SizedBox(
                  height: rangeProgress(
                    a: 82.0,
                    b: rangeProgress(
                      a: expandedSize,
                      b: 60.0,
                      c: widget.lyricsAnim.value,
                    ),
                    c: widget.data.bounceClampedProgress,
                  ),
                  width: rangeProgress(
                    a: 82.0,
                    b: rangeProgress(
                      a: expandedSize,
                      b: 60.0,
                      c: widget.lyricsAnim.value,
                    ),
                    c: widget.data.bounceClampedProgress,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(
                      12.0 * (1 - widget.data.bounceClampedProgress),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // 1. Next Track Artwork (sliding from right when swiping left, sVal > 0)
                        if (sVal > 0.001)
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(widget.sMaxOffset, 0),
                              child: Opacity(
                                opacity:
                                    incomingOpacity >= 0.999
                                        ? 1.0
                                        : incomingOpacity,
                                child: _buildSingleArtwork(
                                  context,
                                  nextSong,
                                  borderRadius,
                                  cacheExtent: expandedSize,
                                ),
                              ),
                            ),
                          ),

                        // 2. Previous Track Artwork (sliding from left when swiping right, sVal < 0)
                        if (sVal < -0.001)
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(-widget.sMaxOffset, 0),
                              child: Opacity(
                                opacity:
                                    incomingOpacity >= 0.999
                                        ? 1.0
                                        : incomingOpacity,
                                child: _buildSingleArtwork(
                                  context,
                                  previousSong,
                                  borderRadius,
                                  cacheExtent: expandedSize,
                                ),
                              ),
                            ),
                          ),

                        // 3. Current Track Artwork
                        Positioned.fill(
                          child: Opacity(
                            opacity:
                                currentOpacity >= 0.999 ? 1.0 : currentOpacity,
                            child: _buildSingleArtwork(
                              context,
                              effectiveSong,
                              borderRadius,
                              cacheExtent: expandedSize,
                            ),
                          ),
                        ),

                        // Sleep Timer Indicator (mounted only when visible)
                        if (((widget.data.opacity -
                                    widget.data.queueClampedProgress) *
                                (1 - widget.lyricsAnim.value))
                            .clamp(0.0, 1.0) >
                            0.001)
                          Selector<
                            SleepTimerProvider,
                            ({bool isActive, String formatted})
                          >(
                            selector: (_, t) => (
                              isActive: t.isActive,
                              formatted:
                                  t.remainingTime?.shortFormat() ?? '00:00',
                            ),
                            builder: (context, timerState, _) {
                              if (!timerState.isActive) {
                                return const SizedBox.shrink();
                              }
                              final opacity =
                                  ((widget.data.opacity -
                                              widget.data.queueClampedProgress) *
                                          (1 - widget.lyricsAnim.value))
                                      .clamp(0.0, 1.0);
                              final Widget pill = GestureDetector(
                                onTap:
                                    context
                                            .read<SettingsProvider>()
                                            .timerGesture ==
                                        TimerGesture.tap
                                    ? () => SleepTimerDialog.show(context)
                                    : null,
                                onLongPress:
                                    context
                                            .read<SettingsProvider>()
                                            .timerGesture ==
                                        TimerGesture.longPress
                                    ? () => SleepTimerDialog.show(context)
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.5),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        FlutterRemix.timer_2_line,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        timerState.formatted,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                              return Positioned(
                                top: 12,
                                left: 12,
                                child: Opacity(
                                  opacity: opacity >= 0.999 ? 1.0 : opacity,
                                  child: pill,
                                ),
                              );
                            },
                          ),
                        // Up Next Indicator (only mounted when visible)
                        if (!isRepeatOne &&
                            widget.data.opacity > 0.001 &&
                            ((1 - widget.lyricsAnim.value) * currentOpacity) >
                                0.001)
                          Positioned(
                            bottom: 8,
                            left: 8,
                            right: 8,
                            child: Opacity(
                              opacity:
                                  ((1 - widget.lyricsAnim.value) *
                                              currentOpacity) >=
                                          0.999
                                      ? 1.0
                                      : ((1 - widget.lyricsAnim.value) *
                                              currentOpacity)
                                          .clamp(0.0, 1.0),
                              child: NixUpNextIndicator(data: widget.data),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
