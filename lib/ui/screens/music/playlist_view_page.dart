import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:m3e_segmented_list/m3e_segmented_list.dart';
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
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              Playlist? pl;
              bool isSystemPlaylist = false;

              if (widget.playlistId == "recently_played" ||
                  widget.playlistName == "Recently Listened") {
                pl = music.recentlyPlayed;
                isSystemPlaylist = true;
              } else if (widget.playlistId == "favorites" ||
                  widget.playlistName == "Favorites") {
                pl = music.favorites;
                isSystemPlaylist = true;
              } else if (widget.playlistId == "top_played" ||
                  widget.playlistName == "Top Listened") {
                pl = music.topPlayed;
                isSystemPlaylist = true;
              } else {
                pl = music.playlists.firstWhere(
                  (p) =>
                      p.id == widget.playlistId ||
                      p.name == widget.playlistName,
                  orElse: () => music.playlists.first,
                );
              }

              final tracks = List<Track>.from(pl.tracks);

              if (tracks.isEmpty && isSystemPlaylist) {
                return const NixEmptyState(
                  icon: FlutterRemix.music_2_line,
                  title: "No tracks here yet",
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  if (!isWide) {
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
                      body: NixScrollbar(
                        child: ReorderableListView.builder(
                          scrollCacheExtent: const .pixels(600.0),
                          buildDefaultDragHandles: !isSystemPlaylist,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          physics: const BouncingScrollPhysics(),
                          itemCount: tracks.length + 2,
                          onReorderItem: (oldIndex, newIndex) {
                            if (isSystemPlaylist || pl == null) {
                              return;
                            }
                            if (oldIndex < 1 || oldIndex > tracks.length) {
                              return;
                            }
                            final bool isDownward = oldIndex < newIndex;
                            _controller.reorderPlaylistTracks(
                              context: context,
                              playlistId: pl.id,
                              oldIndex: oldIndex,
                              newIndex: isDownward ? newIndex + 1 : newIndex,
                              totalTracksCount: isDownward
                                  ? tracks.length + 1
                                  : tracks.length,
                            );
                          },
                          proxyDecorator: (child, index, animation) =>
                              Material(color: Colors.transparent, child: child),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Column(
                                key: const ValueKey('header'),
                                children: [
                                  NixPageHeader(
                                    title: pl!.name,
                                    subtitle: "${tracks.length} Tracks",
                                    customArtwork: NixPlaylistCover(
                                      playlist: pl,
                                      size: 300,
                                      radius: 24,
                                    ),
                                    actionRow: NixActionRow(
                                      playLabel: "Play",
                                      onShuffle: () => _controller
                                          .shufflePlaylist(context, pl!),
                                      onPlay: () => _controller.playPlaylist(
                                        context,
                                        pl!,
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }

                            if (index == tracks.length + 1) {
                              return const NixBottomSpacer(
                                key: ValueKey('padding'),
                              );
                            }

                            final trackIndex = index - 1;
                            final track = tracks[trackIndex];
                            final isFirst = trackIndex == 0;
                            final isLast = trackIndex == tracks.length - 1;

                            final Widget tile = M3ETrackTile(
                              track: track,
                              playlistContext: tracks,
                              isFirst: isFirst,
                              isLast: isLast,
                              index: trackIndex,
                              totalCount: tracks.length,
                            );

                            if (!isSystemPlaylist) {
                              return Dismissible(
                                key: ValueKey('${pl!.id}_${track.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: EdgeInsets.only(
                                    bottom: isLast ? 0.0 : 2.5,
                                  ),
                                  padding: const EdgeInsets.only(right: 24),
                                  alignment: Alignment.centerRight,
                                  decoration: BoxDecoration(
                                    color: colorScheme.errorContainer,
                                    borderRadius: calculateSegmentedItemRadius(
                                      position: calculateSegmentedItemPosition(
                                        trackIndex,
                                        tracks.length,
                                      ),
                                      outerRadius: 16.0,
                                      innerRadius: 5.0,
                                    ),
                                  ),
                                  child: Icon(
                                    FlutterRemix.delete_bin_line,
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                                onDismissed: (_) =>
                                    _controller.removeTrackFromPlaylist(
                                      context: context,
                                      playlistId: pl!.id,
                                      track: track,
                                    ),
                                child: tile,
                              );
                            }

                            return Container(
                              key: ValueKey('track_${track.id}'),
                              child: tile,
                            );
                          },
                        ),
                      ),
                    );
                  }

                  // 2-column landscape split view (>= 600px)
                  final double leftWidth = (constraints.maxWidth * 0.38).clamp(
                    260.0,
                    320.0,
                  );
                  final double maxArtworkSize = math.max(
                    130.0,
                    leftWidth - 40.0,
                  );
                  final double artworkSize = math
                      .min(maxArtworkSize, constraints.maxHeight * 0.56)
                      .clamp(130.0, 280.0);

                  return SafeArea(
                    top: false,
                    bottom: false,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Column: Artwork, Info, Actions
                        SizedBox(
                          width: leftWidth,
                          height: double.infinity,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const BackButton(),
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
                                NixPageHeader(
                                  title: pl!.name,
                                  subtitle: "${tracks.length} Tracks",
                                  customArtwork: NixPlaylistCover(
                                    playlist: pl,
                                    size: artworkSize,
                                    radius: 20,
                                  ),
                                  artworkSize: artworkSize,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  actionRow: NixActionRow(
                                    playLabel: "Play",
                                    onShuffle: () => _controller
                                        .shufflePlaylist(context, pl!),
                                    onPlay: () =>
                                        _controller.playPlaylist(context, pl!),
                                  ),
                                ),
                                const NixBottomSpacer(),
                              ],
                            ),
                          ),
                        ),

                        // Vertical divider between columns
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.3,
                          ),
                        ),

                        // Right Column: Reorderable Tracklist
                        Expanded(
                          child: tracks.isEmpty
                              ? const Center(
                                  child: NixEmptyState(
                                    icon: FlutterRemix.music_2_line,
                                    title: "No tracks here yet",
                                  ),
                                )
                              : LayoutBuilder(
                                  builder: (context, rightConstraints) =>
                                      NixScrollbar(
                                    child: ReorderableListView.builder(
                                      scrollCacheExtent: const .pixels(600.0),
                                      buildDefaultDragHandles:
                                          !isSystemPlaylist,
                                      padding:
                                          PaddingController.centeredHorizontalPadding(
                                            availableWidth:
                                                rightConstraints.maxWidth,
                                            maxContentWidth: 880.0,
                                            minPadding: 12.0,
                                          ),
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: tracks.length,
                                    footer: const NixBottomSpacer(
                                      key: ValueKey('padding'),
                                    ),
                                    onReorderItem: (oldIndex, newIndex) {
                                      if (isSystemPlaylist || pl == null) {
                                        return;
                                      }
                                      final bool isDownward =
                                          oldIndex < newIndex;
                                      _controller.reorderPlaylistTracks(
                                        context: context,
                                        playlistId: pl.id,
                                        oldIndex: oldIndex + 1,
                                        newIndex: isDownward
                                            ? newIndex + 2
                                            : newIndex + 1,
                                        totalTracksCount: isDownward
                                            ? tracks.length + 1
                                            : tracks.length,
                                      );
                                    },
                                    proxyDecorator: (child, index, animation) =>
                                        Material(
                                          color: Colors.transparent,
                                          child: child,
                                        ),
                                    itemBuilder: (context, trackIndex) {
                                      final track = tracks[trackIndex];
                                      final isFirst = trackIndex == 0;
                                      final isLast =
                                          trackIndex == tracks.length - 1;

                                      final Widget tile = M3ETrackTile(
                                        track: track,
                                        playlistContext: tracks,
                                        isFirst: isFirst,
                                        isLast: isLast,
                                        index: trackIndex,
                                        totalCount: tracks.length,
                                      );

                                      if (!isSystemPlaylist) {
                                        return Dismissible(
                                          key: ValueKey(
                                            '${pl!.id}_${track.id}',
                                          ),
                                          direction:
                                              DismissDirection.endToStart,
                                          background: Container(
                                            margin: EdgeInsets.only(
                                              bottom: isLast ? 0.0 : 2.5,
                                            ),
                                            padding: const EdgeInsets.only(
                                              right: 24,
                                            ),
                                            alignment: Alignment.centerRight,
                                            decoration: BoxDecoration(
                                              color: colorScheme.errorContainer,
                                              borderRadius:
                                                  calculateSegmentedItemRadius(
                                                    position:
                                                        calculateSegmentedItemPosition(
                                                          trackIndex,
                                                          tracks.length,
                                                        ),
                                                    outerRadius: 16.0,
                                                    innerRadius: 5.0,
                                                  ),
                                            ),
                                            child: Icon(
                                              FlutterRemix.delete_bin_line,
                                              color:
                                                  colorScheme.onErrorContainer,
                                            ),
                                          ),
                                          onDismissed: (_) => _controller
                                              .removeTrackFromPlaylist(
                                                context: context,
                                                playlistId: pl!.id,
                                                track: track,
                                              ),
                                          child: tile,
                                        );
                                      }

                                      return Container(
                                        key: ValueKey('track_${track.id}'),
                                        child: tile,
                                      );
                                    },
                                  ),
                                ),
                                ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
