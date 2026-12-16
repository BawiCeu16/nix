import 'package:material_ui/material_ui.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

/// Reusable track list component backed by [NixListView.builder] and [M3ETrackTile].
class M3ETrackList extends StatelessWidget {
  final List<Track> tracks;
  final ScrollController? controller;
  final ScrollPhysics? physics;
  final List<Track>? playlistContext;
  final void Function(Track track)? onTrackTap;
  final EdgeInsetsGeometry padding;
  final bool includeBottomSpacer;
  final Widget Function(Track track, int index)? trailingBuilder;

  const M3ETrackList({
    super.key,
    required this.tracks,
    this.controller,
    this.physics,
    this.playlistContext,
    this.onTrackTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
    this.includeBottomSpacer = true,
    this.trailingBuilder,
  });

  @override
  Widget build(BuildContext context) {
    final playingTrackId = context.select<CurrentMusicProvider, int?>(
      (p) => p.currentTrack?.id,
    );
    final tileSettings = context
        .select<
          SettingsProvider,
          ({
            bool showSwipe,
            bool showResume,
            ArtworkShape shape,
            NixArtworkQuality quality,
          })
        >(
          (s) => (
            showSwipe: s.trackSwipeAction != TrackSwipeAction.none,
            showResume: s.resumeFromPlayedDuration,
            shape: s.artworkShape,
            quality: s.artworkQuality,
          ),
        );
    final playingIndex = playingTrackId != null
        ? tracks.indexWhere((t) => t.id == playingTrackId)
        : -1;
    final hasBottomSpacer = includeBottomSpacer && tracks.isNotEmpty;

    return NixListView.builder(
      controller: controller,
      physics: physics ?? const BouncingScrollPhysics(),
      enableContainer: false,
      padding: padding,
      gap: 2.5,
      outerItemRadius: 16.0,
      playingIndex: playingIndex >= 0 ? playingIndex : null,
      itemCount: tracks.length + (hasBottomSpacer ? 1 : 0),
      itemBuilder: (context, index) {
        if (hasBottomSpacer && index == tracks.length) {
          return const NixBottomSpacer();
        }
        final track = tracks[index];
        final isLastTrack = index == tracks.length - 1;
        final prevIsPlaying = index > 0 && tracks[index - 1].id == playingTrackId;

        return M3ETrackTile(
          key: ValueKey('m3e_track_${track.id}_$index'),
          track: track,
          playlistContext: playlistContext,
          index: index,
          totalCount: tracks.length,
          isFirst: index == 0,
          isLast: isLastTrack,
          sealBottom: hasBottomSpacer && isLastTrack,
          prevIsPlaying: prevIsPlaying,
          trailing: trailingBuilder?.call(track, index),
          showSwipeOverride: tileSettings.showSwipe,
          resumeFromPlayedDurationOverride: tileSettings.showResume,
          artworkShapeOverride: tileSettings.shape,
          artworkQualityOverride: tileSettings.quality,
          onPressed: onTrackTap != null
              ? () => onTrackTap!(track)
              : () {
                  Playlist? pl;
                  if (playlistContext != null) {
                    pl = Playlist(
                      id: 'queue_${DateTime.now().millisecondsSinceEpoch}',
                      name: 'Queue',
                      tracks: playlistContext!,
                      createdAt: DateTime.now(),
                    );
                  }
                  context.read<CurrentMusicProvider>().playTrack(
                    track,
                    playlist: pl,
                  );
                },
        );
      },
    );
  }
}
