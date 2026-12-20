import 'package:material_ui/material_ui.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart' show NixSliverList, NixListItem;
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/buttons/expressive_button.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_playlist_cover.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/playlist_view_page.dart';
import 'package:nix/ui/widgets/tiles/nix_choice_chip.dart';
import 'package:nix/ui/screens/main/controllers/search_controller.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final SearchPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SearchPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final int librarySig = context.select<MusicProvider, int>(
      (p) =>
          identityHashCode(p.tracks) ^
          identityHashCode(p.playlists) ^
          identityHashCode(p.artists) ^
          identityHashCode(p.albums),
    );
    final music = context.read<MusicProvider>();
    _controller.syncLibrarySignature(music, librarySig);
    final searchHistory = context.select<SettingsProvider, List<String>>(
      (s) => s.searchHistory,
    );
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
            resizeToAvoidBottomInset: false,
            body: SafeArea(
              bottom: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bool isCompact = PaddingController.isCompactHeight(
                    context,
                  );
                  final EdgeInsets barPadding =
                      PaddingController.centeredHorizontalPadding(
                        availableWidth: constraints.maxWidth,
                        maxContentWidth: 840.0,
                        minPadding: 16.0,
                      );
                  final EdgeInsets listPadding =
                      PaddingController.centeredHorizontalPadding(
                        availableWidth: constraints.maxWidth,
                        maxContentWidth: 840.0,
                        minPadding: 12.0,
                      );
                  return NixScrollbar(
                    child: CustomScrollView(
                      scrollCacheExtent: const .pixels(600.0),
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      slivers: [
                        SliverAppBar(
                          centerTitle: true,
                          systemOverlayStyle: brightness == Brightness.dark
                              ? SystemUiOverlayStyle.light.copyWith(
                                  statusBarColor: Colors.transparent,
                                )
                              : SystemUiOverlayStyle.dark.copyWith(
                                  statusBarColor: Colors.transparent,
                                ),
                          floating: false,
                          snap: false,
                          scrolledUnderElevation: 0,
                          elevation: 0,
                          backgroundColor: Colors.transparent,
                          expandedHeight: isCompact ? 8 : 30,
                          bottom: PreferredSize(
                            preferredSize: const Size.fromHeight(60),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                barPadding.left,
                                0,
                                barPadding.right,
                                isCompact ? 8 : 20,
                              ),
                              child: SearchBar(
                                backgroundColor: WidgetStatePropertyAll(
                                  colorScheme.surface,
                                ),
                                elevation: const WidgetStatePropertyAll(0),
                                controller: _controller.searchInputController,
                                hintText: "Search",
                                textInputAction: TextInputAction.search,
                                leading: const Padding(
                                  padding: EdgeInsets.only(left: 8.0),
                                  child: Icon(FlutterRemix.search_line),
                                ),
                                trailing: [
                                  if (_controller
                                      .searchInputController
                                      .text
                                      .isNotEmpty)
                                    IconButton(
                                      icon: const Icon(FlutterRemix.close_line),
                                      onPressed: () =>
                                          _controller.clearSearch(music),
                                    ),
                                ],
                                onChanged: (val) =>
                                    _controller.onSearchChanged(val, music),
                                onSubmitted: (val) => _controller.submitSearch(
                                  val,
                                  context.read<SettingsProvider>(),
                                ),
                              ),
                            ),
                          ),
                        ),

                        // Filter chips shown when searching
                        if (_controller.searchInputController.text.isNotEmpty)
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                padding: barPadding,
                                child: Row(
                                  children: [
                                    NixChoiceChip<SearchFilter>(
                                      label: 'Tracks',
                                      value: SearchFilter.tracks,
                                      groupValue: _controller.selectedFilter,
                                      onChanged: (val) =>
                                          _controller.setFilter(val),
                                      isFirst: true,
                                    ),
                                    const SizedBox(width: 4),
                                    NixChoiceChip<SearchFilter>(
                                      label: 'Artists',
                                      value: SearchFilter.artists,
                                      groupValue: _controller.selectedFilter,
                                      onChanged: (val) =>
                                          _controller.setFilter(val),
                                    ),
                                    const SizedBox(width: 4),
                                    NixChoiceChip<SearchFilter>(
                                      label: 'Playlists',
                                      value: SearchFilter.playlists,
                                      groupValue: _controller.selectedFilter,
                                      onChanged: (val) =>
                                          _controller.setFilter(val),
                                    ),
                                    const SizedBox(width: 4),
                                    NixChoiceChip<SearchFilter>(
                                      label: 'Albums',
                                      value: SearchFilter.albums,
                                      groupValue: _controller.selectedFilter,
                                      onChanged: (val) =>
                                          _controller.setFilter(val),
                                      isLast: true,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),

                        // Results or placeholder
                        if (_controller.searchInputController.text.isEmpty)
                          searchHistory.isEmpty
                              ? const SliverFillRemaining(
                                  hasScrollBody: false,
                                  child: SizedBox.shrink(),
                                )
                              : SliverPadding(
                                  padding: barPadding,
                                  sliver: SliverList(
                                    delegate: SliverChildListDelegate([
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            "Recent",
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  color: colorScheme
                                                      .onSurfaceVariant,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          TextButton(
                                            onPressed: () => NixDialog.show(
                                              title: "Clear Search History?",
                                              children: [
                                                Builder(
                                                  builder: (dialogContext) {
                                                    return Row(
                                                      children: [
                                                        Expanded(
                                                          child: ExpressiveToneButton(
                                                            onPressed: () =>
                                                                Navigator.of(
                                                                  dialogContext,
                                                                  rootNavigator:
                                                                      true,
                                                                ).pop(),
                                                            child: const Text(
                                                              "Cancel",
                                                            ),
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                          width: 8,
                                                        ),
                                                        Expanded(
                                                          child: ExpressiveButton(
                                                            onPressed: () {
                                                              context
                                                                  .read<
                                                                    SettingsProvider
                                                                  >()
                                                                  .clearSearchHistory();
                                                              Navigator.of(
                                                                dialogContext,
                                                                rootNavigator:
                                                                    true,
                                                              ).pop();
                                                            },
                                                            child: const Text(
                                                              "Clear",
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    );
                                                  },
                                                ),
                                              ],
                                              context: context,
                                            ),
                                            child: const Text("Clear All"),
                                          ),
                                        ],
                                      ),
                                      NixGroupedSection(
                                        enableAppearAnimation: true,
                                        children: searchHistory.map((query) {
                                          return NixListItem(
                                            key: ValueKey('history_$query'),
                                            backgroundColor:
                                                colorScheme.surface,
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 16,
                                                  vertical: 8,
                                                ),
                                            onTap: () => _controller.setQuery(
                                              query,
                                              music,
                                              context.read<SettingsProvider>(),
                                            ),
                                            onLongPress: () {
                                              NixDialog.show(
                                                context: context,
                                                title: "Delete Search?",
                                                subtitle:
                                                    "Remove '$query' from history?",
                                                children: [
                                                  Builder(
                                                    builder: (dialogContext) {
                                                      return Row(
                                                        children: [
                                                          Expanded(
                                                            child: ExpressiveToneButton(
                                                              onPressed: () =>
                                                                  Navigator.of(
                                                                    dialogContext,
                                                                    rootNavigator:
                                                                        true,
                                                                  ).pop(),
                                                              child: const Text(
                                                                "Cancel",
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                            width: 8,
                                                          ),
                                                          Expanded(
                                                            child: ExpressiveButton(
                                                              onPressed: () {
                                                                context
                                                                    .read<
                                                                      SettingsProvider
                                                                    >()
                                                                    .removeSearchQuery(
                                                                      query,
                                                                    );
                                                                Navigator.of(
                                                                  dialogContext,
                                                                  rootNavigator:
                                                                      true,
                                                                ).pop();
                                                              },
                                                              child: const Text(
                                                                "Delete",
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      );
                                                    },
                                                  ),
                                                ],
                                              );
                                            },
                                            leading: Icon(
                                              FlutterRemix.history_line,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                            title: Text(
                                              query,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                color: colorScheme.onSurface,
                                              ),
                                            ),
                                            trailing: IconButton(
                                              icon: const Icon(
                                                FlutterRemix.arrow_left_up_line,
                                                size: 18,
                                              ),
                                              onPressed: () =>
                                                  _controller.setQuery(
                                                    query,
                                                    music,
                                                    context
                                                        .read<
                                                          SettingsProvider
                                                        >(),
                                                  ),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                      const NixBottomSpacer(),
                                    ]),
                                  ),
                                )
                        else if (_controller.isCurrentFilterEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                "No results found.",
                                style: TextStyle(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          )
                        else if (_controller.selectedFilter ==
                            SearchFilter.tracks) ...[
                          NixSliverList.builder(
                            enableContainer: false,
                            padding: listPadding,
                            gap: 2.5,
                            outerItemRadius: 16.0,
                            itemCount: _controller.searchResults.length,
                            itemBuilder: (context, index) {
                              final track = _controller.searchResults[index];
                              return M3ETrackTile(
                                key: ValueKey(
                                  'search_track_${track.id}_$index',
                                ),
                                track: track,
                                playlistContext: _controller.searchResults,
                                index: index,
                                totalCount: _controller.searchResults.length,
                                isFirst: index == 0,
                                isLast:
                                    index ==
                                    _controller.searchResults.length - 1,
                              );
                            },
                          ),
                          const NixBottomSpacer.sliver(),
                        ] else if (_controller.selectedFilter ==
                            SearchFilter.artists) ...[
                          NixSliverList.builder(
                            enableContainer: false,
                            padding: listPadding,
                            gap: 2.5,
                            outerItemRadius: 16.0,
                            itemCount: _controller.searchArtists.length,
                            itemBuilder: (context, index) {
                              final artist = _controller.searchArtists[index];
                              final firstTrackId =
                                  music.getFirstTrackIdForArtist(artist.name) ??
                                  0;

                              return NixListItem(
                                key: ValueKey('search_artist_${artist.id}'),
                                backgroundColor: colorScheme.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => ArtistTracksPage(
                                        artistName: artist.name,
                                      ),
                                    ),
                                  );
                                },
                                leading: NixArtwork(
                                  id: firstTrackId,
                                  type: ArtworkType.AUDIO,
                                  width: 48,
                                  height: 48,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                title: Text(
                                  artist.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  '${artist.numberOfTracks} tracks • ${artist.numberOfAlbums} albums',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Icon(
                                  FlutterRemix.arrow_right_s_line,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              );
                            },
                          ),
                          const NixBottomSpacer.sliver(),
                        ] else if (_controller.selectedFilter ==
                            SearchFilter.playlists) ...[
                          NixSliverList.builder(
                            enableContainer: false,
                            padding: listPadding,
                            gap: 2.5,
                            outerItemRadius: 16.0,
                            itemCount: _controller.searchPlaylists.length,
                            itemBuilder: (context, index) {
                              final playlist =
                                  _controller.searchPlaylists[index];

                              return NixListItem(
                                key: ValueKey('search_playlist_${playlist.id}'),
                                backgroundColor: colorScheme.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => PlaylistViewPage(
                                        playlistName: playlist.name,
                                        playlistId: playlist.id,
                                      ),
                                    ),
                                  );
                                },
                                leading: NixPlaylistCover(
                                  playlist: playlist,
                                  size: 48,
                                ),
                                title: Text(
                                  playlist.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  '${playlist.tracks.length} tracks',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Icon(
                                  FlutterRemix.arrow_right_s_line,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              );
                            },
                          ),
                          const NixBottomSpacer.sliver(),
                        ] else if (_controller.selectedFilter ==
                            SearchFilter.albums) ...[
                          NixSliverList.builder(
                            enableContainer: false,
                            padding: listPadding,
                            gap: 2.5,
                            outerItemRadius: 16.0,
                            itemCount: _controller.searchAlbums.length,
                            itemBuilder: (context, index) {
                              final album = _controller.searchAlbums[index];
                              final firstTrackId =
                                  music.albumFirstTrackId[album.title] ?? 0;

                              return NixListItem(
                                key: ValueKey('search_album_${album.id}'),
                                backgroundColor: colorScheme.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => AlbumTracksPage(
                                        albumTitle: album.title,
                                        albumArtist: album.artist,
                                      ),
                                    ),
                                  );
                                },
                                leading: NixArtwork(
                                  id: firstTrackId,
                                  type: ArtworkType.AUDIO,
                                  width: 48,
                                  height: 48,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                title: Text(
                                  album.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                subtitle: Text(
                                  '${album.artist} • ${album.numOfSongs} songs',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                trailing: Icon(
                                  FlutterRemix.arrow_right_s_line,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              );
                            },
                          ),
                          const NixBottomSpacer.sliver(),
                        ],
                      ],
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
