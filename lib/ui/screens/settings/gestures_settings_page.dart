import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/models/settings/timer_gesture.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/screens/settings/controllers/gestures_settings_controller.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class GesturesSettingsPage extends StatefulWidget {
  const GesturesSettingsPage({super.key});

  @override
  State<GesturesSettingsPage> createState() => _GesturesSettingsPageState();
}

class _GesturesSettingsPageState extends State<GesturesSettingsPage> {
  late final GesturesSettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = GesturesSettingsController();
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
            title: const Text('Gestures & Interface'),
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
                const NixSectionHeader(title: 'Gestures', topPadding: 16),
                NixGroupedSection(
                  children: [
                    buildNixSwitchTile(
                      context,
                      title: 'Swipe Down to Dismiss',
                      icon: FlutterRemix.arrow_down_circle_line,
                      value: settings.swipeToDismiss,
                      onChanged: (value) => settings.setSwipeToDismiss(value),
                    ),
                    NixExpandable.switchTile(
                      title: const Text('Swipe to Change Track'),
                      leading: const Icon(FlutterRemix.arrow_left_right_line),
                      switchValue: settings.swipeToChangeTrack,
                      onSwitchChanged: (v) =>
                          settings.setSwipeToChangeTrack(v),
                      showChevron: settings.swipeToChangeTrack,
                      expandOnTap: settings.swipeToChangeTrack,
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.fromLTRB(
                        12.0,
                        4.0,
                        12.0,
                        12.0,
                      ),
                      children: [
                        if (settings.swipeToChangeTrack)
                          NixGroupedSection(
                            children: [
                              NixSwitchTile(
                                title: const Text('Fast Swipe Artwork'),
                                leading: const Icon(FlutterRemix.speed_line),
                                value: settings.fastSwipeArtwork,
                                onChanged: (v) =>
                                    settings.setFastSwipeArtwork(v),
                                backgroundColor: colorScheme.surfaceContainer,
                              ),
                            ],
                          ),
                      ],
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Track Swipe Action',
                      subtitle: settings.trackSwipeAction ==
                              TrackSwipeAction.none
                          ? 'Disabled'
                          : 'Play / Play Next',
                      icon: FlutterRemix.swap_line,
                      onTap: () => _controller.showTrackSwipeActionDialog(
                        context,
                        settings,
                      ),
                    ),
                  ],
                ),
                const NixSectionHeader(
                  title: 'Haptic Feedback',
                  topPadding: 24,
                ),
                NixGroupedSection(
                  children: [
                    NixExpandable.switchTile(
                      title: const Text('Haptic Feedback'),
                      leading: const Icon(FlutterRemix.smartphone_line),
                      switchValue: settings.enableHaptics,
                      onSwitchChanged: (value) =>
                          settings.setEnableHaptics(value),
                      showChevron: settings.enableHaptics,
                      expandOnTap: settings.enableHaptics,
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.fromLTRB(
                        12.0,
                        4.0,
                        12.0,
                        12.0,
                      ),
                      children: [
                        if (settings.enableHaptics)
                          NixListItem(
                            backgroundColor: colorScheme.surfaceContainer,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Intensity',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w500,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: HapticForce.values.map((force) {
                                    final isSelected =
                                        settings.hapticForce == force;
                                    return Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                        ),
                                        child: InkWell(
                                          onTap: () =>
                                              settings.setHapticForce(force),
                                          borderRadius: BorderRadius.circular(
                                            100,
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              vertical: 8,
                                            ),
                                            decoration: BoxDecoration(
                                              color: isSelected
                                                  ? colorScheme.primaryContainer
                                                  : Colors.transparent,
                                              borderRadius:
                                                  BorderRadius.circular(100),
                                              border: Border.all(
                                                color: isSelected
                                                    ? colorScheme.primary
                                                    : colorScheme
                                                          .outlineVariant,
                                              ),
                                            ),
                                            child: Center(
                                              child: Text(
                                                force.name.toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: isSelected
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                  color: isSelected
                                                      ? colorScheme
                                                            .onPrimaryContainer
                                                      : colorScheme
                                                            .onSurfaceVariant,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
                const NixSectionHeader(
                  title: 'Interface & Alerts',
                  topPadding: 24,
                ),
                NixGroupedSection(
                  children: [
                    buildNixCardItem(
                      context,
                      title: 'Timer Interaction',
                      subtitle: settings.timerGesture == TimerGesture.longPress
                          ? 'Long Press'
                          : 'Single Tap',
                      icon: FlutterRemix.timer_line,
                      onTap: () => _controller.showTimerGestureDialog(
                        context,
                        settings,
                      ),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'SnackBar Position',
                      subtitle: settings.snackbarPosition ==
                              SnackBarPosition.top
                          ? 'Top'
                          : 'Bottom',
                      icon: FlutterRemix.notification_badge_line,
                      onTap: () => _controller.showSnackBarPositionDialog(
                        context,
                        settings,
                      ),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Swipe to Dismiss SnackBar',
                      icon: FlutterRemix.drag_move_2_line,
                      value: settings.snackbarSwipeToDismiss,
                      onChanged: (v) =>
                          settings.setSnackbarSwipeToDismiss(v),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'Auto Scroll Queue',
                      icon: FlutterRemix.play_list_2_line,
                      value: settings.autoScrollQueue,
                      onChanged: (value) => settings.setAutoScrollQueue(value),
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
