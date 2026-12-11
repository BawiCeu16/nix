import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/screens/music/controllers/playlists_controller.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:nix/ui/widgets/common/nix_playlist_cover.dart';
import 'package:nix/ui/widgets/common/nix_refreshable_list.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class PlaylistsPage extends StatefulWidget {
  const PlaylistsPage({super.key});

  @override
  State<PlaylistsPage> createState() => _PlaylistsPageState();
}

class _PlaylistsPageState extends State<PlaylistsPage> {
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
                  title: const Text('Playlists'),
                  centerTitle: true,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainer,
                  scrolledUnderElevation: 0,
                  pinned: false,
                  floating: true,
                  snap: true,
                  forceElevated: innerBoxIsScrolled,
                  actions: [
                    IconButton(
                      icon: const Icon(FlutterRemix.add_line),
                      tooltip: 'New playlist',
                      onPressed: () => _controller.createNewPlaylist(context),
                    ),
                  ],
                ),
              ];
            },
            body: PaddingController.centeredResponsiveBody(
              top: 8.0,
              bottom: 8.0,
              builder: (context, padding) => Consumer<MusicProvider>(
                builder: (context, music, child) {
                  final playlists = music.playlists;
                  final colorScheme = Theme.of(context).colorScheme;
                  return NixRefreshableList(
                    isEmpty: playlists.isEmpty,
                    onRefresh: () async => await music.scanDevice(),
                    emptyState: NixEmptyState(
                      icon: FlutterRemix.play_list_2_line,
                      title: 'No playlists yet',
                      action: ExpressiveToneButton(
                        onPressed: () => _controller.createNewPlaylist(context),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(FlutterRemix.add_line, size: 20),
                            SizedBox(width: 8),
                            Text('Create Playlist'),
                          ],
                        ),
                      ),
                    ),
                    child: NixScrollbar(
                      child: CustomScrollView(
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: BouncingScrollPhysics(),
                        ),
                        slivers: [
                          NixSliverList.builder(
                            enableContainer: false,
                            padding: padding,
                            gap: 2.5,
                            outerItemRadius: 16.0,
                            itemCount: playlists.length,
                            itemBuilder: (context, index) {
                              final playlist = playlists[index];

                              return NixListItem(
                                key: ValueKey('playlist_${playlist.id}'),
                                backgroundColor: colorScheme.surface,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14.0,
                                  vertical: 10.0,
                                ),
                                swipeDirection: NixSwipeDirection.leftOnly,
                                rightAction: NixSwipeAction(
                                  actionType: NixSwipeActionType.action,
                                  emailStyle: true,
                                  centeredIcon: true,
                                  backgroundColor: colorScheme.errorContainer,
                                  foregroundColor:
                                      colorScheme.onErrorContainer,
                                  icon: const Icon(
                                    FlutterRemix.delete_bin_line,
                                  ),
                                  label: const Text('Delete'),
                                  onTriggered: () =>
                                      _controller.deletePlaylist(
                                        context,
                                        playlist,
                                      ),
                                ),
                                onTap: () => _controller.openPlaylistView(
                                  context,
                                  playlist,
                                ),
                                onLongPress: () {
                                  if (context
                                      .read<SettingsProvider>()
                                      .enableHaptics) {
                                    HapticFeedback.mediumImpact();
                                  }
                                  _controller.showPlaylistMenu(
                                    context,
                                    playlist,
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
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: colorScheme.onSurface,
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
