import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/models/settings/artwork_quality.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';

class AppearanceSettingsController extends ChangeNotifier {
  void showShapeDialog(BuildContext context, SettingsProvider settings) {
    NixDialog.show(
      context: context,
      title: 'Artwork Shape',
      children: [
        NixRadioOptionList<ArtworkShape>(
          groupValue: settings.artworkShape,
          values: ArtworkShape.values,
          labelBuilder: (shape) => shape.name.toUpperCase(),
          onSelected: (shape) {
            settings.setArtworkShape(shape);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }

  void showQualityDialog(BuildContext context, SettingsProvider settings) {
    final qualities = NixArtworkQuality.values.reversed.toList();
    NixDialog.show(
      context: context,
      title: 'Artwork Quality',
      children: [
        NixRadioOptionList<NixArtworkQuality>(
          groupValue: settings.artworkQuality,
          values: qualities,
          labelBuilder: (quality) =>
              quality.name[0].toUpperCase() + quality.name.substring(1),
          onSelected: (quality) {
            settings.setArtworkQuality(quality);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }

  void showAccentModeDialog(BuildContext context, SettingsProvider settings) {
    NixDialog.show(
      context: context,
      title: ' Accent Color Mode',
      children: [
        NixRadioOptionList<AccentColorMode>(
          groupValue: settings.accentColorMode,
          values: AccentColorMode.values,
          labelBuilder: (mode) => mode == AccentColorMode.dynamic
              ? 'DYNAMIC (ALBUM ART)'
              : mode.name.toUpperCase(),
          onSelected: (mode) {
            settings.setAccentColorMode(mode);
            Navigator.of(context, rootNavigator: true).pop();
          },
        ),
      ],
    );
  }

  void showResetCdSpeedDialog(BuildContext context, SettingsProvider settings) {
    NixDialog.show(
      context: context,
      title: 'Reset Speed',
      children: [
        NixGroupedSection(
          children: [
            buildNixCardItem(
              context,
              title: 'Reset',
              icon: FlutterRemix.check_line,
              onTap: () {
                settings.setCdRotationSpeed(20.0);
                Navigator.of(context, rootNavigator: true).pop();
              },
            ),
          ],
        ),
      ],
    );
  }
}
