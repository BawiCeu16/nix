import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_slider.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';

class PlaybackSpeedDialog extends StatelessWidget {
  const PlaybackSpeedDialog({super.key});

  static void show(BuildContext context) {
    NixDialog.show(
      context: context,
      title: "Playback Speed",
      children: [const PlaybackSpeedDialog()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final speedState = context
        .select<SettingsProvider, ({double speed, bool reset})>(
          (s) => (speed: s.playbackSpeed, reset: s.resetSpeedOnNewTrack),
        );
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Playback Speed Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "Playback Speed (${speedState.speed.toStringAsFixed(1)}x)",
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        NixSlider(
          value: speedState.speed,
          min: 0.5,
          max: 2.0,
          divisions: 15,
          label: '${speedState.speed.toStringAsFixed(1)}x',
          onChanged: (v) {
            context.read<SettingsProvider>().setPlaybackSpeed(v);
            context.read<CurrentMusicProvider>().setSpeed(v);
          },
        ),
        const SizedBox(height: 16),

        // Settings Toggles
        NixGroupedSection(
          children: [
            buildNixSwitchTile(
              context,
              title: "Reset on New Track",
              icon: FlutterRemix.refresh_line,
              value: speedState.reset,
              onChanged: (v) =>
                  context.read<SettingsProvider>().setResetSpeedOnNewTrack(v),
            ),
          ],
        ),

        const SizedBox(height: 24),
        ExpressiveToneButton(
          onPressed: () => Navigator.pop(context),
          child: const Text("Done"),
        ),
      ],
    );
  }
}
