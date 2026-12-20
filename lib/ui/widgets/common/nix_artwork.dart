import 'dart:typed_data';
import 'package:material_ui/material_ui.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/providers/artwork_provider.dart';

/// A high-performance, parallelized artwork widget for Nix.
///
/// Features:
/// - Isolated per-key [ValueListenable] subscription: zero global rebuild sweeps.
/// - Synchronous memory cache fast-path: instantaneous 0-frame rendering without
///   placeholder flashes or unnecessary animation overhead.
/// - Hardware texture downscaling via [cacheWidth] / [cacheHeight].
/// - [RepaintBoundary] layer isolation preventing paint invalidation cascades
///   up to parent scroll views during fast flings.
class NixArtwork extends StatelessWidget {
  /// The ID of the track/album to query artwork for.
  final int id;

  /// The type of artwork (AUDIO or ALBUM).
  final ArtworkType type;

  /// The shape/border of the artwork.
  final BorderRadius? borderRadius;

  /// The fit of the artwork.
  final BoxFit fit;

  /// The quality tier for the artwork query.
  /// If null, use global setting from SettingsProvider.
  final NixArtworkQuality? quality;

  /// Optional explicit shape override; falls back to [SettingsProvider.artworkShape].
  final ArtworkShape? shape;

  final double? width;
  final double? height;
  final double? cacheExtent;

  const NixArtwork({
    super.key,
    required this.id,
    this.type = ArtworkType.AUDIO,
    this.borderRadius,
    this.fit = BoxFit.cover,
    this.quality,
    this.shape,
    this.width,
    this.height,
    this.cacheExtent,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final effectiveShape =
        shape ??
        context.select<SettingsProvider, ArtworkShape>((s) => s.artworkShape);
    final currentQuality =
        quality ??
        context.select<SettingsProvider, NixArtworkQuality>(
          (s) => s.artworkQuality,
        );

    // Read ArtworkProvider without subscribing to global ChangeNotifier notifications
    final artworkProv = context.read<ArtworkProvider>();

    // Synchronous memory cache fast-path
    final bool hasCachedEntry = artworkProv.isCached(id, type, currentQuality);
    final syncBytes = hasCachedEntry
        ? artworkProv.getSync(id, type, currentQuality)
        : null;

    // Known-missing artwork needs zero ValueNotifier allocation or listener subscription
    if (hasCachedEntry && syncBytes == null) {
      final Widget fallback = RepaintBoundary(
        child: _buildFallback(colorScheme),
      );
      if (width != null || height != null) {
        return SizedBox(width: width, height: height, child: fallback);
      }
      return fallback;
    }

    final double? pixelRatio = MediaQuery.maybeDevicePixelRatioOf(context);
    final double? decodeWidth =
        (width != null && width! > 0 && width! < double.infinity)
        ? width
        : cacheExtent;
    final double? decodeHeight =
        (height != null && height! > 0 && height! < double.infinity)
        ? height
        : cacheExtent;
    final int? targetCacheWidth =
        decodeWidth != null && decodeWidth > 0 && pixelRatio != null
        ? (decodeWidth * pixelRatio).round()
        : null;
    final int? targetCacheHeight =
        decodeHeight != null && decodeHeight > 0 && pixelRatio != null
        ? (decodeHeight * pixelRatio).round()
        : null;

    final filterQuality = _getFilterQuality(currentQuality);

    Widget content;
    if (syncBytes != null) {
      // Immediate synchronous render: zero microtasks, zero placeholder flash, zero animation
      content = Image.memory(
        syncBytes,
        key: ValueKey('art_sync_${id}_${currentQuality.name}'),
        fit: fit,
        width: width,
        height: height,
        cacheWidth: targetCacheWidth,
        cacheHeight: targetCacheHeight,
        filterQuality: filterQuality,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            _buildFallback(colorScheme),
      );
    } else {
      // Asynchronous background load: subscribe strictly to this specific key's notifier
      final notifier = artworkProv.getArtworkNotifier(id, type, currentQuality);

      content = ValueListenableBuilder<Uint8List?>(
        valueListenable: notifier,
        builder: (context, bytes, _) {
          return bytes != null
              ? Image.memory(
                  bytes,
                  key: ValueKey('art_async_${id}_${currentQuality.name}'),
                  fit: fit,
                  width: width,
                  height: height,
                  cacheWidth: targetCacheWidth,
                  cacheHeight: targetCacheHeight,
                  filterQuality: filterQuality,
                  gaplessPlayback: true,
                  errorBuilder: (context, error, stackTrace) =>
                      _buildFallback(colorScheme),
                )
              : _buildFallback(colorScheme);
        },
      );
    }

    final Widget artworkWidget = RepaintBoundary(
      child: effectiveShape == ArtworkShape.circle
          ? ClipOval(child: content)
          : ClipRRect(
              borderRadius: borderRadius ?? BorderRadius.circular(12.0),
              child: content,
            ),
    );

    if (width != null || height != null) {
      return SizedBox(width: width, height: height, child: artworkWidget);
    }
    return artworkWidget;
  }

  FilterQuality _getFilterQuality(NixArtworkQuality quality) {
    switch (quality) {
      case NixArtworkQuality.high:
        return FilterQuality.high;
      case NixArtworkQuality.medium:
        return FilterQuality.medium;
      case NixArtworkQuality.low:
        return FilterQuality.low;
    }
  }

  Widget _buildFallback(ColorScheme colorScheme) {
    return Center(
      key: const ValueKey('fallback'),
      child: Icon(
        type == ArtworkType.ALBUM
            ? FlutterRemix.album_line
            : type == ArtworkType.ARTIST
            ? FlutterRemix.user_4_line
            : FlutterRemix.music_2_line,
        color: colorScheme.onSecondaryContainer.withValues(alpha: 0.5),
        size: (width != null && width! < double.infinity) ? width! * 0.4 : 24,
      ),
    );
  }
}
