import 'package:flutter/material.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/widgets/tiles/card_list_tile.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_slider.dart';
import 'package:nix/ui/screens/settings/controllers/playback_settings_controller.dart';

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
                CardListTile(
                  title: 'Auto Play',
                  icon: FlutterRemix.play_circle_line,
                  trailing: Switch(
                    value: settings.autoPlay,
                    onChanged: (value) => settings.setAutoPlay(value),
                  ),
                  isFirst: true,
                  onTap: () => _controller.toggleAutoPlay(settings),
                ),
                const SizedBox(height: 2.5),
                CardListTile(
                  title: 'Skip Ending Silence',
                  icon: FlutterRemix.scissors_line,
                  trailing: Switch(
                    value: settings.skipSilence,
                    onChanged: (value) => settings.setSkipSilence(value),
                  ),
                  onTap: () => _controller.toggleSkipSilence(settings),
                ),
                const SizedBox(height: 2.5),
                CardListTile(
                  title: 'Reset Speed on New Track',
                  icon: FlutterRemix.speed_line,
                  trailing: Switch(
                    value: settings.resetSpeedOnNewTrack,
                    onChanged: (value) =>
                        settings.setResetSpeedOnNewTrack(value),
                  ),
                  onTap: () => _controller.toggleResetSpeedOnNewTrack(settings),
                ),
                const SizedBox(height: 2.5),
                CardListTile(
                  title: 'Remember Playback Position',
                  icon: FlutterRemix.time_line,
                  trailing: Switch(
                    value: settings.resumeFromPlayedDuration,
                    onChanged: (value) =>
                        settings.setResumeFromPlayedDuration(value),
                  ),
                  isLast: true,
                  onTap: () =>
                      _controller.toggleResumeFromPlayedDuration(settings),
                ),
                const NixSectionHeader(
                  title: 'Player Experience',
                  topPadding: 24,
                ),
                NixCardExpansionTile(
                  title: 'Up Next Indicator',
                  icon: FlutterRemix.skip_forward_mini_line,
                  isFirst: true,
                  initiallyExpanded: false,
                  showExpansionIcon: settings.upNextIndicator,
                  trailing: Switch(
                    value: settings.upNextIndicator,
                    onChanged: (value) => settings.setUpNextIndicator(value),
                  ),
                  children: [
                    if (settings.upNextIndicator) ...[
                      const SizedBox(height: 2.5),
                      Card(
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(5),
                            topRight: Radius.circular(5),
                            bottomLeft: Radius.circular(5),
                            bottomRight: Radius.circular(5),
                          ),
                        ),
                        color: Theme.of(context).colorScheme.surface,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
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
                                value: settings.upNextIndicatorTime.toDouble(),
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
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2.5),
                CardListTile(
                  title: 'Save Lyrics Offline',
                  icon: FlutterRemix.download_cloud_2_line,
                  trailing: Switch(
                    value: settings.saveLyricsOffline,
                    onChanged: (value) => settings.setSaveLyricsOffline(value),
                  ),
                  isLast: true,
                  onTap: () => _controller.toggleSaveLyricsOffline(settings),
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
