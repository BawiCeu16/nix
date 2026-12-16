import 'package:material_ui/material_ui.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/screens/settings/controllers/settings_controller.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final SettingsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = SettingsPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          appBar: AppBar(
            title: const Text('Settings'),
            centerTitle: true,
            scrolledUnderElevation: 0,
            backgroundColor: colorScheme.surfaceContainer,
            elevation: 0,
          ),
          body: PaddingController.centeredResponsiveBody(
            top: 8.0,
            bottom: 8.0,
            builder: (context, padding) => ListView(
              padding: padding,
              physics: const BouncingScrollPhysics(),
              children: [
                NixGroupedSection(
                  children: [
                    buildNixCardItem(
                      context,
                      title: 'Appearance',
                      icon: FlutterRemix.palette_line,
                      onTap: () => _controller.openAppearance(context),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Playback',
                      icon: FlutterRemix.play_circle_line,
                      onTap: () => _controller.openPlayback(context),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Gestures',
                      icon: FlutterRemix.fingerprint_line,
                      onTap: () => _controller.openGestures(context),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Library',
                      icon: FlutterRemix.folder_music_line,
                      onTap: () => _controller.openLibrary(context),
                    ),
                  ],
                ),
                const NixSectionHeader(title: 'About', topPadding: 24),
                NixGroupedSection(
                  children: [
                    buildNixCardItem(
                      context,
                      title: 'About nix',
                      icon: FlutterRemix.information_line,
                      onTap: () => _controller.openAbout(context),
                    ),
                  ],
                ),
                const NixBottomSpacer(),
              ],
            ),
          ),
        );
      },
    );
  }
}
