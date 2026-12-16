import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/widgets/buttons/expressive_button.dart';
import 'package:nix/ui/widgets/buttons/expressive_tone_button.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';

class LibrarySettingsController extends ChangeNotifier {
  String getDurationLabel(int seconds) {
    if (seconds == 0) return 'OFF';
    if (seconds < 60) return '${seconds}s';
    return '${seconds ~/ 60}m';
  }

  Future<void> scanDevice(BuildContext context, MusicProvider music) async {
    context.showInfoSnackBar('Scanning library...');
    await music.scanDevice();
    if (context.mounted) {
      context.showSuccessSnackBar('Library scan complete!');
    }
  }

  void showFilterDialog(
    BuildContext context,
    SettingsProvider settings,
    MusicProvider music,
  ) {
    const options = [0, 30, 60, 120];
    NixDialog.show(
      context: context,
      title: 'Filter Tracks',
      children: [
        NixRadioOptionList<int>(
          groupValue: settings.minDuration,
          values: options,
          labelBuilder: (sec) =>
              sec == 0 ? 'Off (Show All)' : getDurationLabel(sec),
          onSelected: (sec) async {
            Navigator.of(context, rootNavigator: true).pop();
            settings.setMinDuration(sec);
            await music.scanDevice();
          },
        ),
      ],
    );
  }

  void showClearSearchConfirmation(
    BuildContext context,
    SettingsProvider settings,
  ) {
    NixDialog.show(
      context: context,
      title: 'Clear Search History?',
      children: [
        Builder(
          builder: (dialogContext) {
            return Row(
              children: [
                Expanded(
                  child: ExpressiveToneButton(
                    onPressed: () =>
                        Navigator.of(dialogContext, rootNavigator: true).pop(),
                    child: const Text("Cancel"),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ExpressiveButton(
                    onPressed: () {
                      settings.clearSearchHistory();
                      Navigator.of(dialogContext, rootNavigator: true).pop();
                    },
                    child: const Text("Clear"),
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  void showResetConfirmation(BuildContext context, MusicProvider music) {
    NixDialog.show(
      context: context,
      title: 'Reset Library?',
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Text(
            'This will permanently clear your favorites, play counts, and history. Your device will then be re-scanned for tracks.',
            style: TextStyle(fontSize: 14),
          ),
        ),
        const SizedBox(height: 16),
        NixGroupedSection(
          children: [
            buildNixCardItem(
              context,
              title: 'Confirm Reset',
              icon: FlutterRemix.check_line,
              onTap: () async {
                Navigator.of(context, rootNavigator: true).pop();
                context.showInfoSnackBar('Resetting library...');
                await music.resetLibrary();
                if (context.mounted) {
                  context.showSuccessSnackBar('Library has been reset.');
                }
              },
            ),
            buildNixCardItem(
              context,
              title: 'Cancel',
              icon: FlutterRemix.close_line,
              onTap: () => Navigator.of(context, rootNavigator: true).pop(),
            ),
          ],
        ),
      ],
    );
  }
}
