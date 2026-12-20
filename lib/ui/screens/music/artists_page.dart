import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';

import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:nix/ui/widgets/common/nix_action_row.dart';
import 'package:nix/ui/widgets/common/nix_page_header.dart';
import 'package:nix/ui/widgets/common/nix_refreshable_list.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix/ui/screens/music/controllers/artists_controller.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/widgets/common/nix_sort_widget.dart';

class ArtistsPage extends StatefulWidget {
  const ArtistsPage({super.key});

  @override
  State<ArtistsPage> createState() => _ArtistsPageState();
}

class _ArtistsPageState extends State<ArtistsPage> {
  late final ArtistsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ArtistsPageController();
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
                  title: const Text('Artists'),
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
                    NixSortWidget<ArtistSort>(
                      currentSort: _controller.sort,
                      isAscending: _controller.isAscending,
                      onSortSelected: _controller.setSort,
                      onToggleOrder: _controller.toggleOrder,
                      items: const [
                        NixSortMenuItem(
                          value: ArtistSort.name,
                          label: 'Artist Name',
                        ),
                        NixSortMenuItem(
                          value: ArtistSort.trackCount,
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
              top: 8.0,
              bottom: 8.0,
              builder: (context, gridPadding) {
                final artists = context.select<MusicProvider, List<Artist>>(
                  (p) => p.artists,
                );
                final crossAxisCount = context.select<SettingsProvider, int>(
                  (s) => s.artistGridCrossAxisCount,
                );
                final sortedArtists = _controller.getSortedArtists(artists);
                final screenSize = MediaQuery.sizeOf(context);
                final bool useAdaptiveGrid =
                    screenSize.width > screenSize.height ||
                    screenSize.width >= 600.0;

                final int effectiveColumns = useAdaptiveGrid
                    ? (screenSize.width / 160).round().clamp(3, 8)
                    : crossAxisCount;
                final isDense = effectiveColumns > 2;
                final isVeryDense = effectiveColumns > 3;
                final double gridSpacing = isVeryDense
                    ? 8.0
                    : (isDense ? 12.0 : 16.0);
                final double artworkCacheExtent = isVeryDense
                    ? 120.0
                    : (isDense ? 160.0 : 200.0);

                final gridDelegate = useAdaptiveGrid
                    ? const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 160.0,
                        mainAxisSpacing: 12.0,
                        crossAxisSpacing: 12.0,
                        childAspectRatio: 0.85,
                      )
                    : SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        mainAxisSpacing: gridSpacing,
                        crossAxisSpacing: gridSpacing,
                        childAspectRatio: 0.8,
                      );

                final music = context.read<MusicProvider>();

                return NixRefreshableList(
                  isEmpty: sortedArtists.isEmpty,
                  onRefresh: () async => await music.scanDevice(),
                  emptyState: const NixEmptyState(
                    icon: FlutterRemix.user_4_line,
                    title: "No artists found",
                  ),
                  child: NixScrollbar(
                    child: CustomScrollView(
                      scrollCacheExtent: const .pixels(600.0),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverPadding(
                          padding: gridPadding,
                          sliver: SliverGrid(
                            gridDelegate: gridDelegate,
                            delegate: SliverChildBuilderDelegate((
                              context,
                              index,
                            ) {
                              final double titleSize = isVeryDense
                                  ? 12
                                  : (isDense ? 14 : 16);
                              final double iconSize = isVeryDense
                                  ? 24
                                  : (isDense ? 36 : 48);
                              final double spacerHeight = isDense ? 8 : 12;
                              final double cardPadding = isVeryDense
                                  ? 4.0
                                  : (isDense ? 8.0 : 12.0);

                              final artist = sortedArtists[index];
                              final firstTrackId = music
                                  .getFirstTrackIdForArtist(artist.name);

                              return Card(
                                elevation: 0,
                                margin: EdgeInsets.zero,
                                clipBehavior: Clip.antiAlias,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: InkWell(
                                  onTap: () => _controller.openArtistDetails(
                                    context,
                                    artist.name,
                                  ),
                                  child: Padding(
                                    padding: EdgeInsets.all(cardPadding),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Expanded(
                                          child: AspectRatio(
                                            aspectRatio: 1,
                                            child: Hero(
                                              tag:
                                                  'artist_artwork_${artist.name}',
                                              child: firstTrackId != null
                                                  ? NixArtwork(
                                                      id: firstTrackId,
                                                      type: ArtworkType.AUDIO,
                                                      width: double.infinity,
                                                      height: double.infinity,
                                                      cacheExtent:
                                                          artworkCacheExtent,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            1000,
                                                          ),
                                                    )
                                                  : Container(
                                                      decoration: BoxDecoration(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .primaryContainer,
                                                        shape: BoxShape.circle,
                                                      ),
                                                      child: Icon(
                                                        FlutterRemix
                                                            .user_4_line,
                                                        size: iconSize,
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onPrimaryContainer,
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                        SizedBox(height: spacerHeight),
                                        Text(
                                          artist.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: titleSize,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }, childCount: sortedArtists.length),
                          ),
                        ),
                        const NixBottomSpacer.sliver(),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class ArtistTracksPage extends StatefulWidget {
  final String artistName;

  const ArtistTracksPage({super.key, required this.artistName});

  @override
  State<ArtistTracksPage> createState() => _ArtistTracksPageState();
}

class _ArtistTracksPageState extends State<ArtistTracksPage> {
  late final ArtistsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ArtistsPageController();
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
        final tracks = context.select<MusicProvider, List<Track>>(
          (p) => p.getTracksByArtist(widget.artistName),
        );
        final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: LayoutBuilder(
            builder: (context, constraints) {
              final Size mediaSize = MediaQuery.sizeOf(context);
              final EdgeInsets safePad = MediaQuery.paddingOf(context);
              final bool isLandscape = mediaSize.width > mediaSize.height;
              final double safeHeight = math.max(
                0.0,
                constraints.maxHeight - safePad.top,
              );
              final double avatarSize = !isLandscape
                  ? 300.0
                  : (safeHeight < 550.0
                        ? (safeHeight * 0.34).clamp(110.0, 150.0)
                        : (safeHeight * 0.36).clamp(180.0, 256.0));
              final ColorScheme colorScheme = Theme.of(context).colorScheme;

              return NestedScrollView(
                floatHeaderSlivers: true,
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverAppBar(
                      title: Text(widget.artistName),
                      backgroundColor: colorScheme.surfaceContainer,
                      scrolledUnderElevation: 0,
                      centerTitle: true,
                      pinned: false,
                      floating: true,
                      snap: true,
                      forceElevated: innerBoxIsScrolled,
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
                          icon: FlutterRemix.user_4_line,
                          title: 'No tracks found',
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
                              title: widget.artistName,
                              subtitle: '${tracks.length} Tracks',
                              artworkSize: isLandscape ? avatarSize : null,
                              customArtwork: Hero(
                                tag: 'artist_artwork_${widget.artistName}',
                                child: firstTrackId != null
                                    ? NixArtwork(
                                        id: firstTrackId,
                                        type: ArtworkType.AUDIO,
                                        width: avatarSize,
                                        height: avatarSize,
                                        borderRadius: BorderRadius.circular(
                                          1000,
                                        ),
                                      )
                                    : Container(
                                        width: avatarSize,
                                        height: avatarSize,
                                        decoration: BoxDecoration(
                                          color: colorScheme.surface,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Icon(
                                          FlutterRemix.user_4_line,
                                          size: avatarSize * 0.35,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                              ),
                              actionRow: NixActionRow(
                                playLabel: 'Play',
                                onShuffle: () => _controller.shuffleArtist(
                                  context,
                                  tracks,
                                  widget.artistName,
                                ),
                                onPlay: () {
                                  if (tracks.isNotEmpty) {
                                    _controller.playArtistTrack(
                                      context,
                                      tracks.first,
                                      tracks,
                                      widget.artistName,
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: EdgeInsets.only(
                              left: padding.left,
                              right: padding.right,
                            ),
                            sliver: _buildArtistTracksList(tracks),
                          ),
                          const NixBottomSpacer.sliver(),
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

  Widget _buildArtistTracksList(List<dynamic> rawTracks) {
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
          key: ValueKey('artist_track_${track.id}_$index'),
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
