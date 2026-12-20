import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:m3e_buttons/m3e_buttons.dart';
import 'package:m3e_dropdown_menu/m3e_dropdown_menu.dart' as dd;
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:nix/ui/screens/settings/controllers/appearance_settings_controller.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/common/nix_slider.dart';
import 'package:nix_design/nix_design.dart';
import 'package:provider/provider.dart';

class AppearanceSettingsPage extends StatefulWidget {
  const AppearanceSettingsPage({super.key});

  @override
  State<AppearanceSettingsPage> createState() => _AppearanceSettingsPageState();
}

class _AppearanceSettingsPageState extends State<AppearanceSettingsPage> {
  late final AppearanceSettingsController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppearanceSettingsController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsParams = context.watch<SettingsProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final double dropdownMaxHeight =
        (MediaQuery.sizeOf(context).height * 0.42).clamp(96.0, 350.0);

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          appBar: AppBar(
            title: const Text('Appearance'),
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
                const NixSectionHeader(title: 'Theme & Colors', topPadding: 16),
                NixGroupedSection(
                  children: [
                    NixListItem(
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 15,
                        horizontal: 15,
                      ),
                      child: Center(
                        child: M3EToggleButtonGroup(
                          size: M3EButtonSize.sm,
                          type: M3EButtonGroupType.connected,
                          style: M3EButtonStyle.tonal,
                          decoration: M3EToggleButtonDecoration.styleFrom(
                            foregroundColor: colorScheme.onSurfaceVariant,
                            checkedForegroundColor:
                                colorScheme.onPrimaryContainer,
                            backgroundColor: colorScheme.surfaceContainer,
                            checkedBackgroundColor:
                                colorScheme.primaryContainer,
                          ),
                          selectedIndex: settingsParams.themeMode.index,
                          onSelectedIndexChanged: (index) {
                            if (index != null) {
                              settingsParams.setThemeMode(
                                ThemeMode.values[index],
                              );
                            }
                          },
                          actions: const [
                            M3EToggleButtonGroupAction(
                              label: Text('SYSTEM'),
                              icon: Icon(FlutterRemix.smartphone_line),
                              checkedIcon: Icon(FlutterRemix.smartphone_fill),
                            ),
                            M3EToggleButtonGroupAction(
                              label: Text('LIGHT'),
                              icon: Icon(FlutterRemix.sun_line),
                              checkedIcon: Icon(FlutterRemix.sun_fill),
                            ),
                            M3EToggleButtonGroupAction(
                              label: Text('DARK'),
                              icon: Icon(FlutterRemix.moon_line),
                              checkedIcon: Icon(FlutterRemix.moon_fill),
                            ),
                          ],
                        ),
                      ),
                    ),
                    buildNixSwitchTile(
                      context,
                      title: 'AMOLED Mode',
                      icon: FlutterRemix.moon_clear_line,
                      value: settingsParams.useAmoledMode,
                      onChanged: (v) => settingsParams.setUseAmoledMode(v),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Accent Color Mode',
                      subtitle:
                          settingsParams.accentColorMode.name[0].toUpperCase() +
                          settingsParams.accentColorMode.name.substring(1),
                      icon: FlutterRemix.palette_line,
                      onTap: () => _controller.showAccentModeDialog(
                        context,
                        settingsParams,
                      ),
                    ),
                    if (settingsParams.accentColorMode == AccentColorMode.custom)
                      NixListItem(
                        backgroundColor: colorScheme.surface,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        child: _CustomColorPicker(settings: settingsParams),
                      ),
                  ],
                ),
                const NixSectionHeader(
                  title: 'Artwork & Visuals',
                  topPadding: 24,
                ),
                NixGroupedSection(
                  children: [
                    NixExpandable.switchTile(
                      title: const Text('Y2K CD Artwork Style'),
                      leading: const Icon(FlutterRemix.album_line),
                      switchValue: settingsParams.useCdArtworkStyle,
                      onSwitchChanged: (v) =>
                          settingsParams.setUseCdArtworkStyle(v),
                      showChevron: settingsParams.useCdArtworkStyle,
                      expandOnTap: settingsParams.useCdArtworkStyle,
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.fromLTRB(
                        12.0,
                        4.0,
                        12.0,
                        12.0,
                      ),
                      children: [
                        if (settingsParams.useCdArtworkStyle)
                          NixGroupedSection(
                            children: [
                              NixSwitchTile(
                                title: const Text('Split CD Horizontally'),
                                leading: const Icon(
                                  FlutterRemix.split_cells_horizontal,
                                ),
                                value: settingsParams.splitCdWhenHalfOpen,
                                onChanged: (v) => settingsParams
                                    .setSplitCdWhenHalfOpen(v),
                                backgroundColor: colorScheme.surfaceContainer,
                              ),
                              NixSwitchTile(
                                title: const Text('Revolving CD Disc'),
                                leading: const Icon(FlutterRemix.disc_line),
                                value: settingsParams.rotateCdWhenPlaying,
                                onChanged: (v) => settingsParams
                                    .setRotateCdWhenPlaying(v),
                                backgroundColor: colorScheme.surfaceContainer,
                              ),
                              if (settingsParams.rotateCdWhenPlaying)
                                NixListItem(
                                  backgroundColor: colorScheme.surfaceContainer,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          const Text(
                                            'Rotation Speed',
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
                                                .showResetCdSpeedDialog(
                                                  context,
                                                  settingsParams,
                                                ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      NixSlider(
                                        value: settingsParams.cdRotationSpeed,
                                        min: 0,
                                        max: 100,
                                        label:
                                            '${settingsParams.cdRotationSpeed.toInt()}%',
                                        onChanged: (v) => settingsParams
                                            .setCdRotationSpeed(v),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                      ],
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Artwork Shape',
                      subtitle:
                          settingsParams.artworkShape.name[0].toUpperCase() +
                          settingsParams.artworkShape.name.substring(1),
                      icon: FlutterRemix.shape_2_line,
                      onTap: () => _controller.showShapeDialog(
                        context,
                        settingsParams,
                      ),
                    ),
                    buildNixCardItem(
                      context,
                      title: 'Artwork Quality',
                      subtitle:
                          settingsParams.artworkQuality.name[0].toUpperCase() +
                          settingsParams.artworkQuality.name.substring(1),
                      icon: FlutterRemix.image_line,
                      onTap: () => _controller.showQualityDialog(
                        context,
                        settingsParams,
                      ),
                    ),
                    NixExpandable.switchTile(
                      title: const Text('Miniplayer Shadow'),
                      leading: const Icon(FlutterRemix.magic_line),
                      switchValue: settingsParams.showMiniplayerShadow,
                      onSwitchChanged: (v) =>
                          settingsParams.setShowMiniplayerShadow(v),
                      showChevron: settingsParams.showMiniplayerShadow,
                      expandOnTap: settingsParams.showMiniplayerShadow,
                      backgroundColor: colorScheme.surface,
                      contentPadding: const EdgeInsets.fromLTRB(
                        12.0,
                        4.0,
                        12.0,
                        12.0,
                      ),
                      children: [
                        if (settingsParams.showMiniplayerShadow)
                          NixListItem(
                            backgroundColor: colorScheme.surfaceContainer,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 16.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Shadow Style',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w500,
                                        fontSize: 13,
                                      ),
                                ),
                                const SizedBox(height: 8.0),
                                dd.M3EDropdownMenu<String>(
                                  items: [
                                    dd.M3EDropdownItem<String>(
                                      label: 'Classic Drop Shadow',
                                      value: MiniplayerShadowStyle.classic.name,
                                      selected:
                                          settingsParams
                                              .miniplayerShadowStyle ==
                                          MiniplayerShadowStyle.classic,
                                    ),
                                    dd.M3EDropdownItem<String>(
                                      label: 'Expressive',
                                      value:
                                          MiniplayerShadowStyle.expressive.name,
                                      selected:
                                          settingsParams
                                              .miniplayerShadowStyle ==
                                          MiniplayerShadowStyle.expressive,
                                    ),
                                  ],
                                  singleSelect: true,
                                  searchEnabled: false,
                                  showChipAnimation: true,
                                  maxSelections: 1,
                                  enabled: true,
                                  containerRadius: 16.0,
                                  haptic: dd.M3EHapticFeedback.medium,
                                  openMotion: dd.M3EMotion.custom(
                                    stiffness: 500.0,
                                    damping: 0.6,
                                  ),
                                  closeMotion: dd.M3EMotion.custom(
                                    stiffness: 500.0,
                                    damping: 0.6,
                                  ),
                                  fieldStyle: dd.M3EDropdownFieldStyle(
                                    hintText: 'Select Style',
                                    hintStyle: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    selectedTextStyle: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    showClearIcon: false,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14.0,
                                      vertical: 10.0,
                                    ),
                                    backgroundColor:
                                        colorScheme.surfaceContainerHigh,
                                    foregroundColor: colorScheme.onSurface,
                                    borderRadius: BorderRadius.circular(12.0),
                                  ),
                                  dropdownStyle: dd.M3EDropdownStyle(
                                    elevation: 0.0,
                                    maxHeight: dropdownMaxHeight,
                                    marginTop: 6.0,
                                    containerRadius: 16.0,
                                    expandDirection: dd.ExpandDirection.auto,
                                    contentPadding: const EdgeInsets.all(6.0),
                                    backgroundColor:
                                        colorScheme.surfaceContainerHigh,
                                  ),
                                  chipStyle: dd.M3EChipStyle(
                                    backgroundColor:
                                        colorScheme.primaryContainer,
                                    labelStyle: TextStyle(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    deleteIcon: Icon(
                                      Icons.close,
                                      size: 16,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                    borderRadius: BorderRadius.circular(20.0),
                                    spacing: 6.0,
                                    runSpacing: 6.0,
                                    wrap: true,
                                    maxDisplayCount: 1,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0,
                                      vertical: 4.0,
                                    ),
                                    openMotion: dd.M3EMotion.custom(
                                      stiffness: 500.0,
                                      damping: 0.6,
                                    ),
                                    closeMotion: dd.M3EMotion.custom(
                                      stiffness: 500.0,
                                      damping: 0.6,
                                    ),
                                  ),
                                  itemStyle: dd.M3EDropdownItemStyle(
                                    backgroundColor: colorScheme.surface,
                                    selectedBackgroundColor:
                                        colorScheme.primaryContainer,
                                    textColor: colorScheme.onSurface,
                                    selectedTextColor:
                                        colorScheme.onPrimaryContainer,
                                    selectedTextStyle: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onPrimaryContainer,
                                    ),
                                    outerRadius: 14.0,
                                    innerRadius: 6.0,
                                    itemGap: 3.0,
                                    itemPadding: const EdgeInsets.symmetric(
                                      horizontal: 14.0,
                                      vertical: 12.0,
                                    ),
                                    selectedIcon: Icon(
                                      Icons.check_rounded,
                                      color: colorScheme.onPrimaryContainer,
                                      size: 20,
                                    ),
                                  ),
                                  closeOnBackButton: false,
                                  onSelectionChanged: (selectedItems) {
                                    if (selectedItems.isNotEmpty) {
                                      final styleName =
                                          selectedItems.first.value;
                                      final style = MiniplayerShadowStyle.values
                                          .firstWhere(
                                            (e) => e.name == styleName,
                                            orElse: () =>
                                                MiniplayerShadowStyle
                                                    .expressive,
                                          );
                                      if (style !=
                                          settingsParams
                                              .miniplayerShadowStyle) {
                                        WidgetsBinding.instance
                                            .addPostFrameCallback((_) {
                                              settingsParams
                                                  .setMiniplayerShadowStyle(
                                                    style,
                                                  );
                                            });
                                      }
                                    }
                                  },
                                ),
                                const SizedBox(height: 16.0),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Shadow Opacity',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                    Text(
                                      '${(settingsParams.miniplayerShadowOpacity * 100).toInt()}%',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4.0),
                                NixSlider(
                                  value: settingsParams.miniplayerShadowOpacity,
                                  min: 0.0,
                                  max: 1.0,
                                  label:
                                      '${(settingsParams.miniplayerShadowOpacity * 100).toInt()}%',
                                  onChanged: (v) => settingsParams
                                      .setMiniplayerShadowOpacity(v),
                                ),
                              ],
                            ),
                          ),
                      ],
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

class _CustomColorPicker extends StatelessWidget {
  final SettingsProvider settings;
  const _CustomColorPicker({required this.settings});

  static const List<Color> _colors = [
    Colors.red,
    Colors.pink,
    Colors.purple,
    Colors.deepPurple,
    Colors.indigo,
    Colors.blue,
    Colors.lightBlue,
    Colors.cyan,
    Colors.teal,
    Colors.green,
    Colors.lightGreen,
    Colors.lime,
    Colors.yellow,
    Colors.amber,
    Colors.orange,
    Colors.deepOrange,
    Colors.brown,
    Colors.grey,
    Colors.blueGrey,
  ];

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 16, bottom: 12),
          child: Text(
            'Pick Accent Color',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
        ),
        SizedBox(
          height: 44,
          child: NixListView.builder(
            scrollDirection: Axis.horizontal,
            enableContainer: false,
            enableNeighbourSquish: false,
            enableAppearAnimation: false,
            enableItemTransitions: false,
            transitionStyle: NixListTransitionStyle.none,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            gap: 0.0,
            itemCount: _colors.length,
            itemBuilder: (context, index) {
              final color = _colors[index];
              final isSelected =
                  settings.customAccentColor.toARGB32() == color.toARGB32();

              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: GestureDetector(
                  onTap: () => settings.setCustomAccentColor(color),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: isSelected
                          ? Border.all(color: colorScheme.primary, width: 3)
                          : null,
                    ),
                    child: isSelected
                        ? Icon(
                            FlutterRemix.check_line,
                            color: colorScheme.onPrimary,
                          )
                        : null,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
