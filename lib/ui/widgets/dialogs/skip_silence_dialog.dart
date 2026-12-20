import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/providers/settings_provider.dart';

class SkipSilenceDialog extends StatelessWidget {
  const SkipSilenceDialog({super.key});

  static void show(BuildContext context) {
    NixDialog.show(
      context: context,
      title: "Skip Silence",
      children: [const SkipSilenceDialog()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final skipSilence = context.select<SettingsProvider, bool>(
      (s) => s.skipSilence,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NixGroupedSection(
          children: [
            buildNixSwitchTile(
              context,
              title: "Trim Silent Gaps",
              icon: FlutterRemix.scissors_line,
              value: skipSilence,
              onChanged: (v) =>
                  context.read<SettingsProvider>().setSkipSilence(v),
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
