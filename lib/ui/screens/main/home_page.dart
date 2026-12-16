import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/ui/widgets/tiles/track_card_tile.dart';
import 'package:nix/ui/widgets/tiles/album_card_tile.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:expressive_refresh/expressive_refresh.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/screens/main/controllers/home_controller.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix_design/nix_design.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final HomePageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = HomePageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: brightness == Brightness.dark
              ? SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                )
              : SystemUiOverlayStyle.dark.copyWith(
                  statusBarColor: Colors.transparent,
                ),
          child: Scaffold(
            backgroundColor: colorScheme.surfaceContainer,
            body: ExpressiveRefreshIndicator(
              onRefresh: () => _controller.refreshLibrary(context),
              child: SafeArea(
                bottom: false,
                top: false,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final bool isCompact = PaddingController.isCompactHeight(
                      context,
                    );
                    final double carouselTextExtra = math.max(
                      0.0,
                      MediaQuery.textScalerOf(context).scale(32.0) - 32.0,
                    );
                    final double contentInset =
                        PaddingController.centeredHorizontalInset(
                          availableWidth: constraints.maxWidth,
                          maxContentWidth: 1120.0,
                          minPadding: 12.0,
                        );
                    return CustomScrollView(
                      scrollCacheExtent: const .pixels(600.0),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        // ── SliverAppBar with header ──
                        SliverAppBar(
                          centerTitle: false,
                          systemOverlayStyle: brightness == Brightness.dark
                              ? SystemUiOverlayStyle.light.copyWith(
                                  statusBarColor: Colors.transparent,
                                )
                              : SystemUiOverlayStyle.dark.copyWith(
                                  statusBarColor: Colors.transparent,
                                ),
                          backgroundColor: Colors.transparent,
                          surfaceTintColor: Colors.transparent,
                          elevation: 0,
                          scrolledUnderElevation: 0,
                          pinned: false,
                          floating: false,
                          snap: false,
                          expandedHeight: isCompact ? 76.0 : 120.0,
                          flexibleSpace: FlexibleSpaceBar(
                            titlePadding: EdgeInsets.fromLTRB(
                              contentInset + 8.0,
                              0,
                              contentInset + 8.0,
                              isCompact ? 10.0 : 16.0,
                            ),
                            title: Text(
                              'Home',
                              style: Theme.of(context).textTheme.headlineMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                            ),
                          ),
                        ),

                        SliverMainAxisGroup(
                          slivers: [
                            // ── Recently Played ──
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: contentInset,
                                ),
                                child: NixSectionHeader(
                                  title: 'Recently Played',
                                  topPadding: isCompact ? 6 : 12,
                                  onShowAll: () =>
                                      _controller.openRecentlyListened(context),
                                ),
                              ),
                            ),
                            Selector<MusicProvider, List<Track>>(
                              selector: (_, p) => p.recentlyPlayed.tracks,
                              builder: (context, tracks, _) {
                                if (tracks.isEmpty) {
                                  return SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: contentInset + 12.0,
                                        vertical: 12.0,
                                      ),
                                      child: const Text('No recents yet'),
                                    ),
                                  );
                                }
                                final recentTracks = tracks.take(10).toList();
                                return SliverToBoxAdapter(
                                  child: SizedBox(
                                    height: 215 + carouselTextExtra,

                                    child: NixListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      enableContainer: false,
                                      enableNeighbourSquish: false,
                                      padding: EdgeInsets.zero,
                                      gap: 0.0,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: recentTracks.length,
                                      itemBuilder: (context, index) {
                                        final track = recentTracks[index];
                                        return Padding(
                                          padding:
                                              PaddingController.getHorizontalListPadding(
                                                index: index,
                                                length: recentTracks.length,
                                                outer: contentInset,
                                              ),
                                          child: SizedBox(
                                            width: 161.0,
                                            child: GestureDetector(
                                              onTap: () =>
                                                  _controller.playRecentTrack(
                                                    context,
                                                    track,
                                                    tracks,
                                                  ),
                                              child: TrackCardTile(
                                                track: track,
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),

                            // ── Albums ──
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: contentInset,
                                ),
                                child: NixSectionHeader(
                                  title: 'Albums',
                                  topPadding: isCompact ? 20 : 32,
                                  onShowAll: () =>
                                      _controller.openAlbums(context),
                                ),
                              ),
                            ),
                            Selector<MusicProvider, List<Album>>(
                              selector: (_, p) => p.albums,
                              builder: (context, albums, _) {
                                if (albums.isEmpty) {
                                  return SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: contentInset + 12.0,
                                        vertical: 12.0,
                                      ),
                                      child: const Text('No albums found.'),
                                    ),
                                  );
                                }
                                final albumFirstTrackId = context
                                    .read<MusicProvider>()
                                    .albumFirstTrackId;
                                final recentAlbums = albums.take(10).toList();
                                return SliverToBoxAdapter(
                                  child: SizedBox(
                                    height: 213 + carouselTextExtra,
                                    child: NixListView.builder(
                                      scrollDirection: Axis.horizontal,
                                      enableContainer: false,
                                      enableNeighbourSquish: false,
                                      padding: EdgeInsets.zero,
                                      gap: 0.0,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: recentAlbums.length,
                                      itemBuilder: (context, index) {
                                        final album = recentAlbums[index];
                                        final firstTrackId =
                                            albumFirstTrackId[album.title];
                                        return Padding(
                                          padding:
                                              PaddingController.getHorizontalListPadding(
                                                index: index,
                                                length: recentAlbums.length,
                                                outer: contentInset,
                                              ),
                                          child: SizedBox(
                                            width: 160.0,
                                            child: AlbumCardTile(
                                              title: album.title,
                                              subtitle: album.artist,
                                              firstTrackId: firstTrackId,
                                              onTap: () =>
                                                  _controller.openAlbumDetails(
                                                    context,
                                                    album.title,
                                                    album.artist,
                                                  ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                );
                              },
                            ),

                            // ── Songs ──
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                  horizontal: contentInset,
                                ),
                                child: NixSectionHeader(
                                  title: 'Songs',
                                  topPadding: isCompact ? 20 : 32,
                                  onShowAll: () =>
                                      _controller.openAllSongs(context),
                                ),
                              ),
                            ),
                            Selector<
                              MusicProvider,
                              (bool, String?, List<Track>)
                            >(
                              selector: (_, p) =>
                                  (p.isLoading, p.error, p.tracks),
                              builder: (context, data, _) {
                                final isLoading = data.$1;
                                final error = data.$2;
                                final tracks = data.$3;

                                if (isLoading) {
                                  return const SliverToBoxAdapter(
                                    child: Padding(
                                      padding: EdgeInsets.all(24.0),
                                      child: Center(
                                        child: LoadingIndicatorM3E(),
                                      ),
                                    ),
                                  );
                                }
                                if (tracks.isEmpty) {
                                  return SliverToBoxAdapter(
                                    child: Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Center(
                                        child: Text(error ?? 'No tracks found'),
                                      ),
                                    ),
                                  );
                                }
                                final previewTracks = tracks.take(6).toList();
                                return NixSliverList.builder(
                                  enableContainer: false,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: contentInset,
                                  ),
                                  gap: 2.5,
                                  outerItemRadius: 16.0,
                                  itemCount: previewTracks.length,
                                  itemBuilder: (context, index) {
                                    final track = previewTracks[index];
                                    return M3ETrackTile(
                                      key: ValueKey(
                                        'home_track_${track.id}_$index',
                                      ),
                                      track: track,
                                      playlistContext: tracks,
                                      index: index,
                                      totalCount: previewTracks.length,
                                      isFirst: index == 0,
                                      isLast: index == previewTracks.length - 1,
                                    );
                                  },
                                );
                              },
                            ),
                          ],
                        ),
                        const NixBottomSpacer.sliver(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
