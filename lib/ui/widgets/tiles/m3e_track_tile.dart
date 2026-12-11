import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:nix/core/format.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/artists_page.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix_design/nix_design.dart' hide NixDialog;
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:provider/provider.dart';

/// Segmented track tile built with [NixListItem] from `nix_design`.
class M3ETrackTile extends StatelessWidget {
  final Track track;
  final List<Track>? playlistContext;
  final int? index;
  final int? totalCount;
  final bool isFirst;
  final bool isLast;
  final bool sealBottom;
  final bool prevIsPlaying;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final VoidCallback? onRemove;
  final Widget? trailing;
  final Widget? reorderHandle;
  final bool? showSwipeOverride;
  final bool? resumeFromPlayedDurationOverride;
  final ArtworkShape? artworkShapeOverride;
  final NixArtworkQuality? artworkQualityOverride;

  const M3ETrackTile({
    super.key,
    required this.track,
    this.playlistContext,
    this.index,
    this.totalCount,
    this.isFirst = false,
    this.isLast = false,
    this.sealBottom = false,
    this.prevIsPlaying = false,
    this.onPressed,
    this.onLongPress,
    this.onRemove,
    this.trailing,
    this.reorderHandle,
    this.showSwipeOverride,
    this.resumeFromPlayedDurationOverride,
    this.artworkShapeOverride,
    this.artworkQualityOverride,
  });

  String get _formattedDuration =>
      Duration(milliseconds: track.duration).shortFormat();

  static void handleQueueAction(
    BuildContext context,
    Track track,
    QueueResult result,
    String actionType,
  ) {
    if (!context.mounted) return;
    final currentMusic = context.read<CurrentMusicProvider>();
    String message = '';

    switch (result) {
      case QueueResult.success:
        message = actionType == 'next'
            ? '"${track.title}" will play next'
            : 'Added "${track.title}" to queue';
        context.showSuccessSnackBar(message);
        break;
      case QueueResult.duplicate:
        message =
            '"${track.title}" is already in queue. Want to move it after this track?';
        context.showInfoSnackBar(
          message,
          actionLabel: 'MOVE',
          onAction: () {
            currentMusic.moveTrackToPlayNext(track);
            if (context.mounted) {
              context.showSuccessSnackBar(
                'Moved "${track.title}" to Play Next',
              );
            }
          },
        );
        break;
      case QueueResult.error:
        message = 'Failed to update queue';
        context.showErrorSnackBar(message);
        break;
    }
  }

  static void showTrackMenu(
    BuildContext context,
    Track track, {
    bool showGoToOptions = true,
  }) {
    final music = context.read<MusicProvider>();
    final currentMusic = context.read<CurrentMusicProvider>();
    final isFav = music.isFavorite(track);
    final bool isPlaying = currentMusic.showMiniPlayer;

    NixDialog.show(
      context: context,
      title: track.title,
      subtitle: track.artist,
      trackId: track.id,
      titleAlignment: CrossAxisAlignment.start,
      children: [
        NixGroupedSection(
          children: [
            buildNixCardItem(
              context,
              title: isFav ? 'Remove from Favorites' : 'Add to Favorites',
              icon: isFav
                  ? FlutterRemix.heart_3_fill
                  : FlutterRemix.heart_3_line,
              onTap: () {
                music.toggleFavorite(track);
                Navigator.of(context, rootNavigator: true).pop();
              },
            ),
            buildNixCardItem(
              context,
              title: isPlaying ? 'Play Next' : 'Play Now',
              icon: isPlaying
                  ? FlutterRemix.skip_forward_fill
                  : FlutterRemix.play_fill,
              onTap: () {
                if (isPlaying) {
                  final result = currentMusic.queueNext(track);
                  Navigator.of(context, rootNavigator: true).pop();
                  handleQueueAction(context, track, result, 'next');
                } else {
                  currentMusic.playTrack(track);
                  Navigator.of(context, rootNavigator: true).pop();
                }
              },
            ),
            buildNixCardItem(
              context,
              title: 'Add to Queue',
              icon: FlutterRemix.play_list_add_line,
              onTap: () {
                final result = currentMusic.appendToQueue(track);
                Navigator.of(context, rootNavigator: true).pop();
                handleQueueAction(context, track, result, 'append');
              },
            ),
            buildNixCardItem(
              context,
              title: 'Add to Playlist',
              icon: FlutterRemix.add_box_line,
              onTap: () {
                Navigator.of(context, rootNavigator: true).pop();
                PlaylistDialogs.showPlaylistPicker(context, track);
              },
            ),
            if (showGoToOptions) ...[
              buildNixCardItem(
                context,
                title: 'Go to Artist',
                icon: FlutterRemix.user_4_line,
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ArtistTracksPage(artistName: track.artist),
                    ),
                  );
                },
              ),
              buildNixCardItem(
                context,
                title: 'Go to Album',
                icon: FlutterRemix.disc_line,
                onTap: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AlbumTracksPage(
                        albumTitle: track.album,
                        albumArtist: track.artist,
                      ),
                    ),
                  );
                },
              ),
            ],
            buildNixCardItem(
              context,
              title: 'Track Info',
              icon: FlutterRemix.information_line,
              onTap: () {
                Navigator.of(context, rootNavigator: true).pop();
                TrackInfoDialog.show(
                  context,
                  title: track.title,
                  artist: track.artist,
                  album: track.album,
                  duration: Duration(milliseconds: track.duration).shortFormat(),
                  size: track.size.formatBytes(),
                  filePath: track.uri,
                  trackId: track.id,
                );
              },
            ),
          ],
        ),
      ],
    );
  }

  NixSwipeAction _buildPlayNextAction(
    BuildContext context,
    ColorScheme colorScheme,
    bool isMiniPlayerVisible,
  ) {
    return NixSwipeAction(
      actionType: NixSwipeActionType.action,
      emailStyle: true,
      centeredIcon: true,
      threshold: 0.45,
      backgroundColor: isMiniPlayerVisible
          ? colorScheme.primaryContainer
          : colorScheme.tertiaryContainer,
      foregroundColor: isMiniPlayerVisible
          ? colorScheme.onPrimaryContainer
          : colorScheme.onTertiaryContainer,
      icon: Icon(
        isMiniPlayerVisible
            ? FlutterRemix.skip_forward_fill
            : FlutterRemix.play_fill,
      ),
      label: Text(isMiniPlayerVisible ? 'Play Next' : 'Play Now'),
      onTriggered: () {
        final currentMusic = context.read<CurrentMusicProvider>();
        if (currentMusic.showMiniPlayer) {
          final result = currentMusic.queueNext(track);
          handleQueueAction(context, track, result, 'next');
        } else {
          currentMusic.playTrack(track);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final showSwipe =
        showSwipeOverride ??
        context.select<SettingsProvider, bool>(
          (s) => s.trackSwipeAction != TrackSwipeAction.none,
        );

    return Selector<CurrentMusicProvider, ({bool isPlaying, bool showMini})>(
      selector: (_, p) => (
        isPlaying: p.currentTrack?.id == track.id,
        showMini: showSwipe ? p.showMiniPlayer : false,
      ),
      builder: (context, state, child) {
        final isNowPlaying = state.isPlaying;
        final colorScheme = Theme.of(context).colorScheme;

        final double resolvedOuterRadius =
            NixThemeData.maybeOverrideOf(context)?.listOuterRadius ?? 16.0;

        BorderRadius? explicitBorderRadius;
        if (sealBottom) {
          final topRadius = (isNowPlaying || isFirst || prevIsPlaying)
              ? resolvedOuterRadius
              : NixListPhysics.innerItemRadius;
          explicitBorderRadius = BorderRadius.vertical(
            top: Radius.circular(topRadius),
            bottom: Radius.circular(resolvedOuterRadius),
          );
        }

        return NixListItem(
          key: key ?? ValueKey('track_tile_${track.id}_${index ?? 0}'),
          isPlaying: isNowPlaying,
          backgroundColor: colorScheme.surface,
          activeBackgroundColor: colorScheme.primaryContainer,
          borderRadius: explicitBorderRadius,
          activeBorderRadius: sealBottom
              ? BorderRadius.all(Radius.circular(resolvedOuterRadius))
              : null,
          showEqualizerWhenPlaying: false,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10.0,
            vertical: 8.0,
          ),
          swipeDirection: showSwipe
              ? (onRemove != null
                    ? NixSwipeDirection.both
                    : NixSwipeDirection.rightOnly)
              : (onRemove != null
                    ? NixSwipeDirection.leftOnly
                    : NixSwipeDirection.disabled),
          leftAction: showSwipe
              ? _buildPlayNextAction(context, colorScheme, state.showMini)
              : null,
          rightAction: onRemove != null
              ? NixSwipeAction(
                  actionType: NixSwipeActionType.dismiss,
                  emailStyle: true,
                  centeredIcon: true,
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                  icon: const Icon(FlutterRemix.delete_bin_line),
                  label: const Text('Remove'),
                  onTriggered: onRemove!,
                )
              : null,
          reorderHandle: reorderHandle,
          onTap: () {
            if (onPressed != null) {
              onPressed!();
            } else {
              FocusScope.of(context).requestFocus(FocusNode());
              final currentMusic = context.read<CurrentMusicProvider>();
              Playlist? pl;
              if (playlistContext != null) {
                pl = Playlist(
                  id: 'queue_${DateTime.now().millisecondsSinceEpoch}',
                  name: 'Queue',
                  tracks: playlistContext!,
                  createdAt: DateTime.now(),
                );
              }
              currentMusic.playTrack(track, playlist: pl);
            }
          },
          onLongPress:
              onLongPress ??
              () {
                if (context.read<SettingsProvider>().enableHaptics) {
                  HapticFeedback.mediumImpact();
                }
                TrackInfoDialog.show(
                  context,
                  title: track.title,
                  artist: track.artist,
                  album: track.album,
                  duration: _formattedDuration,
                  size: track.size.formatBytes(),
                  filePath: track.uri,
                  trackId: track.id,
                );
              },
          leading: M3EArtworkLeading(
            trackId: track.id,
            isPlaying: isNowPlaying,
            shape: artworkShapeOverride,
            quality: artworkQualityOverride,
          ),
          title: Text(
            track.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: isNowPlaying ? FontWeight.bold : FontWeight.w500,
              color: isNowPlaying
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurface,
            ),
          ),
          subtitle: NixTrackSubtitle(
            track: track,
            isNowPlaying: isNowPlaying,
            showResumeOverride: resumeFromPlayedDurationOverride,
          ),
          trailing:
              trailing ??
              IconButton(
                icon: Icon(
                  FlutterRemix.more_2_fill,
                  color: isNowPlaying
                      ? colorScheme.onPrimaryContainer
                      : colorScheme.onSurfaceVariant,
                  size: 20,
                ),
                onPressed: () => M3ETrackTile.showTrackMenu(context, track),
              ),
        );
      },
    );
  }
}

/// Shared subtitle widget rendering artist + formatted/resumed duration.
class NixTrackSubtitle extends StatelessWidget {
  final Track track;
  final bool isNowPlaying;
  final double fontSize;
  final bool? showResumeOverride;

  const NixTrackSubtitle({
    super.key,
    required this.track,
    required this.isNowPlaying,
    this.fontSize = 14,
    this.showResumeOverride,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final showResume =
        showResumeOverride ??
        context.select<SettingsProvider, bool>(
          (s) => s.resumeFromPlayedDuration,
        );
    final durationStr = Duration(milliseconds: track.duration).shortFormat();
    final textStyle = TextStyle(
      fontSize: fontSize,
      color: isNowPlaying
          ? colorScheme.onPrimaryContainer.withValues(alpha: 0.8)
          : colorScheme.onSurfaceVariant,
    );

    if (!showResume) {
      return Text(
        '${track.artist} · $durationStr',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textStyle,
      );
    }

    return ValueListenableBuilder<Box<int>>(
      valueListenable: Hive.box<int>(
        HiveKeys.trackPositionsBox,
      ).listenable(keys: [track.id]),
      builder: (context, box, _) {
        final savedMs = box.get(track.id);
        final formattedDuration = savedMs != null
            ? '${Duration(milliseconds: savedMs).shortFormat()} / $durationStr'
            : durationStr;

        return Text(
          '${track.artist} · $formattedDuration',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textStyle,
        );
      },
    );
  }
}

/// Artwork thumbnail for [M3ETrackTile] and queue items.
class M3EArtworkLeading extends StatelessWidget {
  final int trackId;
  final bool isPlaying;
  final ArtworkShape? shape;
  final NixArtworkQuality? quality;

  const M3EArtworkLeading({
    super.key,
    required this.trackId,
    required this.isPlaying,
    this.shape,
    this.quality,
  });

  @override
  Widget build(BuildContext context) {
    final targetRadius = isPlaying
        ? BorderRadius.circular(100.0)
        : BorderRadius.circular(12.0);

    return SizedBox(
      width: 52,
      height: 52,
      child: NixArtwork(
        id: trackId,
        type: ArtworkType.AUDIO,
        borderRadius: targetRadius,
        shape: shape,
        quality: quality,
        width: 52,
        height: 52,
      ),
    );
  }
}

/// Content layout for a track built on [NixListItem].
class M3ETrackContent extends StatelessWidget {
  final Track track;
  final bool isNowPlaying;
  final Widget? trailing;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const M3ETrackContent({
    super.key,
    required this.track,
    this.isNowPlaying = false,
    this.trailing,
    this.onTap,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return NixListItem(
      isPlaying: isNowPlaying,
      backgroundColor: colorScheme.surface,
      activeBackgroundColor: colorScheme.primaryContainer,
      showEqualizerWhenPlaying: false,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10.0,
        vertical: 8.0,
      ),
      onTap: onTap,
      onLongPress: onLongPress,
      leading: M3EArtworkLeading(trackId: track.id, isPlaying: isNowPlaying),
      title: Text(
        track.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 16,
          fontWeight: isNowPlaying ? FontWeight.bold : FontWeight.w500,
          color: isNowPlaying
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurface,
        ),
      ),
      subtitle: NixTrackSubtitle(track: track, isNowPlaying: isNowPlaying),
      trailing:
          trailing ??
          IconButton(
            icon: Icon(
              FlutterRemix.more_2_fill,
              color: isNowPlaying
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
              size: 20,
            ),
            onPressed: () => M3ETrackTile.showTrackMenu(context, track),
          ),
    );
  }
}
