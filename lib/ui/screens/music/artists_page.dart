import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_remix/flutter_remix.dart';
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
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainer,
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
              builder: (context, gridPadding) => Consumer<MusicProvider>(
            builder: (context, music, child) {
              final sortedArtists = _controller.getSortedArtists(music.artists);
              final crossAxisCount = context
                  .watch<SettingsProvider>()
                  .artistGridCrossAxisCount;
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
                            final tracks = music.tracks
                                .where((t) => t.artist == artist.name)
                                .toList();
                            final firstTrackId = tracks.isNotEmpty
                                ? tracks.first.id
                                : null;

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
                                    mainAxisAlignment: MainAxisAlignment.center,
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
                                                      FlutterRemix.user_4_line,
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
                      const SliverToBoxAdapter(child: NixBottomSpacer()),
                    ],
                  ),
                ),
              );
            },
          ),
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
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final tracks = music.tracks
                  .where((t) => t.artist == widget.artistName)
                  .toList();
              final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  if (!isWide) {
                    return NestedScrollView(
                      floatHeaderSlivers: true,
                      headerSliverBuilder: (context, innerBoxIsScrolled) {
                        return [
                          SliverAppBar(
                            title: Text(widget.artistName),
                            backgroundColor:
                                Theme.of(context).colorScheme.surfaceContainer,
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
                        child: ListView.builder(
                          scrollCacheExtent: const .pixels(600.0),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          physics: const BouncingScrollPhysics(),
                          itemCount: tracks.length + 2,
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return NixPageHeader(
                                title: widget.artistName,
                                subtitle: '${tracks.length} Tracks',
                                customArtwork: Hero(
                                  tag: 'artist_artwork_${widget.artistName}',
                                  child: firstTrackId != null
                                      ? NixArtwork(
                                          id: firstTrackId,
                                          type: ArtworkType.AUDIO,
                                          width: 300,
                                          height: 300,
                                          borderRadius:
                                              BorderRadius.circular(1000),
                                        )
                                      : Container(
                                          width: 300,
                                          height: 300,
                                          decoration: BoxDecoration(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.surface,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            FlutterRemix.user_4_line,
                                            size: 100,
                                          ),
                                        ),
                                ),
                                actionRow: NixActionRow(
                                  playLabel: "Play",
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
                              );
                            }

                            if (index == tracks.length + 1) {
                              return const NixBottomSpacer();
                            }

                            final track = tracks[index - 1];
                            return M3ETrackTile(
                              track: track,
                              playlistContext: tracks,
                              isFirst: index == 1,
                              isLast: index == tracks.length,
                              index: index - 1,
                              totalCount: tracks.length,
                            );
                          },
                        ),
                      ),
                    );
                  }

                  // 2-column landscape split view (>= 600px)
                  final theme = Theme.of(context);
                  final colorScheme = theme.colorScheme;

                  final double leftPaneWidth =
                      (constraints.maxWidth * 0.38).clamp(260.0, 300.0);
                  final double maxAvatarSize = math.max(
                    110.0,
                    leftPaneWidth - 44.0,
                  );
                  // Keep compact landscape phones (<550px height) with Play/Shuffle
                  // immediately reachable on-screen; enlarge avatar on bigger screens.
                  final double avatarSize = constraints.maxHeight >= 550.0
                      ? math
                            .min(maxAvatarSize, constraints.maxHeight * 0.44)
                            .clamp(110.0, 256.0)
                      : (constraints.maxHeight * 0.38).clamp(90.0, 150.0);

                  final Widget avatar = Hero(
                    tag: 'artist_artwork_${widget.artistName}',
                    child: firstTrackId != null
                        ? NixArtwork(
                            id: firstTrackId,
                            type: ArtworkType.AUDIO,
                            width: avatarSize,
                            height: avatarSize,
                            borderRadius: BorderRadius.circular(1000),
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
                              size: avatarSize * 0.45,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                  );

                  return SafeArea(
                    top: false,
                    bottom: false,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Pane: Header and playback actions
                        SizedBox(
                          width: leftPaneWidth,
                          height: double.infinity,
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Align(
                                  alignment: Alignment.centerLeft,
                                  child: BackButton(),
                                ),
                                NixPageHeader(
                                  title: widget.artistName,
                                  subtitle: '${tracks.length} Tracks',
                                  customArtwork: avatar,
                                  artworkSize: avatarSize,
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  actionRow: NixActionRow(
                                    playLabel: "Play",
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
                                const NixBottomSpacer(),
                              ],
                            ),
                          ),
                        ),

                        // Vertical divider between columns
                        VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color:
                              colorScheme.outlineVariant.withValues(alpha: 0.3),
                        ),

                        // Right Pane: Track list
                        Expanded(
                          child: tracks.isEmpty
                              ? const Center(
                                  child: NixEmptyState(
                                    icon: FlutterRemix.user_4_line,
                                    title: "No tracks found",
                                  ),
                                )
                              : LayoutBuilder(
                                  builder: (context, rightConstraints) =>
                                      NixScrollbar(
                                    child: ListView.builder(
                                      scrollCacheExtent: const .pixels(600.0),
                                      padding:
                                          PaddingController.centeredHorizontalPadding(
                                            availableWidth:
                                                rightConstraints.maxWidth,
                                            maxContentWidth: 880.0,
                                            minPadding: 16.0,
                                            top: 12.0,
                                            bottom: 12.0,
                                          ),
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: tracks.length + 1,
                                      itemBuilder: (context, index) {
                                        if (index == tracks.length) {
                                          return const NixBottomSpacer();
                                        }
                                        final track = tracks[index];
                                        return M3ETrackTile(
                                          track: track,
                                          playlistContext: tracks,
                                          isFirst: index == 0,
                                          isLast: index == tracks.length - 1,
                                          index: index,
                                          totalCount: tracks.length,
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
