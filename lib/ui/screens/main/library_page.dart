import 'package:material_ui/material_ui.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_refreshable_list.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/screens/main/controllers/library_controller.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});

  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late final LibraryPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = LibraryPageController();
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
          appBar: AppBar(
            title: const Text('Library'),
            centerTitle: true,
            scrolledUnderElevation: 0,
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
            elevation: 0,
          ),
          body: PaddingController.centeredResponsiveBody(
            top: 8.0,
            builder: (context, padding) => Consumer<MusicProvider>(
              builder: (context, music, child) {
                return NixRefreshableList(
                  onRefresh: () => _controller.refreshLibrary(context),
                  child: ListView(
                    padding: padding,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    children: [
                      // Primary Library Categories
                      NixGroupedSection(
                        children: [
                          buildNixCardItem(
                            context,
                            title: 'Playlists',
                            icon: FlutterRemix.play_list_line,
                            onTap: () => _controller.openPlaylists(context),
                          ),
                          buildNixCardItem(
                            context,
                            title: 'Artists',
                            icon: FlutterRemix.user_4_line,
                            onTap: () => _controller.openArtists(context),
                          ),
                          buildNixCardItem(
                            context,
                            title: 'Albums',
                            icon: FlutterRemix.disc_line,
                            onTap: () => _controller.openAlbums(context),
                          ),
                          buildNixCardItem(
                            context,
                            title: 'Songs',
                            icon: FlutterRemix.music_2_line,
                            onTap: () => _controller.openAllTracks(context),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Personal & Activity
                      NixGroupedSection(
                        children: [
                          buildNixCardItem(
                            context,
                            title: 'Favorites',
                            icon: FlutterRemix.heart_3_line,
                            onTap: () => _controller.openFavorites(context),
                          ),
                          buildNixCardItem(
                            context,
                            title: 'Recently Played',
                            icon: FlutterRemix.time_line,
                            onTap: () =>
                                _controller.openRecentlyListened(context),
                          ),
                          buildNixCardItem(
                            context,
                            title: 'Listening Stats',
                            icon: FlutterRemix.bar_chart_line,
                            onTap: () =>
                                _controller.openListeningStats(context),
                          ),
                        ],
                      ),
                      const NixBottomSpacer(),
                    ],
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
