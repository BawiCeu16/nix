import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix_design/nix_design.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:nix/ui/widgets/common/nix_action_row.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_playlist_cover.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix/ui/screens/music/controllers/playlists_controller.dart';
import 'package:nix/ui/controllers/padding_controller.dart';

class PlaylistViewPage extends StatefulWidget {
  final String playlistName;
  final String? playlistId;

  const PlaylistViewPage({
    super.key,
    this.playlistName = "Unknown Playlist",
    this.playlistId,
  });

  @override
  State<PlaylistViewPage> createState() => _PlaylistViewPageState();
}

class _PlaylistViewPageState extends State<PlaylistViewPage> {
  late final PlaylistsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlaylistsPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final bool isSystemPlaylist =
            widget.playlistId == "recently_played" ||
            widget.playlistName == "Recently Listened" ||
            widget.playlistId == "favorites" ||
            widget.playlistName == "Favorites" ||
            widget.playlistId == "top_played" ||
            widget.playlistName == "Top Listened";

        final Playlist pl = context.select<MusicProvider, Playlist>((music) {
          if (widget.playlistId == "recently_played" ||
              widget.playlistName == "Recently Listened") {
            return music.recentlyPlayed;
          }
          if (widget.playlistId == "favorites" ||
              widget.playlistName == "Favorites") {
            return music.favorites;
          }
          if (widget.playlistId == "top_played" ||
              widget.playlistName == "Top Listened") {
            return music.topPlayed;
          }
          return music.playlists.firstWhere(
            (p) => p.id == widget.playlistId || p.name == widget.playlistName,
            orElse: () => music.playlists.first,
          );
        });

        final tracks = pl.tracks;

        if (tracks.isEmpty && isSystemPlaylist) {
          return Scaffold(
            backgroundColor: colorScheme.surfaceContainer,
            appBar: AppBar(
              title: Text(widget.playlistName),
              backgroundColor: colorScheme.surfaceContainer,
              scrolledUnderElevation: 0,
              centerTitle: true,
            ),
            body: const SafeArea(
              child: NixEmptyState(
                icon: FlutterRemix.music_2_line,
                title: "No tracks here yet",
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final Size mediaSize = MediaQuery.sizeOf(context);
              final EdgeInsets safePad = MediaQuery.paddingOf(context);
              final bool isLandscape = mediaSize.width > mediaSize.height;
              final double safeHeight = math.max(
                0.0,
                constraints.maxHeight - safePad.top,
              );
              final double coverSize = !isLandscape
                  ? 300.0
                  : (safeHeight < 550.0
                        ? (safeHeight * 0.34).clamp(110.0, 150.0)
                        : (safeHeight * 0.36).clamp(180.0, 260.0));

              return NestedScrollView(
                floatHeaderSlivers: true,
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverAppBar(
                      title: Text(widget.playlistName),
                      backgroundColor: colorScheme.surfaceContainer,
                      scrolledUnderElevation: 0,
                      centerTitle: true,
                      pinned: false,
                      floating: true,
                      snap: true,
                      forceElevated: innerBoxIsScrolled,
                      actions: [
                        IconButton(
                          icon: const Icon(FlutterRemix.edit_line),
                          onPressed: () =>
                              PlaylistDialogs.showPlaylistActionDialog(
                                context,
                                initialName: widget.playlistName,
                                playlistId: widget.playlistId,
                              ),
                        ),
                      ],
                    ),
                  ];
                },
                body: PaddingController.centeredResponsiveBody(
                  maxContentWidth: 880.0,
                  minPadding: 12.0,
                  builder: (context, padding) {
                    if (tracks.isEmpty) {
                      return const SafeArea(
                        top: false,
                        bottom: false,
                        child: NixEmptyState(
                          icon: FlutterRemix.music_2_line,
                          title: 'No tracks here yet',
                        ),
                      );
                    }
                    return NixScrollbar(
                      child: CustomScrollView(
                        scrollCacheExtent: const .pixels(600.0),
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          SliverToBoxAdapter(
                            child: NixPageHeader(
                              title: pl.name,
                              subtitle: '${tracks.length} Tracks',
                              artworkSize: isLandscape ? coverSize : null,
                              customArtwork: NixPlaylistCover(
                                playlist: pl,
                                size: coverSize,
                                radius: isLandscape ? 16 : 24,
                              ),
                              actionRow: NixActionRow(
                                playLabel: 'Play',
                                onShuffle: () =>
                                    _controller.shufflePlaylist(context, pl),
                                onPlay: () =>
                                    _controller.playPlaylist(context, pl),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.only(
                              left: padding.left,
                              right: padding.right,
                            ),
                            sliver: isSystemPlaylist
                                ? _buildPlaylistTrackSliver(
                                    pl: pl,
                                    tracks: tracks,
                                  )
                                : SliverToBoxAdapter(
                                    child: _buildPlaylistTrackList(
                                      context: context,
                                      pl: pl,
                                      tracks: tracks,
                                      isSystemPlaylist: isSystemPlaylist,
                                    ),
                                  ),
                          ),
                          const NixBottomSpacer.sliver(
                            key: ValueKey('padding'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  void _handleReorder(
    BuildContext context,
    String playlistId,
    int oldIndex,
    int newIndex,
    int trackCount,
  ) {
    final isDownward = oldIndex < newIndex;
    _controller.reorderPlaylistTracks(
      context: context,
      playlistId: playlistId,
      oldIndex: oldIndex + 1,
      newIndex: isDownward ? newIndex + 2 : newIndex + 1,
      totalTracksCount: isDownward ? trackCount + 1 : trackCount,
    );
  }

  Widget _buildPlaylistTrackSliver({
    required Playlist pl,
    required List<Track> tracks,
  }) {
    return NixSliverList.builder(
      enableContainer: false,
      padding: EdgeInsets.zero,
      gap: 2.5,
      outerItemRadius: 16.0,
      itemCount: tracks.length,
      itemBuilder: (context, trackIndex) {
        final track = tracks[trackIndex];
        return M3ETrackTile(
          key: ValueKey('${pl.id}_${track.id}_${identityHashCode(track)}'),
          track: track,
          playlistContext: tracks,
          isFirst: trackIndex == 0,
          isLast: trackIndex == tracks.length - 1,
          index: trackIndex,
          totalCount: tracks.length,
        );
      },
    );
  }

  Widget _buildPlaylistTrackList({
    required BuildContext context,
    required Playlist pl,
    required List<Track> tracks,
    required bool isSystemPlaylist,
  }) {
    return NixListView.builder(
      enableContainer: false,
      padding: EdgeInsets.zero,
      gap: 2.5,
      outerItemRadius: 16.0,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      reorderable: !isSystemPlaylist,
      buildDefaultDragHandles: !isSystemPlaylist,
      reorderTrigger: !isSystemPlaylist
          ? NixReorderTrigger.both
          : NixReorderTrigger.disabled,
      onReorder: (oldIndex, newIndex) {
        if (isSystemPlaylist) return;
        _handleReorder(context, pl.id, oldIndex, newIndex, tracks.length);
      },
      itemCount: tracks.length,
      itemBuilder: (context, trackIndex) {
        final track = tracks[trackIndex];
        return M3ETrackTile(
          key: ValueKey('${pl.id}_${track.id}_${identityHashCode(track)}'),
          track: track,
          playlistContext: tracks,
          isFirst: trackIndex == 0,
          isLast: trackIndex == tracks.length - 1,
          index: trackIndex,
          totalCount: tracks.length,
          onRemove: !isSystemPlaylist
              ? () => _controller.removeTrackFromPlaylist(
                  context: context,
                  playlistId: pl.id,
                  track: track,
                )
              : null,
        );
      },
    );
  }
}
