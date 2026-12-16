import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix_design/nix_design.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/ui/widgets/tiles/album_card_tile.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:nix/ui/widgets/common/nix_action_row.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';
import 'package:nix/ui/widgets/common/nix_refreshable_list.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/cd_widget.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix/ui/screens/music/controllers/albums_controller.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/widgets/common/nix_sort_widget.dart';

class AlbumsPage extends StatefulWidget {
  const AlbumsPage({super.key});

  @override
  State<AlbumsPage> createState() => _AlbumsPageState();
}

class _AlbumsPageState extends State<AlbumsPage> {
  late final AlbumsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AlbumsPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: NestedScrollView(
            floatHeaderSlivers: true,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  title: const Text('Albums'),
                  centerTitle: true,
                  backgroundColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainer,
                  scrolledUnderElevation: 0,
                  // 1. Allow the app bar to hide completely off-screen
                  pinned: false,
                  // 2. Make it reappear immediately when scrolling back up
                  floating: true,
                  // 3. (Optional) Snaps the bar fully open/closed without stuttering
                  snap: true,
                  forceElevated: innerBoxIsScrolled,
                  actions: [
                    NixSortWidget<AlbumSort>(
                      currentSort: _controller.sort,
                      isAscending: _controller.isAscending,
                      onSortSelected: _controller.setSort,
                      onToggleOrder: _controller.toggleOrder,
                      items: const [
                        NixSortMenuItem(
                          value: AlbumSort.name,
                          label: 'Album Name',
                        ),
                        NixSortMenuItem(
                          value: AlbumSort.artist,
                          label: 'Artist Name',
                        ),
                        NixSortMenuItem(
                          value: AlbumSort.trackCount,
                          label: 'Track Count',
                        ),
                      ],
                    ),
                  ],
                ),
              ];
            },
            body: PaddingController.centeredResponsiveBody(
              maxContentWidth: 1400.0,
              minPadding: 16.0,
              top: 16.0,
              builder: (context, padding) {
                context.select<CurrentMusicProvider, bool>(
                  (p) => p.showMiniPlayer,
                );
                final EdgeInsets gridPadding = padding.copyWith(
                  bottom: NixBottomSpacer.calculateHeight(context),
                );
                return Consumer<MusicProvider>(
                  builder: (context, music, child) {
                    final sortedAlbums = _controller.getSortedAlbums(
                      music.albums,
                    );

                    return NixRefreshableList(
                      isEmpty: sortedAlbums.isEmpty,
                      onRefresh: () async => await music.scanDevice(),
                      emptyState: const NixEmptyState(
                        icon: FlutterRemix.disc_line,
                        title: "No albums found",
                      ),
                      child: NixScrollbar(
                        child: GridView.builder(
                          scrollCacheExtent: const .pixels(600.0),
                          padding: gridPadding,
                          physics: const AlwaysScrollableScrollPhysics(
                            parent: BouncingScrollPhysics(),
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 200.0,
                                childAspectRatio: 0.72,
                                crossAxisSpacing: 12.0,
                                mainAxisSpacing: 12.0,
                              ),
                          itemCount: sortedAlbums.length,
                          itemBuilder: (context, index) {
                            final album = sortedAlbums[index];
                            final firstTrackId =
                                music.albumFirstTrackId[album.title];
                            return AlbumCardTile(
                              title: album.title,
                              subtitle: album.artist,
                              firstTrackId: firstTrackId,
                              onTap: () => _controller.openAlbumDetails(
                                context,
                                album.title,
                                album.artist,
                              ),
                            );
                          },
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class AlbumTracksPage extends StatefulWidget {
  final String albumTitle;
  final String albumArtist;

  const AlbumTracksPage({
    super.key,
    required this.albumTitle,
    required this.albumArtist,
  });

  @override
  State<AlbumTracksPage> createState() => _AlbumTracksPageState();
}

class _AlbumTracksPageState extends State<AlbumTracksPage> {
  late final AlbumsPageController _controller;
  CDCoverState _cdState = CDCoverState.closed;
  Timer? _cdTimer;

  @override
  void initState() {
    super.initState();
    _controller = AlbumsPageController();
    _cdTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _cdState = CDCoverState.halfOpen;
        });
      }
    });
  }

  @override
  void dispose() {
    _cdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildCdWidget({
    required BuildContext context,
    required int? firstTrackId,
    required bool isPlaying,
    required double size,
    required bool useCdArtworkStyle,
    required bool splitCdWhenHalfOpen,
    required bool rotateCdWhenPlaying,
    required double cdRotationSpeed,
  }) {
    if (useCdArtworkStyle) {
      return Hero(
        tag: 'album_cd_${widget.albumTitle}',
        child: NixCustomizableCDWidget(
          size: size,
          state: _cdState,
          splitWhenHalfOpen: splitCdWhenHalfOpen,
          isSpinning: false,
          rotateSpeed: cdRotationSpeed,
          seedId: widget.albumTitle,
          onTap: () {
            setState(() {
              _cdState = _cdState == CDCoverState.halfOpen
                  ? CDCoverState.closed
                  : CDCoverState.halfOpen;
            });
          },
          coverImage: Stack(
            fit: StackFit.expand,
            children: [
              NixArtwork(
                id: firstTrackId ?? 0,
                type: ArtworkType.AUDIO,
                fit: BoxFit.cover,
              ),
              Transform.scale(
                scale: 1.15,
                child: Image.asset(
                  'assets/cd_effects/cd_cover.png',
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
          discImage: NixArtwork(
            id: firstTrackId ?? 0,
            type: ArtworkType.AUDIO,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    if (firstTrackId != null) {
      return NixArtwork(
        id: firstTrackId,
        type: ArtworkType.AUDIO,
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(16),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useCdArtworkStyle = context.select<SettingsProvider, bool>(
      (s) => s.useCdArtworkStyle,
    );
    final splitCdWhenHalfOpen = context.select<SettingsProvider, bool>(
      (s) => s.splitCdWhenHalfOpen,
    );
    final rotateCdWhenPlaying = context.select<SettingsProvider, bool>(
      (s) => s.rotateCdWhenPlaying,
    );
    final cdRotationSpeed = context.select<SettingsProvider, double>(
      (s) => s.cdRotationSpeed,
    );

    final isPlaying = context.select<CurrentMusicProvider, bool>(
      (p) => p.isPlaying && p.currentTrack?.album == widget.albumTitle,
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final tracks = music.tracks
                  .where((t) => t.album == widget.albumTitle)
                  .toList();
              final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  if (!isWide) {
                    final Widget cdWidget = _buildCdWidget(
                      context: context,
                      firstTrackId: firstTrackId,
                      isPlaying: isPlaying,
                      size: 220,
                      useCdArtworkStyle: useCdArtworkStyle,
                      splitCdWhenHalfOpen: splitCdWhenHalfOpen,
                      rotateCdWhenPlaying: rotateCdWhenPlaying,
                      cdRotationSpeed: cdRotationSpeed,
                    );

                    return NestedScrollView(
                      floatHeaderSlivers: true,
                      headerSliverBuilder: (context, innerBoxIsScrolled) {
                        return [
                          SliverAppBar(
                            title: Text(widget.albumTitle),
                            backgroundColor: Theme.of(
                              context,
                            ).colorScheme.surfaceContainer,
                            scrolledUnderElevation: 0,
                            centerTitle: true,
                            pinned: false,
                            floating: true,
                            snap: true,
                            forceElevated: innerBoxIsScrolled,
                          ),
                        ];
                      },
                      body: NixScrollbar(
                        child: CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: NixPageHeader(
                                title: widget.albumTitle,
                                subtitle:
                                    '${widget.albumArtist} • ${tracks.length} Tracks',
                                customArtwork: cdWidget,
                                actionRow: NixActionRow(
                                  playLabel: 'Play',
                                  onShuffle: () => _controller.shuffleAlbum(
                                    context,
                                    tracks,
                                    widget.albumTitle,
                                  ),
                                  onPlay: () {
                                    if (tracks.isNotEmpty) {
                                      _controller.playAlbumTrack(
                                        context,
                                        tracks.first,
                                        tracks,
                                        widget.albumTitle,
                                      );
                                    }
                                  },
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              sliver: _buildAlbumTracksList(tracks),
                            ),
                            const NixBottomSpacer.sliver(),
                          ],
                        ),
                      ),
                    );
                  }

                  // Landscape 2-column split view (>= 600px)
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

                  final cdWidget = _buildCdWidget(
                    context: context,
                    firstTrackId: firstTrackId,
                    isPlaying: isPlaying,
                    size: artworkSize,
                    useCdArtworkStyle: useCdArtworkStyle,
                    splitCdWhenHalfOpen: splitCdWhenHalfOpen,
                    rotateCdWhenPlaying: rotateCdWhenPlaying,
                    cdRotationSpeed: cdRotationSpeed,
                  );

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
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: BackButton(),
                                ),
                                NixPageHeader(
                                  title: widget.albumTitle,
                                  subtitle:
                                      '${widget.albumArtist} • ${tracks.length} Tracks',
                                  customArtwork: cdWidget,
                                  artworkSize: artworkSize,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  actionRow: NixActionRow(
                                    playLabel: "Play",
                                    onShuffle: () => _controller.shuffleAlbum(
                                      context,
                                      tracks,
                                      widget.albumTitle,
                                    ),
                                    onPlay: () {
                                      if (tracks.isNotEmpty) {
                                        _controller.playAlbumTrack(
                                          context,
                                          tracks.first,
                                          tracks,
                                          widget.albumTitle,
                                        );
                                      }
                                    },
                                  ),
                                ),
                                const NixBottomSpacer(),
                              ],
                            ),
                          ),
                        ),
                        const VerticalDivider(width: 1, thickness: 0.5),
                        // Right Column: Independent Scrollable Tracklist
                        Expanded(
                          child: tracks.isEmpty
                              ? const Center(
                                  child: NixEmptyState(
                                    icon: FlutterRemix.disc_line,
                                    title: "No tracks found",
                                  ),
                                )
                              : LayoutBuilder(
                                  builder: (context, rightConstraints) =>
                                      NixScrollbar(
                                        child: CustomScrollView(
                                          physics:
                                              const BouncingScrollPhysics(),
                                          slivers: [
                                            SliverPadding(
                                              padding:
                                                  PaddingController.centeredHorizontalPadding(
                                                    availableWidth:
                                                        rightConstraints
                                                            .maxWidth,
                                                    maxContentWidth: 880.0,
                                                    minPadding: 12.0,
                                                  ),
                                              sliver: _buildAlbumTracksList(
                                                tracks,
                                              ),
                                            ),
                                            const NixBottomSpacer.sliver(),
                                          ],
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

  Widget _buildAlbumTracksList(List<dynamic> rawTracks) {
    final tracks = rawTracks.cast<Track>();
    return NixSliverList.builder(
      enableContainer: false,
      padding: EdgeInsets.zero,
      gap: 2.5,
      outerItemRadius: 16.0,
      itemCount: tracks.length,
      itemBuilder: (context, index) {
        final track = tracks[index];
        return M3ETrackTile(
          key: ValueKey('album_track_${track.id}_$index'),
          track: track,
          playlistContext: tracks,
          isFirst: index == 0,
          isLast: index == tracks.length - 1,
          index: index,
          totalCount: tracks.length,
        );
      },
    );
  }
}
