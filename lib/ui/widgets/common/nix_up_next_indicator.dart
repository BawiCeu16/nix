import 'package:material_ui/material_ui.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:provider/provider.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/ui/miniplayer/models/animation_data.dart';

class NixUpNextIndicator extends StatelessWidget {
  final PlayerAnimationData data;

  const NixUpNextIndicator({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.opacity <= 0.0) return const SizedBox.shrink();

    final upNextConfig = context
        .select<SettingsProvider, ({bool enabled, int triggerTime})>(
          (s) => (enabled: s.upNextIndicator, triggerTime: s.upNextIndicatorTime),
        );
    if (!upNextConfig.enabled) return const SizedBox.shrink();

    final playerState = context
        .select<CurrentMusicProvider, ({bool isRepeatOne, Track? nextTrack})>(
          (m) => (isRepeatOne: m.isRepeatOne, nextTrack: m.nextTrack),
        );
    final nextTrack = playerState.nextTrack;
    if (playerState.isRepeatOne || nextTrack == null) {
      return const SizedBox.shrink();
    }

    final musicProvider = context.read<CurrentMusicProvider>();

    return StreamBuilder<int>(
      stream: musicProvider.positionStream.map((p) => p.inSeconds).distinct(),
      builder: (context, snapshot) {
        if (musicProvider.isRepeatOne) return const SizedBox.shrink();
        final positionSec = snapshot.data ?? musicProvider.position.inSeconds;
        final duration = musicProvider.duration ?? Duration.zero;

        final remaining = duration.inSeconds - positionSec;
        final triggerTime = upNextConfig.triggerTime;

        double timeOpacity = 0.0;
        if (remaining > 0 && remaining <= triggerTime) {
          timeOpacity = (triggerTime - remaining) / 2.0;
          timeOpacity = timeOpacity.clamp(0.0, 1.0);
        } else if (remaining <= 0 && duration != Duration.zero) {
          timeOpacity = 1.0;
        }

        final finalOpacity = (timeOpacity * data.opacity).clamp(0.0, 1.0);

        if (finalOpacity <= 0.001) return const SizedBox.shrink();

        final Widget card = Container(
          padding: const EdgeInsets.all(2.0),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Row(
            children: [
              const SizedBox(width: 5.0),
              NixArtwork(
                id: nextTrack.id,
                type: ArtworkType.AUDIO,
                borderRadius: BorderRadius.circular(8.0),
                width: 40,
                height: 40,
                fit: BoxFit.cover,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'UP NEXT',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: Theme.of(context).colorScheme.secondaryFixed,
                      ),
                    ),
                    Text(
                      nextTrack.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      nextTrack.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        return Opacity(
          opacity: finalOpacity >= 0.999 ? 1.0 : finalOpacity,
          child: card,
        );
      },
    );
  }
}
