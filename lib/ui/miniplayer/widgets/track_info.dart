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
import 'package:nix/ui/miniplayer/models/animation_data.dart';

class TrackInfo extends StatefulWidget {
  final Animation<double> sAnim;
  final double sMaxOffset;
  final double stParallax;
  final double maxOffset;
  final double topInset;
  final bool bounceUp;
  final bool bounceDown;
  final Size screenSize;
  final PlayerAnimationData data;
  final Animation<double> lyricsAnim;
  final VoidCallback onToggleLyrics;
  final bool isLandscape;
  final double landscapeProgress;

  const TrackInfo({
    super.key,
    required this.sAnim,
    required this.sMaxOffset,
    required this.stParallax,
    required this.maxOffset,
    required this.topInset,
    required this.bounceUp,
    required this.bounceDown,
    required this.screenSize,
    required this.data,
    required this.lyricsAnim,
    required this.onToggleLyrics,
    this.isLandscape = false,
    this.landscapeProgress = 1.0,
  });

  @override
  State<TrackInfo> createState() => _TrackInfoState();
}

class _TrackInfoState extends State<TrackInfo> {
  Track? _lastNonNullTrack;

  Widget _buildSingleTrackInfo(BuildContext context, Track? track) {
    final title = track?.title ?? 'No track';
    final artist = track?.artist ?? '';
    final bool isNowPlaying =
        widget.data.clampedProgress > 0.8 && widget.data.queueProgress < 0.2;
    final bool isMiniplayer = widget.isLandscape
        ? widget.landscapeProgress < 0.5
        : widget.data.clampedProgress < 0.5;
    final double fontProgress = widget.isLandscape
        ? widget.landscapeProgress.clamp(0.0, 1.0)
        : widget.data.bounceProgress;
    final animDuration = isMiniplayer ? NixDurations.medium : Duration.zero;

    final column = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title Text
        AnimatedSwitcher(
          duration: animDuration,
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
                  a: 18.0,
                  b: 24.0 - (5.0 * widget.lyricsAnim.value),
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
                a: 15.0,
                b: 17.0 - (3.0 * widget.lyricsAnim.value),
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

    if (isMiniplayer &&
        (!widget.isLandscape || widget.landscapeProgress < 0.25)) {
      return MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: column,
      );
    }
    return column;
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
            return AnimatedBuilder(
              animation: Listenable.merge([widget.sAnim, widget.lyricsAnim]),
              builder: (context, child) {
                final double sVal = widget.sAnim.value;
                final double absSVal = sVal.abs().clamp(0.0, 1.0);
                final double currentOpacity = (1.0 - absSVal).clamp(0.0, 1.0);
                final double incomingOpacity = absSVal;
                final double hPad = 16.0 * morphT;
                final double vPad = 4.0 * morphT;
                final double boundedW = constraints.hasBoundedWidth
                    ? (constraints.maxWidth - (hPad * 2.0)).clamp(
                        0.0,
                        double.infinity,
                      )
                    : 320.0;

                Widget buildFittedInfo(Track? track) {
                  return FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: boundedW,
                      child: _buildSingleTrackInfo(context, track),
                    ),
                  );
                }

                final double slideSpan =
                    math.max(boundedW + 36.0, 120.0);

                return Transform.translate(
                  offset: Offset(
                    -sVal * slideSpan / widget.stParallax,
                    0,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: hPad,
                      vertical: vPad,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        if (sVal > 0.001)
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(slideSpan, 0),
                              child: Opacity(
                                opacity: incomingOpacity,
                                child: buildFittedInfo(nextTrack),
                              ),
                            ),
                          ),
                        if (sVal < -0.001)
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(-slideSpan, 0),
                              child: Opacity(
                                opacity: incomingOpacity,
                                child: buildFittedInfo(previousTrack),
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Opacity(
                              opacity: currentOpacity,
                              child: buildFittedInfo(effectiveTrack),
                            ),
                          ),
                        ),
                      ],
                    ),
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
                    (-widget.maxOffset /
                        3.6 *
                        widget.data.bounceProgress.clamp(0, 2)) +
                    (140.0 *
                        widget.lyricsAnim.value *
                        widget.data.bounceClampedProgress),
              ),
              child: Padding(
                padding:
                    EdgeInsets.all(
                      12.0 * (1 - widget.data.bounceClampedProgress),
                    ).add(
                      EdgeInsets.only(
                        left:
                            20.0 * widget.data.bounceClampedProgress +
                            (72.0 *
                                widget.lyricsAnim.value *
                                widget.data.bounceClampedProgress),
                        right: 20.0 * widget.data.bounceClampedProgress,
                      ),
                    ),
                child: Align(
                  alignment: Alignment.bottomLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12.0).add(
                      EdgeInsets.only(
                        bottom: rangeProgress(
                          a: 0,
                          b: widget.screenSize.width / 16,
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
                              b: 8.0,
                              c: widget.data.bounceClampedProgress,
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.only(
                                right: rangeProgress(
                                  a: 88.0,
                                  b: 8.0,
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
                                          opacity: incomingOpacity,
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
                                          opacity: incomingOpacity,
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
                                      opacity: currentOpacity,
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
