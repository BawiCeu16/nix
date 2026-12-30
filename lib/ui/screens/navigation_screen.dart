import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/services/app_update_controller.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/expressive_miniplayer_shadow.dart';
import 'package:nix/ui/miniplayer/widgets/miniplayer_presence_transition.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/controllers/navigation_controller.dart';

class NavigationScreen extends StatefulWidget {
  final AppUpdateService? updateService;
  final bool checkForUpdatesOnStart;
  final String? currentVersionOverride;
  final String? currentBuildNumberOverride;

  const NavigationScreen({
    super.key,
    this.updateService,
    this.checkForUpdatesOnStart = true,
    this.currentVersionOverride,
    this.currentBuildNumberOverride,
  });

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with SingleTickerProviderStateMixin {
  late final NavigationScreenController _controller;
  AppUpdateController? _startupUpdateController;
  bool _startupCheckStarted = false;

  static const List<NavigationDestination> _navDestinations = [
    NavigationDestination(
      icon: Icon(FlutterRemix.home_line),
      selectedIcon: Icon(FlutterRemix.home_fill),
      label: "Home",
    ),
    NavigationDestination(
      icon: Icon(FlutterRemix.search_line),
      selectedIcon: Icon(FlutterRemix.search_fill),
      label: "Search",
    ),
    NavigationDestination(
      icon: Icon(FlutterRemix.music_2_line),
      selectedIcon: Icon(FlutterRemix.music_2_fill),
      label: "Library",
    ),
    NavigationDestination(
      icon: Icon(FlutterRemix.settings_3_line),
      selectedIcon: Icon(FlutterRemix.settings_3_fill),
      label: "Settings",
    ),
  ];

  static const List<NavigationRailDestination> _navRailDestinations = [
    NavigationRailDestination(
      icon: Icon(FlutterRemix.home_line),
      selectedIcon: Icon(FlutterRemix.home_fill),
      label: Text("Home"),
    ),
    NavigationRailDestination(
      icon: Icon(FlutterRemix.search_line),
      selectedIcon: Icon(FlutterRemix.search_fill),
      label: Text("Search"),
    ),
    NavigationRailDestination(
      icon: Icon(FlutterRemix.music_2_line),
      selectedIcon: Icon(FlutterRemix.music_2_fill),
      label: Text("Library"),
    ),
    NavigationRailDestination(
      icon: Icon(FlutterRemix.settings_3_line),
      selectedIcon: Icon(FlutterRemix.settings_3_fill),
      label: Text("Settings"),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _controller = NavigationScreenController()..init(this, context);
    if (widget.checkForUpdatesOnStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _runStartupUpdateCheck();
        }
      });
    }
  }

  Future<void> _runStartupUpdateCheck() async {
    if (_startupCheckStarted) return;
    _startupCheckStarted = true;

    final updateController = AppUpdateController(
      updateService: widget.updateService,
    );
    _startupUpdateController = updateController;

    final initialized = await updateController.initPackageInfo(
      overrideVersion: widget.currentVersionOverride,
      overrideBuildNumber: widget.currentBuildNumberOverride,
    );
    if ((!initialized && widget.updateService == null) || !mounted) return;

    await updateController.checkForUpdate(
      context,
      silent: true,
      showDialogOnUpdate: true,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.didChangeDependencies(context);
    _controller.updateBottomInset(context);
  }

  @override
  void dispose() {
    _startupUpdateController?.dispose();
    _controller.disposeController();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildExpressiveMiniplayerShadow({double height = 120.0}) {
    return Selector2<
      SettingsProvider,
      CurrentMusicProvider,
      ({bool isVisible, double opacity})
    >(
      selector: (_, settings, music) => (
        isVisible:
            settings.showMiniplayerShadow &&
            settings.miniplayerShadowStyle == MiniplayerShadowStyle.expressive &&
            music.currentTrack != null,
        opacity: settings.miniplayerShadowOpacity,
      ),
      builder: (context, state, _) {
        return ExpressiveMiniplayerShadow(
          sheetAnimation: _controller.animation,
          isVisible: state.isVisible,
          shadowOpacity: state.opacity,
          height: height,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    _controller.syncRouteState(context);
    final Size screenSize = MediaQuery.sizeOf(context);
    final bool isLandscape = screenSize.width > screenSize.height;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        final bottom = _controller.bottom;
        final double effectiveNavBarHeight =
            isLandscape ? 0.0 : (80.0 + (bottom ?? 0));

        return Consumer<WillPopProvider>(
          builder: (context, willPop, child) {
            return PopScope(
              canPop: _controller.canExitApp,
              onPopInvokedWithResult: (bool didPop, dynamic result) =>
                  _controller.handlePopInvoked(
                    didPop: didPop,
                    context: context,
                    willPop: willPop,
                  ),
              child: child!,
            );
          },
          child: Scaffold(
            resizeToAvoidBottomInset: false,
            body: CustomMultiChildLayout(
              delegate: _NavigationLayerDelegate(
                animation: isLandscape ? _controller.animation : null,
              ),
              children: [
                if (isLandscape)
                  LayoutId(
                    id: _NavigationLayerSlot.rail,
                    child: AnimatedBuilder(
                      animation: _controller.animation,
                      builder: (context, child) {
                        return Transform.translate(
                          offset: Offset(
                            -_controller.animation.value * 80.0,
                            0,
                          ),
                          child: child,
                        );
                      },
                      child: SafeArea(
                        right: false,
                        bottom: false,
                        child: Padding(
                          padding: EdgeInsets.only(
                            left: MediaQuery.viewPaddingOf(context).left >
                                    MediaQuery.paddingOf(context).left
                                ? (MediaQuery.viewPaddingOf(context).left -
                                    MediaQuery.paddingOf(context).left)
                                : 0.0,
                          ),
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return SingleChildScrollView(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight: constraints.maxHeight,
                                  ),
                                  child: IntrinsicHeight(
                                    child: NavigationRail(
                                      minWidth: 80.0,
                                      backgroundColor: Theme.of(
                                        context,
                                      ).colorScheme.surface,
                                      selectedIndex: _controller.selectedIndex,
                                      onDestinationSelected:
                                          _controller.setSelectedIndex,
                                      labelType: NavigationRailLabelType.all,
                                      destinations: _navRailDestinations,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),

                // Main tab content + portrait NavigationBar
                LayoutId(
                  id: _NavigationLayerSlot.content,
                  child: MediaQuery.removeViewPadding(
                    context: context,
                    removeLeft: isLandscape,
                    child: SizedBox(
                      key: const ValueKey('navigation_main_stack'),
                      height: double.infinity,
                      child: Stack(
                        children: [
                          // Background Page Content (fixed layout height to avoid 60/120fps tab relayouts during sheet transitions)
                          Align(
                            alignment: Alignment.topCenter,
                            child: SizedBox(
                              height: math.max(
                                0.0,
                                screenSize.height - effectiveNavBarHeight,
                              ),
                              child: AnimatedBuilder(
                                animation: _controller.animation,
                                builder: (context, child) {
                                  final double progress =
                                      _controller.animation.value.clamp(0.0, 1.0);
                                  if (progress <= 0.001) {
                                    return child!;
                                  }
                                  return Transform.scale(
                                    scale: (1 - progress) / 10 + 0.9,
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        (progress * 150.0).clamp(0.0, 42.0),
                                      ),
                                      child: child,
                                    ),
                                  );
                                },
                                child: RepaintBoundary(
                                  child: IndexedStack(
                                    index: _controller.selectedIndex,
                                    children: [
                                      _controller.buildTabNavigator(
                                        context: context,
                                        index: 0,
                                        page: const HomePage(),
                                      ),
                                      _controller.buildTabNavigator(
                                        context: context,
                                        index: 1,
                                        page: const SearchPage(),
                                      ),
                                      _controller.buildTabNavigator(
                                        context: context,
                                        index: 2,
                                        page: const LibraryPage(),
                                      ),
                                      _controller.buildTabNavigator(
                                        context: context,
                                        index: 3,
                                        page: const SettingsPage(),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          // Bottom Navigation Bar (portrait only)
                          if (!isLandscape)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: AnimatedBuilder(
                                animation: _controller.animation,
                                builder: (context, child) {
                                  return Transform.translate(
                                    offset: Offset(
                                      0,
                                      (_controller.animation.value *
                                              (20.0 + (bottom ?? 0)))
                                          .clamp(0, 120),
                                    ),
                                    child: child,
                                  );
                                },
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _buildExpressiveMiniplayerShadow(),
                                    MediaQuery(
                                      data: MediaQuery.of(context).copyWith(
                                        padding: EdgeInsets.only(
                                          bottom: bottom ?? 0,
                                        ),
                                      ),
                                      child: NavigationBar(
                                        backgroundColor: Theme.of(
                                          context,
                                        ).colorScheme.surface,
                                        selectedIndex:
                                            _controller.selectedIndex,
                                        onDestinationSelected:
                                            _controller.setSelectedIndex,
                                        destinations: _navDestinations,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                          // Expressive miniplayer gradient shadow in landscape
                          if (isLandscape)
                            Align(
                              alignment: Alignment.bottomCenter,
                              child: _buildExpressiveMiniplayerShadow(
                                height: 120.0 + (bottom ?? 0.0),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Layer 2: Full-Screen Player Overlay Dimming & Surface Wallpaper (above navigation)
                LayoutId(
                  id: _NavigationLayerSlot.overlay,
                  child: AnimatedBuilder(
                    animation: _controller.animation,
                    builder: (context, child) {
                      if (_controller.animation.value <= 0.01) {
                        return const IgnorePointer(
                          ignoring: true,
                          child: SizedBox.shrink(),
                        );
                      }

                      final double clampedVal = _controller.animation.value
                          .clamp(0.0, 1.0);
                      final double opacityValue = isLandscape
                          ? ((clampedVal - 0.15) / 0.85).clamp(0.0, 1.0)
                          : clampedVal;
                      final double dimValue = isLandscape
                          ? (clampedVal * 0.45).clamp(0.0, 0.45)
                          : (_controller.animation.value * 1.2).clamp(0.0, 1.0);
                      final surfaceColor = Theme.of(
                        context,
                      ).colorScheme.surface;

                      return IgnorePointer(
                        ignoring: false,
                        child: isLandscape && opacityValue < 1.0
                            ? Stack(
                                children: [
                                  ColoredBox(
                                    color: Colors.black.withValues(
                                      alpha: dimValue,
                                    ),
                                    child: const SizedBox.expand(),
                                  ),
                                  if (opacityValue > 0.001)
                                    ColoredBox(
                                      color: surfaceColor.withValues(
                                        alpha: opacityValue,
                                      ),
                                      child: const SizedBox.expand(),
                                    ),
                                ],
                              )
                            : ColoredBox(
                                color: surfaceColor.withValues(
                                  alpha: isLandscape
                                      ? 1.0
                                      : math.max(dimValue, opacityValue),
                                ),
                                child: const SizedBox.expand(),
                              ),
                      );
                    },
                  ),
                ),

                // Layer 3: Morphing Miniplayer / Expanded NowPlaying / QueueView (above navigation)
                LayoutId(
                  id: _NavigationLayerSlot.player,
                  child: Selector<CurrentMusicProvider, bool>(
                    selector: (_, p) => p.currentTrack != null,
                    builder: (context, hasTrack, _) {
                      return MiniplayerPresenceTransition(
                        hasTrack: hasTrack,
                        child: NowPlaying(
                          animation: _controller.animation,
                          bottomInset: bottom ?? 0.0,
                          navBarHeight: isLandscape ? 0.0 : 80.0,
                          navRailWidth: isLandscape
                              ? 80.0 + MediaQuery.viewPaddingOf(context).left
                              : 0.0,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

enum _NavigationLayerSlot { rail, content, overlay, player }

/// Lays out [NavigationRail], tab content, dimming overlay, and [NowPlaying] in
/// stacked layers so the collapsed Miniplayer clears the actual measured rail
/// width while Expanded NowPlaying and QueueView fill the entire screen above
/// navigation with zero left-side gap.
class _NavigationLayerDelegate extends MultiChildLayoutDelegate {
  final Animation<double>? animation;

  _NavigationLayerDelegate({required this.animation})
      : super(relayout: animation);

  @override
  void performLayout(Size size) {
    double railWidth = 0.0;
    if (hasChild(_NavigationLayerSlot.rail)) {
      final Size railSize = layoutChild(
        _NavigationLayerSlot.rail,
        BoxConstraints(
          minWidth: 0.0,
          maxWidth: double.infinity,
          minHeight: size.height,
          maxHeight: size.height,
        ),
      );
      positionChild(_NavigationLayerSlot.rail, Offset.zero);
      railWidth = railSize.width.clamp(0.0, size.width);
    }

    if (hasChild(_NavigationLayerSlot.content)) {
      final double contentWidth = math.max(0.0, size.width - railWidth);
      layoutChild(
        _NavigationLayerSlot.content,
        BoxConstraints.tight(Size(contentWidth, size.height)),
      );
      positionChild(_NavigationLayerSlot.content, Offset(railWidth, 0.0));
    }

    if (hasChild(_NavigationLayerSlot.overlay)) {
      layoutChild(_NavigationLayerSlot.overlay, BoxConstraints.tight(size));
      positionChild(_NavigationLayerSlot.overlay, Offset.zero);
    }

    if (hasChild(_NavigationLayerSlot.player)) {
      final double t = (animation?.value ?? 0.0).clamp(0.0, 1.0);
      final double playerLeft = railWidth * (1.0 - t);
      final double playerWidth = math.max(0.0, size.width - playerLeft);
      layoutChild(
        _NavigationLayerSlot.player,
        BoxConstraints.tight(Size(playerWidth, size.height)),
      );
      positionChild(_NavigationLayerSlot.player, Offset(playerLeft, 0.0));
    }
  }

  @override
  bool shouldRelayout(_NavigationLayerDelegate oldDelegate) {
    return oldDelegate.animation != animation;
  }
}
