import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:nix/core/motion.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/core/haptic_utils.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/core/math_utils.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';

class TrackInfo extends StatefulWidget {
  final Animation<double> sAnim;
  final double sMaxOffset;
  final double stParallax;
  final double maxOffset;
  final double topInset;
  final double bottomInset;
  final bool bounceUp;
  final bool bounceDown;
  final Size screenSize;
  final PlayerAnimationData data;
  final Animation<double> lyricsAnim;
  final VoidCallback onToggleLyrics;
  final bool isLandscape;
  final double landscapeProgress;
  final bool showLyricsButton;
  final bool reserveLyricsSpace;
  final bool disableHorizontalSwipe;

  const TrackInfo({
    super.key,
    required this.sAnim,
    required this.sMaxOffset,
    required this.stParallax,
    required this.maxOffset,
    required this.topInset,
    this.bottomInset = 0.0,
    required this.bounceUp,
    required this.bounceDown,
    required this.screenSize,
    required this.data,
    required this.lyricsAnim,
    required this.onToggleLyrics,
    this.isLandscape = false,
    this.landscapeProgress = 1.0,
    this.showLyricsButton = true,
    this.reserveLyricsSpace = true,
    this.disableHorizontalSwipe = false,
  });

  /// Builds formatted title + artist labels shared between resting and swipe slots.
  static Widget buildSingleLabels(
    BuildContext context, {
    required Track? track,
    required PlayerAnimationData data,
    required bool isLandscape,
    required double landscapeProgress,
    required double lyricsProgress,
  }) {
    final title = track?.title ?? 'No track';
    final artist = track?.artist ?? '';
    final bool isNowPlaying =
        data.clampedProgress > 0.8 && data.queueProgress < 0.2;
    final bool isMiniplayer = isLandscape
        ? landscapeProgress < 0.5
        : data.clampedProgress < 0.5;
    final double fontProgress = isLandscape
        ? landscapeProgress.clamp(0.0, 1.0)
        : data.bounceProgress;
    final double minTitleSize = isLandscape ? 16.5 : 18.0;
    final double expandedTitleSize = isLandscape
        ? 20.0 - (1.0 * lyricsProgress)
        : 24.0 - (5.0 * lyricsProgress);
    final double minArtistSize = isLandscape ? 14.0 : 15.0;
    final double expandedArtistSize = isLandscape
        ? 15.0 - (1.0 * lyricsProgress)
        : 17.0 - (3.0 * lyricsProgress);
    final animDuration = isMiniplayer ? NixDurations.medium : Duration.zero;

    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Text
        AnimatedSwitcher(
          duration: animDuration,
          switchInCurve: NixCurves.expressiveDecelerated,
          switchOutCurve: NixCurves.expressiveAccelerated,
          transitionBuilder: (child, animation) {
            if (!isMiniplayer) {
              return Align(alignment: Alignment.centerLeft, child: child);
            }
            return FadeTransition(
              opacity: animation,
              child: Align(alignment: Alignment.centerLeft, child: child),
            );
          },
          child: GestureDetector(
            key: ValueKey(title),
            onLongPress:
                (isNowPlaying && track != null && track.title.isNotEmpty)
                ? () {
                    Clipboard.setData(ClipboardData(text: track.title));
                    HapticUtils.trigger(context.read<SettingsProvider>());
                    context.showSuccessSnackBar("Title copied to clipboard");
                  }
                : null,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: rangeProgress(
                  a: minTitleSize,
                  b: expandedTitleSize,
                  c: fontProgress,
                ),
                fontWeight: FontWeight.w600,
                height: 1,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),

        // Artist Text
        AnimatedSwitcher(
          duration: animDuration,
          switchInCurve: NixCurves.expressiveDecelerated,
          switchOutCurve: NixCurves.expressiveAccelerated,
          transitionBuilder: (child, animation) {
            if (!isMiniplayer) {
              return Align(alignment: Alignment.centerLeft, child: child);
            }
            return FadeTransition(
              opacity: animation,
              child: Align(alignment: Alignment.centerLeft, child: child),
            );
          },
          child: Text(
            artist,
            key: ValueKey(artist),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: rangeProgress(
                a: minArtistSize,
                b: expandedArtistSize,
                c: fontProgress,
              ),
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .7),
            ),
          ),
        ),
      ],
    );

    if (isMiniplayer && (!isLandscape || landscapeProgress < 0.25)) {
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: column,
      );
    }
    return column;
  }

  /// Builds the app-consistent Show/Hide Lyrics toggle button shared across
  /// Portrait and Landscape NowPlaying headers.
  static Widget buildLyricsIconButton(
    BuildContext context, {
    required bool isShowingLyrics,
    required VoidCallback onPressed,
    required Color inactiveColor,
  }) {
    return IconButton(
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      tooltip: isShowingLyrics ? 'Hide Lyrics' : 'Show Lyrics',
      icon: Icon(
        isShowingLyrics ? Icons.notes_rounded : Icons.notes_outlined,
        size: 22.0,
      ),
      color: isShowingLyrics
          ? Theme.of(context).colorScheme.primary
          : inactiveColor,
    );
  }

  /// Fits track labels cleanly inside a bounded landscape header width.
  static Widget buildFittedLandscapeLabels(
    BuildContext context, {
    required Track? track,
    required PlayerAnimationData data,
    required double landscapeProgress,
    required double lyricsProgress,
    required double width,
  }) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: SizedBox(
        width: width,
        child: buildSingleLabels(
          context,
          track: track,
          data: data,
          isLandscape: true,
          landscapeProgress: landscapeProgress,
          lyricsProgress: lyricsProgress,
        ),
      ),
    );
  }

  @override
  State<TrackInfo> createState() => _TrackInfoState();
}

class _TrackInfoState extends State<TrackInfo> {
  Track? _lastNonNullTrack;

  Widget _buildSingleTrackInfo(BuildContext context, Track? track) {
    return TrackInfo.buildSingleLabels(
      context,
      track: track,
      data: widget.data,
      isLandscape: widget.isLandscape,
      landscapeProgress: widget.landscapeProgress,
      lyricsProgress: widget.lyricsAnim.value,
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentTrack = context.select<CurrentMusicProvider, Track?>(
      (p) => p.currentTrack,
    );
    if (currentTrack != null) {
      _lastNonNullTrack = currentTrack;
    }
    final effectiveTrack = currentTrack ?? _lastNonNullTrack;

    final nextTrack = context.select<CurrentMusicProvider, Track?>(
      (p) => p.nextTrack,
    );
    final previousTrack = context.select<CurrentMusicProvider, Track?>(
      (p) => p.previousTrack,
    );

    if (widget.isLandscape) {
      final double morphT = widget.landscapeProgress.clamp(0.0, 1.0);
      return Material(
        type: MaterialType.transparency,
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (widget.disableHorizontalSwipe) {
              final double boundedW = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : 320.0;
              return Padding(
                padding: EdgeInsets.symmetric(vertical: 2.0 * morphT),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TrackInfo.buildFittedLandscapeLabels(
                    context,
                    track: effectiveTrack,
                    data: widget.data,
                    landscapeProgress: widget.landscapeProgress,
                    lyricsProgress: widget.lyricsAnim.value,
                    width: boundedW,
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
                final double hPad = 10.0 * morphT;
                final double vPad = 2.0 * morphT;
                final bool hasTrailingSlot =
                    widget.data.opacity > 0.01 &&
                    (widget.showLyricsButton || widget.reserveLyricsSpace);
                final double lyricsBtnW = hasTrailingSlot
                    ? 40.0 * widget.data.opacity
                    : 0.0;
                final double boundedW = constraints.hasBoundedWidth
                    ? (constraints.maxWidth - (hPad * 2.0) - lyricsBtnW).clamp(
                        0.0,
                        double.infinity,
                      )
                    : 320.0;

                Widget buildFittedInfo(Track? track) {
                  return TrackInfo.buildFittedLandscapeLabels(
                    context,
                    track: track,
                    data: widget.data,
                    landscapeProgress: widget.landscapeProgress,
                    lyricsProgress: widget.lyricsAnim.value,
                    width: boundedW,
                  );
                }

                final double slideSpan = math.max(boundedW + 36.0, 120.0);

                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: hPad,
                    vertical: vPad,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Transform.translate(
                          offset: Offset(
                            -sVal * slideSpan / widget.stParallax,
                            0,
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (sVal > 0.001)
                                Positioned.fill(
                                  child: Transform.translate(
                                    offset: Offset(slideSpan, 0),
                                    child: Opacity(
                                      opacity: incomingOpacity >= 0.999
                                          ? 1.0
                                          : incomingOpacity,
                                      child: buildFittedInfo(nextTrack),
                                    ),
                                  ),
                                ),
                              if (sVal < -0.001)
                                Positioned.fill(
                                  child: Transform.translate(
                                    offset: Offset(-slideSpan, 0),
                                    child: Opacity(
                                      opacity: incomingOpacity >= 0.999
                                          ? 1.0
                                          : incomingOpacity,
                                      child: buildFittedInfo(previousTrack),
                                    ),
                                  ),
                                ),
                              Positioned.fill(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Opacity(
                                    opacity: currentOpacity >= 0.999
                                        ? 1.0
                                        : currentOpacity,
                                    child: buildFittedInfo(effectiveTrack),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (hasTrailingSlot)
                        widget.showLyricsButton
                            ? Opacity(
                                opacity: widget.data.opacity >= 0.999
                                    ? 1.0
                                    : widget.data.opacity,
                                child: SizedBox(
                                  width: lyricsBtnW,
                                  child: TrackInfo.buildLyricsIconButton(
                                    context,
                                    isShowingLyrics:
                                        widget.lyricsAnim.value > 0.5,
                                    onPressed: widget.onToggleLyrics,
                                    inactiveColor: Theme.of(
                                      context,
                                    ).colorScheme.onSecondaryContainer,
                                  ),
                                ),
                              )
                            : SizedBox(width: lyricsBtnW),
                    ],
                  ),
                );
              },
            );
          },
        ),
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.sAnim, widget.lyricsAnim]),
        builder: (context, child) {
          final double sVal = widget.sAnim.value;
          final double absSVal = sVal.abs().clamp(0.0, 1.0);
          final double currentOpacity = (1.0 - absSVal).clamp(0.0, 1.0);
          final double incomingOpacity = absSVal;

          final double lyricsT = widget.lyricsAnim.value;
          final portraitLyrics = NowPlayingPhysics.portraitLyricsOffsets(
            maxOffset: widget.maxOffset,
            bottomInset: widget.bottomInset,
          );
          final double bp = widget.data.bounceProgress.clamp(0, 2);

          return Transform.translate(
            offset: Offset(
              -sVal * widget.sMaxOffset / widget.stParallax +
                  (12.0 * widget.data.queueProgress),
              (-widget.maxOffset + widget.topInset + 102.0) *
                  (!widget.bounceUp
                      ? !widget.bounceDown
                            ? widget.data.queueProgress
                            : (1 - widget.data.bounceProgress)
                      : 0.0),
            ),
            child: Transform.translate(
              offset: Offset(
                0,
                widget.data.bottomOffset +
                    rangeProgress(
                          a: -widget.maxOffset / 3.6,
                          b: -portraitLyrics.trackInfoContainerBottom,
                          c: lyricsT,
                        ) *
                        bp,
              ),
              child: Padding(
                padding:
                    EdgeInsets.all(
                      12.0 * (1 - widget.data.bounceClampedProgress),
                    ).add(
                      EdgeInsets.only(
                        left:
                            14.0 * widget.data.bounceClampedProgress +
                            (72.0 *
                                lyricsT *
                                widget.data.bounceClampedProgress),
                        right: 14.0 * widget.data.bounceClampedProgress,
                      ),
                    ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0).add(
                      EdgeInsets.only(
                        bottom: rangeProgress(
                          a: 0,
                          b: (widget.screenSize.width / 16) * (1.0 - lyricsT),
                          c: widget.data.bounceClampedProgress,
                        ),
                      ),
                    ),
                    child: SizedBox(
                      height: rangeProgress(
                        a: 58.0,
                        b: 82.0,
                        c: widget.data.bounceClampedProgress,
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: rangeProgress(
                              a: 82.0,
                              b: 4.0,
                              c: widget.data.bounceClampedProgress,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: rangeProgress(
                                  a: 88.0,
                                  b: 4.0,
                                  c: widget.data.bounceClampedProgress,
                                ),
                              ),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  // 1. Next Track Info (sliding from right when swiping left, sVal > 0)
                                  if (sVal > 0.001)
                                    Positioned.fill(
                                      child: Transform.translate(
                                        offset: Offset(widget.sMaxOffset, 0),
                                        child: Opacity(
                                          opacity: incomingOpacity >= 0.999
                                              ? 1.0
                                              : incomingOpacity,
                                          child: _buildSingleTrackInfo(
                                            context,
                                            nextTrack,
                                          ),
                                        ),
                                      ),
                                    ),

                                  // 2. Previous Track Info (sliding from left when swiping right, sVal < 0)
                                  if (sVal < -0.001)
                                    Positioned.fill(
                                      child: Transform.translate(
                                        offset: Offset(-widget.sMaxOffset, 0),
                                        child: Opacity(
                                          opacity: incomingOpacity >= 0.999
                                              ? 1.0
                                              : incomingOpacity,
                                          child: _buildSingleTrackInfo(
                                            context,
                                            previousTrack,
                                          ),
                                        ),
                                      ),
                                    ),

                                  // 3. Current Track Info
                                  Positioned.fill(
                                    child: Opacity(
                                      opacity: currentOpacity >= 0.999
                                          ? 1.0
                                          : currentOpacity,
                                      child: _buildSingleTrackInfo(
                                        context,
                                        effectiveTrack,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (widget.data.opacity > 0.001)
                            Opacity(
                              opacity: widget.data.opacity >= 0.999
                                  ? 1.0
                                  : widget.data.opacity,
                              child: SizedBox(
                                width: 40.0 * widget.data.opacity,
                                child: TrackInfo.buildLyricsIconButton(
                                  context,
                                  isShowingLyrics:
                                      widget.lyricsAnim.value > 0.5,
                                  onPressed: widget.onToggleLyrics,
                                  inactiveColor: Theme.of(
                                    context,
                                  ).colorScheme.onSecondaryContainer,
                                ),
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
      ),
    );
  }
}
