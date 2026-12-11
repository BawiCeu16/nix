import 'package:flutter/material.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/ui/widgets/tiles/m3e_track_tile.dart';
import 'package:nix_design/nix_design.dart';

class QueueTile extends StatelessWidget {
  const QueueTile({
    super.key,
    this.title = "Queue Track",
    this.subtitle = "Queue Artist",
    this.trackId,
    this.itemIndex = 0,
    this.isPlaying = false,
    this.onTap,
    this.onRemove,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final int? trackId;
  final int itemIndex;
  final bool isPlaying;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return NixListItem(
      key: ValueKey('queue_${itemIndex}_$title'),
      isPlaying: isPlaying,
      backgroundColor: colorScheme.surface,
      activeBackgroundColor: colorScheme.primaryContainer,
      showEqualizerWhenPlaying: false,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 10.0,
        vertical: 8.0,
      ),
      swipeDirection: onRemove != null
          ? NixSwipeDirection.leftOnly
          : NixSwipeDirection.disabled,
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
      onTap: onTap,
      leading: trackId != null
          ? M3EArtworkLeading(trackId: trackId!, isPlaying: isPlaying)
          : SizedBox(
              width: 52,
              height: 52,
              child: Container(
                decoration: BoxDecoration(
                  color: isPlaying
                      ? colorScheme.primaryContainer
                      : colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: isPlaying
                    ? Icon(
                        FlutterRemix.play_fill,
                        color: colorScheme.primary,
                      )
                    : const Icon(FlutterRemix.music_2_line),
              ),
            ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isPlaying ? FontWeight.bold : FontWeight.w500,
          color: isPlaying
              ? colorScheme.onPrimaryContainer
              : colorScheme.onSurface,
        ),
      ),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          color: isPlaying
              ? colorScheme.onPrimaryContainer.withValues(alpha: 0.8)
              : colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: trailing,
    );
  }
}
