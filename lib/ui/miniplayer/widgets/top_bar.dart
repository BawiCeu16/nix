import 'package:material_ui/material_ui.dart';
import 'package:nix/core/motion/motion.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:provider/provider.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/core/format.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/skip_silence_dialog.dart';

class TopBar extends StatelessWidget {
  final double topRowOpacity;
  final double bounceProgressValue;
  final Color onSecondary;
  final VoidCallback onSnapToMini;
  final bool isLandscape;

  const TopBar({
    super.key,
    required this.topRowOpacity,
    required this.bounceProgressValue,
    required this.onSecondary,
    required this.onSnapToMini,
    this.isLandscape = false,
  });

  @override
  Widget build(BuildContext context) {
    final playlistName = context.select<CurrentMusicProvider, String>(
      (p) => p.currentTrack?.album ?? '',
    );

    final Widget content = Padding(
      padding: isLandscape
          ? const EdgeInsets.symmetric(horizontal: 2.0, vertical: 0.0)
          : const EdgeInsets.symmetric(horizontal: 8.0, vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: onSnapToMini,
            icon: Icon(FlutterRemix.arrow_down_s_line, color: onSecondary),
            iconSize: isLandscape ? 24.0 : 26.0,
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Playing from",
                  style: TextStyle(
                    color: onSecondary.withValues(alpha: .8),
                    fontSize: 15.0,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                AnimatedSwitcher(
                  duration: NixDurations.medium,
                  switchInCurve: NixCurves.expressiveDecelerated,
                  switchOutCurve: NixCurves.expressiveAccelerated,
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: Text(
                    playlistName,
                    key: ValueKey(playlistName),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 20.0,
                      color: onSecondary.withValues(alpha: .9),
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            onPressed: () {
              final track = context.read<CurrentMusicProvider>().currentTrack;
              if (track == null) return;

              final music = context.read<MusicProvider>();
              final isFav = music.isFavorite(track);

              NixDialog.show(
                context: context,
                title: track.title,
                subtitle: track.artist,
                trackId: track.id,
                children: [
                  NixGroupedSection(
                    children: [
                      buildNixCardItem(
                        context,
                        title: isFav
                            ? "Remove from Favorites"
                            : "Add to Favorites",
                        icon: isFav
                            ? FlutterRemix.heart_3_fill
                            : FlutterRemix.heart_3_line,
                        onTap: () {
                          music.toggleFavorite(track);
                          Navigator.of(context, rootNavigator: true).pop();
                        },
                      ),
                      buildNixCardItem(
                        context,
                        title: "Add to Playlist",
                        icon: FlutterRemix.add_box_line,
                        onTap: () {
                          Navigator.of(context, rootNavigator: true).pop();
                          PlaylistDialogs.showPlaylistPicker(context, track);
                        },
                      ),
                      buildNixCardItem(
                        context,
                        title: "Playback Speed",
                        icon: FlutterRemix.speed_line,
                        onTap: () {
                          Navigator.pop(context);
                          PlaybackSpeedDialog.show(context);
                        },
                      ),
                      buildNixCardItem(
                        context,
                        title: "Skip Silence",
                        icon: FlutterRemix.scissors_cut_line,
                        onTap: () {
                          Navigator.pop(context);
                          SkipSilenceDialog.show(context);
                        },
                      ),
                      buildNixCardItem(
                        context,
                        title:
                            "Sleep Timer${context.read<SleepTimerProvider>().isActive ? ' (${context.read<SleepTimerProvider>().remainingTime?.shortFormat()})' : ''}",
                        icon: FlutterRemix.timer_line,
                        onTap: () {
                          Navigator.of(context, rootNavigator: true).pop();
                          SleepTimerDialog.show(context);
                        },
                      ),
                      buildNixCardItem(
                        context,
                        title: "Track Info",
                        icon: FlutterRemix.information_line,
                        onTap: () {
                          Navigator.of(context, rootNavigator: true).pop();
                          TrackInfoDialog.show(
                            context,
                            title: track.title,
                            artist: track.artist,
                            album: track.album,
                            duration: Duration(
                              milliseconds: track.duration,
                            ).shortFormat(),
                            size: track.size.formatBytes(),
                            filePath: track.uri,
                            trackId: track.id,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              );
            },
            icon: Icon(FlutterRemix.more_fill, color: onSecondary),
            iconSize: isLandscape ? 24.0 : 26.0,
          ),
        ],
      ),
    );

    final Widget body = Transform.translate(
      offset: Offset(0, (1 - bounceProgressValue) * -100),
      child: isLandscape ? content : SafeArea(child: content),
    );

    return Material(
      type: MaterialType.transparency,
      child: Opacity(
        opacity: topRowOpacity >= 0.999 ? 1.0 : topRowOpacity.clamp(0.0, 1.0),
        child: body,
      ),
    );
  }
}
