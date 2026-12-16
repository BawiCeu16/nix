import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/screens/settings/controllers/playback_settings_controller.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/common/nix_slider.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class PlaybackSettingsPage extends StatefulWidget {
  const PlaybackSettingsPage({super.key});

  @override
  State<PlaybackSettingsPage> createState() => _PlaybackSettingsPageState();
}

class _PlaybackSettingsPageState extends State<PlaybackSettingsPage> {
  late final PlaybackSettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlaybackSettingsController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          appBar: AppBar(
            title: const Text('Playback'),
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
                const NixSectionHeader(
                  title: 'Playback Behavior',
                  topPadding: 16,
                ),
                NixGroupedSection(
                  children: [
                    buildNixSwitchTile(
                      context,
                      title: 'Auto Play',
                      icon: FlutterRemix.play_circle_line,
                      value: settings.autoPlay,
                      onChanged: (value) => settings.setAutoPlay(value),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Skip Ending Silence',
                      icon: FlutterRemix.scissors_line,
                      value: settings.skipSilence,
                      onChanged: (value) => settings.setSkipSilence(value),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Reset Speed on New Track',
                      icon: FlutterRemix.speed_line,
                      value: settings.resetSpeedOnNewTrack,
                      onChanged: (value) =>
                          settings.setResetSpeedOnNewTrack(value),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Remember Playback Position',
                      icon: FlutterRemix.time_line,
                      value: settings.resumeFromPlayedDuration,
                      onChanged: (value) =>
                          settings.setResumeFromPlayedDuration(value),
                    ),
                  ],
                ),
                const NixSectionHeader(
                  title: 'Player Experience',
                  topPadding: 24,
                ),
                NixGroupedSection(
                  children: [
                    NixExpandable.switchTile(
                      title: const Text('Up Next Indicator'),
                      leading: const Icon(FlutterRemix.skip_forward_mini_line),
                      switchValue: settings.upNextIndicator,
                      onSwitchChanged: (value) =>
                          settings.setUpNextIndicator(value),
                      showChevron: settings.upNextIndicator,
                      expandOnTap: settings.upNextIndicator,
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.fromLTRB(
                        12.0,
                        4.0,
                        12.0,
                        12.0,
                      ),
                      children: [
                        if (settings.upNextIndicator)
                          NixListItem(
                            backgroundColor: colorScheme.surfaceContainer,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Up Next Display Time',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        FlutterRemix.refresh_line,
                                        size: 18,
                                      ),
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(),
                                      tooltip: 'Reset to default',
                                      onPressed: () => _controller
                                          .resetUpNextIndicatorTime(settings),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                NixSlider(
                                  value: settings.upNextIndicatorTime
                                      .toDouble(),
                                  min: 5,
                                  max: 60,
                                  divisions: 11,
                                  label: '${settings.upNextIndicatorTime}s',
                                  onChanged: (val) => settings
                                      .setUpNextIndicatorTime(val.toInt()),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Save Lyrics Offline',
                      icon: FlutterRemix.download_cloud_2_line,
                      value: settings.saveLyricsOffline,
                      onChanged: (value) =>
                          settings.setSaveLyricsOffline(value),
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
