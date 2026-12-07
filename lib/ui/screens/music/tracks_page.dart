import 'package:flutter/material.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/ui/widgets/common/m3e_track_list.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/ui/widgets/common/nix_refreshable_list.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix/ui/screens/music/controllers/tracks_controller.dart';
import 'package:nix/ui/widgets/common/nix_sort_widget.dart';

class TracksPage extends StatefulWidget {
  final String title;
  final List<Track> Function() tracksSource;

  const TracksPage({
    super.key,
    required this.title,
    required this.tracksSource,
  });

  @override
  State<TracksPage> createState() => _TracksPageState();
}

class _TracksPageState extends State<TracksPage> {
  late final TracksPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TracksPageController();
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
        final rawTracks = widget.tracksSource();
        final sortedTracks = _controller.getSortedTracks(rawTracks);

        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: NestedScrollView(
            floatHeaderSlivers: true,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  title: Text(widget.title),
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
                    NixSortWidget<TrackSort>(
                      currentSort: _controller.sort,
                      isAscending: _controller.isAscending,
                      onSortSelected: _controller.setSort,
                      onToggleOrder: _controller.toggleOrder,
                      items: const [
                        NixSortMenuItem(value: TrackSort.title, label: 'Title'),
                        NixSortMenuItem(
                          value: TrackSort.artist,
                          label: 'Artist',
                        ),
                        NixSortMenuItem(value: TrackSort.album, label: 'Album'),
                        NixSortMenuItem(
                          value: TrackSort.duration,
                          label: 'Duration',
                        ),
                        NixSortMenuItem(
                          value: TrackSort.dateAdded,
                          label: 'Date Added',
                        ),
                      ],
                    ),
                  ],
                ),
              ];
            },
            body: PaddingController.centeredResponsiveBody(
              minPadding: 12.0,
              top: 4.0,
              bottom: 4.0,
              builder: (context, padding) => NixRefreshableList(
                isEmpty: sortedTracks.isEmpty,
                onRefresh: () async =>
                    await context.read<MusicProvider>().scanDevice(),
                emptyState: const NixEmptyState(
                  icon: FlutterRemix.music_2_line,
                  title: "No tracks available",
                ),
                child: NixScrollbar(
                  child: M3ETrackList(
                    tracks: sortedTracks,
                    playlistContext: sortedTracks,
                    decoration: M3ETrackList.defaultDecoration.copyWith(
                      margin: padding,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
