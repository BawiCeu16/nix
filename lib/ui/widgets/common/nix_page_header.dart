import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/models/settings/artwork_quality.dart';

class NixPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final int? trackId;
  final IconData fallbackIcon;
  final Widget? actionRow;
  final bool hideArtwork;
  final Widget? customArtwork;
  final double? artworkSize;
  final EdgeInsetsGeometry? padding;

  const NixPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trackId,
    this.fallbackIcon = FlutterRemix.play_list_fill,
    this.actionRow,
    this.hideArtwork = false,
    this.customArtwork,
    this.artworkSize,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final mediaSize = MediaQuery.sizeOf(context);
    final bool isCompact =
        mediaSize.height < 500 ||
        (mediaSize.width > mediaSize.height && mediaSize.width >= 600);

    final double effectiveArtworkSize =
        artworkSize ?? (isCompact ? 160.0 : 300.0);
    final EdgeInsetsGeometry effectivePadding =
        padding ??
        EdgeInsets.symmetric(vertical: isCompact ? 12.0 : 24.0);
    final double spacing = isCompact ? 10.0 : 24.0;

    return Padding(
      padding: effectivePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hideArtwork) ...[
            SizedBox(
              width: effectiveArtworkSize,
              height: effectiveArtworkSize,
              child: customArtwork != null
                  ? Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: customArtwork,
                      ),
                    )
                  : (trackId != null
                        ? NixArtwork(
                            id: trackId!,
                            type: ArtworkType.AUDIO,
                            fit: BoxFit.cover,
                            width: effectiveArtworkSize,
                            height: effectiveArtworkSize,
                            quality: NixArtworkQuality.high,
                          )
                        : Container(
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              fallbackIcon,
                              size: effectiveArtworkSize * 0.35,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          )),
            ),
            SizedBox(height: spacing),
          ],
          Text(
            title,
            style: (isCompact
                    ? textTheme.titleLarge
                    : textTheme.headlineSmall)
                ?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (actionRow != null) ...[
            SizedBox(height: spacing),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 380,
                child: actionRow!,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
