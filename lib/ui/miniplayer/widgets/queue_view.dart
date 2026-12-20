import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:m3e_floating_toolbar/m3e_floating_toolbar.dart';
import 'package:nix/core/haptic_utils.dart';
import 'package:nix/core/motion.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/widgets/common/nix_empty_state.dart';
import 'package:nix/ui/widgets/common/nix_scrollbar.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class QueueView extends StatefulWidget {
  final double queueProgressValue;
  final Animation<double>? sheetAnimation;
  final double maxOffset;
  final double topInset;
  final ScrollController? controller;
  final VoidCallback? onReorderBegin;
  final VoidCallback? onReorderEnd;
  final VoidCallback? onClose;

  const QueueView({
    super.key,
    required this.queueProgressValue,
    this.sheetAnimation,
    required this.maxOffset,
    required this.topInset,
    this.controller,
    this.onReorderBegin,
    this.onReorderEnd,
    this.onClose,
  });

  @override
  State<QueueView> createState() => _QueueViewState();
}

class _QueueViewState extends State<QueueView> {
  final ValueNotifier<({bool show, bool above})> _scrollButtonState =
      ValueNotifier<({bool show, bool above})>((show: false, above: true));
  final ValueNotifier<bool> _toolbarExpanded = ValueNotifier<bool>(false);
  int? _lastScrolledTrackId;
  bool _didAutoScrollForOpen = false;
  bool _isQueueVisible = false;
  CurrentMusicProvider? _currentMusicRef;
  List<Track>? _cachedTracksRef;
  int? _cachedPlayingId;
  int _cachedPlayingIndex = -1;
  List<Track>? _cachedOccurrenceTracksRef;
  List<int> _cachedOccurrences = const [];

  double get _currentQueueProgress => widget.sheetAnimation != null
      ? (widget.sheetAnimation!.value - 1.0).clamp(0.0, 1.0)
      : widget.queueProgressValue.clamp(0.0, 1.0);

  @override
  void initState() {
    super.initState();
    _isQueueVisible = _currentQueueProgress > 0.001;
    widget.sheetAnimation?.addListener(_onSheetAnimationChanged);
    widget.controller?.addListener(_scrollListener);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _currentMusicRef = context.read<CurrentMusicProvider>();
        _currentMusicRef!.addListener(_trackChangeListener);
      }
    });
  }

  void _onSheetAnimationChanged() {
    if (!mounted) return;
    final double p = _currentQueueProgress;
    final bool visible = p > 0.001;
    if (visible != _isQueueVisible) {
      setState(() => _isQueueVisible = visible);
    }
    if (p < 0.2) {
      _didAutoScrollForOpen = false;
    } else if (p >= 0.90 && !_didAutoScrollForOpen) {
      final settings = context.read<SettingsProvider>();
      if (settings.autoScrollQueue) {
        _didAutoScrollForOpen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToCurrentTrack();
        });
      }
    }
  }

  @override
  void dispose() {
    widget.sheetAnimation?.removeListener(_onSheetAnimationChanged);
    widget.controller?.removeListener(_scrollListener);
    _toolbarExpanded.dispose();
    _scrollButtonState.dispose();
    _currentMusicRef?.removeListener(_trackChangeListener);
    _currentMusicRef = null;
    super.dispose();
  }

  void _trackChangeListener() {
    if (!mounted || !_isQueueVisible) return;
    final settings = context.read<SettingsProvider>();
    final currentMusic = _currentMusicRef ?? context.read<CurrentMusicProvider>();
    final currentTrackId = currentMusic.currentTrack?.id;

    // Only auto-scroll if the track has actually changed to avoid Play/Pause loops
    if (_currentQueueProgress >= 0.98 &&
        settings.autoScrollQueue &&
        currentTrackId != _lastScrolledTrackId) {
      _scrollToCurrentTrack();
    }
  }

  void _scrollListener() {
    if (widget.controller == null ||
        !widget.controller!.hasClients ||
        !widget.controller!.position.hasContentDimensions) {
      return;
    }

    final currentMusic = context.read<CurrentMusicProvider>();
    final playing = currentMusic.currentTrack;
    if (playing == null) return;

    final tracks = currentMusic.currentPlaylist?.tracks ?? const <Track>[];
    if (!identical(tracks, _cachedTracksRef) ||
        playing.id != _cachedPlayingId) {
      _cachedTracksRef = tracks;
      _cachedPlayingId = playing.id;
      _cachedPlayingIndex = tracks.indexWhere((s) => s.id == playing.id);
    }
    final currentIndex = _cachedPlayingIndex;
    if (currentIndex < 0) return;

    const double itemTileHeight = 74.0;
    const double headerHeight = 0.0;
    final double viewportHeight = widget.controller!.position.viewportDimension;

    final currentScroll = widget.controller!.offset;
    final itemTop = (currentIndex * itemTileHeight) + headerHeight;
    final itemBottom = itemTop + itemTileHeight;

    // Show button if playing item is off-screen
    final bool isAbove = itemBottom < currentScroll + (itemTileHeight / 2);
    final bool isBelow =
        itemTop > currentScroll + viewportHeight - (itemTileHeight / 2);
    final bool shouldShow = isAbove || isBelow;

    final prev = _scrollButtonState.value;
    if (shouldShow != prev.show || isAbove != prev.above) {
      _scrollButtonState.value = (show: shouldShow, above: isAbove);
    }
  }

  @override
  void didUpdateWidget(covariant QueueView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_scrollListener);
      widget.controller?.addListener(_scrollListener);
    }
    if (oldWidget.sheetAnimation != widget.sheetAnimation) {
      oldWidget.sheetAnimation?.removeListener(_onSheetAnimationChanged);
      widget.sheetAnimation?.addListener(_onSheetAnimationChanged);
      _isQueueVisible = _currentQueueProgress > 0.001;
    }

    if (widget.sheetAnimation != null) return;

    final double progress = _currentQueueProgress;
    if (progress < 0.2) {
      _didAutoScrollForOpen = false;
    } else if (progress >= 0.90 && !_didAutoScrollForOpen) {
      final settings = context.read<SettingsProvider>();
      if (settings.autoScrollQueue) {
        _didAutoScrollForOpen = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _scrollToCurrentTrack();
        });
      }
    }
  }

  void _scrollToCurrentTrack() {
    if (_currentQueueProgress < 0.5) return;
    if (widget.controller == null ||
        !widget.controller!.hasClients ||
        !widget.controller!.position.hasContentDimensions) {
      return;
    }

    final currentMusic = context.read<CurrentMusicProvider>();
    final playing = currentMusic.currentTrack;
    if (playing == null) return;

    final tracks = currentMusic.currentPlaylist?.tracks ?? [];
    final currentIndex = tracks.indexWhere((s) => s.id == playing.id);

    if (currentIndex >= 0) {
      const double itemTileHeight = 74.0;
      const double headerHeight = 0.0;

      final double viewportHeight =
          widget.controller!.position.viewportDimension;

      // Calculate target to position current playing track in exact center of viewport
      final double itemTop = (currentIndex * itemTileHeight) + headerHeight;
      final double itemCenter = itemTop + (itemTileHeight / 2);

      double targetOffset = itemCenter - (viewportHeight / 2);

      // Clamp offset safely within valid scroll bounds [0, maxScrollExtent]
      targetOffset = targetOffset.clamp(
        0.0,
        widget.controller!.position.maxScrollExtent,
      );

      _lastScrolledTrackId = playing.id;
      widget.controller?.animateTo(
        targetOffset,
        duration: NixDurations.medium,
        curve: NixCurves.expressiveDecelerated,
      );
    }
  }

  void _reorderItemCallback(int oldIndex, int newIndex) {
    final settings = context.read<SettingsProvider>();
    final currentMusic = context.read<CurrentMusicProvider>();
    currentMusic.reorderQueue(oldIndex, newIndex);
    HapticUtils.trigger(settings);
  }

  void _removeQueueOccurrence(int trackId, int occurrence, int fallbackIndex) {
    final currentMusic = context.read<CurrentMusicProvider>();
    final tracks = currentMusic.currentPlaylist?.tracks;
    if (tracks == null || tracks.isEmpty) return;
    int seen = 0;
    for (int i = 0; i < tracks.length; i++) {
      if (tracks[i].id == trackId) {
        if (seen == occurrence) {
          currentMusic.removeFromQueue(i);
          return;
        }
        seen++;
      }
    }
    if (fallbackIndex >= 0 && fallbackIndex < tracks.length) {
      currentMusic.removeFromQueue(fallbackIndex);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double clampedProgress = _currentQueueProgress;
    final bool isOffstage =
        widget.sheetAnimation != null ? !_isQueueVisible : clampedProgress <= 0.0;

    if (isOffstage) {
      return const Offstage(offstage: true, child: SizedBox.shrink());
    }

    final musicState = context
        .select<
          CurrentMusicProvider,
          ({Playlist? playlist, int? currentTrackId})
        >(
          (m) => (
            playlist: m.currentPlaylist,
            currentTrackId: m.currentTrack?.id,
          ),
        );
    final currentMusic = context.read<CurrentMusicProvider>();
    final playlist = musicState.playlist;
    final tracks = playlist?.tracks ?? const <Track>[];
    if (!identical(tracks, _cachedTracksRef) ||
        musicState.currentTrackId != _cachedPlayingId) {
      _cachedTracksRef = tracks;
      _cachedPlayingId = musicState.currentTrackId;
      _cachedPlayingIndex = musicState.currentTrackId != null
          ? tracks.indexWhere((t) => t.id == musicState.currentTrackId)
          : -1;
    }
    final playingIndex = _cachedPlayingIndex;

    final queueSettings = context
        .select<
          SettingsProvider,
          ({
            bool isQueueLocked,
            bool showResume,
            ArtworkShape artworkShape,
            NixArtworkQuality artworkQuality,
          })
        >(
          (s) => (
            isQueueLocked: s.isQueueLocked,
            showResume: s.resumeFromPlayedDuration,
            artworkShape: s.artworkShape,
            artworkQuality: s.artworkQuality,
          ),
        );
    final isQueueLocked = queueSettings.isQueueLocked;

    if (!identical(_cachedOccurrenceTracksRef, tracks)) {
      _cachedOccurrenceTracksRef = tracks;
      final Map<int, int> seenTrackIds = <int, int>{};
      _cachedOccurrences = List<int>.generate(tracks.length, (i) {
        final id = tracks[i].id;
        final occ = seenTrackIds[id] ?? 0;
        seenTrackIds[id] = occ + 1;
        return occ;
      });
    }
    final List<int> occurrences = _cachedOccurrences;

    final colorScheme = Theme.of(context).colorScheme;

    final Widget contentBody = SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bool isUltraShort = PaddingController.isCompactHeight(
            context,
            threshold: 350.0,
          );
          final double topPadding =
              widget.topInset + (isUltraShort ? 24.0 : 56.0);
          return Padding(
            padding: PaddingController.centeredHorizontalPadding(
              availableWidth: constraints.maxWidth,
              maxContentWidth: 820.0,
              minPadding: 0.0,
              top: topPadding,
            ),
            child: RepaintBoundary(
              child: ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(30.0),
                  topRight: Radius.circular(30.0),
                ),
                child: Container(
                  color: colorScheme.surfaceContainer,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Drag Handle Pill
                      Center(
                        child: Container(
                          margin: const EdgeInsets.only(top: 10, bottom: 6),
                          height: 4,
                          width: 40,
                          decoration: BoxDecoration(
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: .4,
                            ),
                            borderRadius: BorderRadius.circular(100.0),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          20.0,
                          2.0,
                          20.0,
                          10.0,
                        ),
                        child: Row(
                          children: [
                            Text(
                              'Queue',
                              style: TextStyle(
                                fontSize: 22.0,
                                fontWeight: FontWeight.w700,
                                color: colorScheme.onSurface,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const Spacer(),
                            if (tracks.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10.0,
                                  vertical: 4.0,
                                ),
                                decoration: BoxDecoration(
                                  color: colorScheme.surface,
                                  borderRadius: BorderRadius.circular(100.0),
                                ),
                                child: Text(
                                  '${tracks.length} ${tracks.length == 1 ? 'track' : 'tracks'}',
                                  style: TextStyle(
                                    fontSize: 12.0,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Lazily virtualized Scrollable Queue List
                      Expanded(
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ValueListenableBuilder<bool>(
                              valueListenable: _toolbarExpanded,
                              builder: (context, isExpanded, scrollChild) {
                                return M3EFloatingToolbarVerticalNestedScroll(
                                  expanded: isExpanded,
                                  onExpand: () => _toolbarExpanded.value = true,
                                  onCollapse: () =>
                                      _toolbarExpanded.value = false,
                                  child: scrollChild!,
                                );
                              },
                              child: NixScrollbar(
                                controller: widget.controller,
                                child: NixListView.builder(
                                  controller: widget.controller,
                                  enableContainer: false,
                                  enableAppearAnimation: false,
                                  enableItemTransitions: true,
                                  transitionStyle: NixListTransitionStyle.nix,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12.0,
                                  ),
                                  scrollPadding: const EdgeInsets.only(
                                    top: 4.0,
                                    bottom: 104.0,
                                  ),
                                  gap: 2.5,
                                  outerItemRadius: 16.0,
                                  shrinkWrap: false,
                                  physics: widget.sheetAnimation != null ||
                                          clampedProgress > 0.5
                                      ? const BouncingScrollPhysics(
                                          parent:
                                              AlwaysScrollableScrollPhysics(),
                                        )
                                      : const NeverScrollableScrollPhysics(),
                                      emptyPlaceholder: const Center(
                                        child: Padding(
                                          padding: EdgeInsets.only(
                                            bottom: 84.0,
                                          ),
                                          child: NixEmptyState(
                                            icon: FlutterRemix.play_list_line,
                                            title: 'Queue is empty',
                                            subtitle:
                                                'Play a song to build your up-next queue.',
                                          ),
                                        ),
                                      ),
                                      reorderable: !isQueueLocked,
                                      buildDefaultDragHandles: false,
                                      reorderTrigger: isQueueLocked
                                          ? NixReorderTrigger.disabled
                                          : NixReorderTrigger.handleOnly,
                                      playingIndex: playingIndex >= 0
                                          ? playingIndex
                                          : null,
                                      onReorderStart: (_) =>
                                          widget.onReorderBegin?.call(),
                                      onReorderEnd: () =>
                                          widget.onReorderEnd?.call(),
                                      onReorder: (oldIndex, newIndex) {
                                        if (isQueueLocked) return;
                                        widget.onReorderEnd?.call();
                                        _reorderItemCallback(
                                          oldIndex,
                                          newIndex,
                                        );
                                      },
                                      itemCount: tracks.length,
                                      itemBuilder: (itemContext, index) {
                                        final track = tracks[index];
                                        final occ = occurrences[index];
                                        final isNowPlaying =
                                            musicState.currentTrackId ==
                                            track.id;
                                        final itemColorScheme = Theme.of(
                                          itemContext,
                                        ).colorScheme;

                                        return NixListItem(
                                          key: ValueKey(
                                            'queue_${track.id}_$occ',
                                          ),
                                          isPlaying: isNowPlaying,
                                          backgroundColor:
                                              itemColorScheme.surface,
                                          activeBackgroundColor:
                                              itemColorScheme.primaryContainer,
                                          showEqualizerWhenPlaying: false,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 10.0,
                                                vertical: 8.0,
                                              ),
                                          swipeDirection:
                                              NixSwipeDirection.leftOnly,
                                          rightAction: NixSwipeAction(
                                            actionType:
                                                NixSwipeActionType.dismiss,
                                            emailStyle: true,
                                            centeredIcon: true,
                                            backgroundColor:
                                                itemColorScheme.errorContainer,
                                            foregroundColor: itemColorScheme
                                                .onErrorContainer,
                                            icon: const Icon(
                                              FlutterRemix.delete_bin_line,
                                            ),
                                            onTriggered: () =>
                                                _removeQueueOccurrence(
                                                  track.id,
                                                  occ,
                                                  index,
                                                ),
                                          ),
                                          onTap: () {
                                            currentMusic.playTrack(
                                              track,
                                              playlist: playlist,
                                            );
                                            HapticUtils.selection(
                                              context.read<SettingsProvider>(),
                                            );
                                          },
                                          leading: M3EArtworkLeading(
                                            trackId: track.id,
                                            isPlaying: isNowPlaying,
                                            shape: queueSettings.artworkShape,
                                            quality:
                                                queueSettings.artworkQuality,
                                          ),
                                          title: Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: isNowPlaying
                                                  ? FontWeight.bold
                                                  : FontWeight.w500,
                                              color: isNowPlaying
                                                  ? itemColorScheme
                                                        .onPrimaryContainer
                                                  : itemColorScheme.onSurface,
                                            ),
                                          ),
                                          subtitle: NixTrackSubtitle(
                                            track: track,
                                            isNowPlaying: isNowPlaying,
                                            showResumeOverride:
                                                queueSettings.showResume,
                                          ),
                                          trailing: isQueueLocked
                                              ? IconButton(
                                                  key: const ValueKey(
                                                    'locked_more',
                                                  ),
                                                  icon: Icon(
                                                    FlutterRemix.more_2_fill,
                                                    color: isNowPlaying
                                                        ? itemColorScheme
                                                              .onPrimaryContainer
                                                        : itemColorScheme
                                                              .onSurfaceVariant,
                                                    size: 20,
                                                  ),
                                                  onPressed: () =>
                                                      M3ETrackTile.showTrackMenu(
                                                        context,
                                                        track,
                                                        showGoToOptions: false,
                                                      ),
                                                )
                                              : null,
                                          reorderHandle: isQueueLocked
                                              ? null
                                              : NixReorderHandle(
                                                  key: const ValueKey(
                                                    'unlocked_handle',
                                                  ),
                                                  index: index,
                                                  padding: const EdgeInsets.all(
                                                    12.0,
                                                  ),
                                                  child: Icon(
                                                    FlutterRemix.menu_line,
                                                    color: isNowPlaying
                                                        ? itemColorScheme
                                                              .onPrimaryContainer
                                                        : itemColorScheme
                                                              .onSurfaceVariant,
                                                    size: 20,
                                                  ),
                                                ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                // Floating Toolbar
                                Positioned(
                                  bottom: 24,
                                  left: 0,
                                  right: 0,
                                  child: Center(
                                    child: ValueListenableBuilder<bool>(
                                      valueListenable: _toolbarExpanded,
                                      builder: (context, isToolbarExpanded, _) {
                                        return M3EHorizontalFloatingToolbar(
                                          expanded: isToolbarExpanded,
                                          tooltip: 'Queue Options',
                                      decoration: M3EFloatingToolbarDecoration(
                                        expandedShadowElevation: 0,
                                        collapsedShadowElevation: 0,
                                        colors: M3EFloatingToolbarColors(
                                          toolbarContainerColor: Theme.of(
                                            context,
                                          ).colorScheme.primaryContainer,
                                          toolbarContentColor: Theme.of(
                                            context,
                                          ).colorScheme.onPrimaryContainer,
                                          fabContainerColor: Theme.of(
                                            context,
                                          ).colorScheme.primaryContainer,
                                          fabContentColor: Theme.of(
                                            context,
                                          ).colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                      content: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            onPressed: () {
                                              context
                                                  .read<SettingsProvider>()
                                                  .setIsQueueLocked(
                                                    !isQueueLocked,
                                                  );
                                            },
                                            icon: Icon(
                                              isQueueLocked
                                                  ? FlutterRemix.lock_line
                                                  : FlutterRemix
                                                        .lock_unlock_line,
                                            ),
                                            tooltip: isQueueLocked
                                                ? 'Unlock Queue'
                                                : 'Lock Queue',
                                          ),

                                          ValueListenableBuilder<
                                            ({bool show, bool above})
                                          >(
                                            valueListenable: _scrollButtonState,
                                            builder: (context, btnState, _) {
                                              return SingleMotionBuilder(
                                                value: btnState.show ? 1.0 : 0.0,
                                                motion:
                                                    NixSprings.lyricsLineHighlight,
                                                builder: (
                                                  context,
                                                  revealT,
                                                  _,
                                                ) {
                                                  final double clampedT =
                                                      revealT.clamp(0.0, 1.0);
                                                  if (clampedT <= 0.01 &&
                                                      !btnState.show) {
                                                    return const SizedBox
                                                        .shrink();
                                                  }
                                                  return ClipRect(
                                                    child: Align(
                                                      widthFactor: clampedT,
                                                      child: Opacity(
                                                        opacity: clampedT,
                                                        child: Transform.scale(
                                                          scale:
                                                              0.7 +
                                                              0.3 * revealT,
                                                          child: Padding(
                                                            padding:
                                                                const EdgeInsets.only(
                                                                  left: 8.0,
                                                                ),
                                                            child: IconButton(
                                                              alignment:
                                                                  Alignment
                                                                      .center,
                                                              onPressed:
                                                                  _scrollToCurrentTrack,
                                                              icon: Icon(
                                                                btnState.above
                                                                    ? FlutterRemix
                                                                          .arrow_up_line
                                                                    : FlutterRemix
                                                                          .arrow_down_line,
                                                              ),
                                                              tooltip:
                                                                  'Scroll to playing',
                                                            ),
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  );
                                                },
                                              );
                                            },
                                          ),
                                          IconButton(
                                            onPressed: () =>
                                                widget.onClose?.call(),
                                            icon: const Icon(
                                              FlutterRemix.arrow_down_s_line,
                                            ),
                                            tooltip: 'Close Queue',
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (widget.sheetAnimation != null) {
      return AnimatedBuilder(
        animation: widget.sheetAnimation!,
        child: contentBody,
        builder: (context, child) {
          final double p = _currentQueueProgress;
          if (p <= 0.001) {
            return const Offstage(offstage: true, child: SizedBox.shrink());
          }
          return Transform.translate(
            offset: Offset(0, (1 - p) * widget.maxOffset),
            child: child,
          );
        },
      );
    }

    return Transform.translate(
      offset: Offset(0, (1 - clampedProgress) * widget.maxOffset),
      child: contentBody,
    );
  }
}
