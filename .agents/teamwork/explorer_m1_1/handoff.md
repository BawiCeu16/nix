# Handoff Report: Navigation Screen Responsive Shell Architecture (FEAT-01 & FEAT-02)

**Author**: `explorer_m1_1` (Navigation Shell Explorer)  
**Target Milestone**: `M1_Navigation_Shell`  
**Exclusive Target File**: `lib/ui/screens/navigation_screen.dart`  
**Date**: 2026-11-03T20:37:00Z  

---

## 1. Observation

### 1.1 Existing Layout Composition in `lib/ui/screens/navigation_screen.dart`
Direct inspection of `lib/ui/screens/navigation_screen.dart` (lines 85–256) reveals the existing widget hierarchy:
- Root wrapper: `Consumer<WillPopProvider>` -> `PopScope` (lines 72–83) handling Android/system back navigation via `_controller.handlePopInvoked`.
- Scaffold: `Scaffold(resizeToAvoidBottomInset: false, body: SizedBox(height: double.infinity, child: Stack(...)))` (lines 85–90).
- Inside the `Stack`:
  1. **Background Page Content (lines 92–150)**: `AnimatedBuilder` wrapping `SizedBox(height: MediaQuery.of(context).size.height - (1 - _controller.animation.value.clamp(0.0, 1.0)) * (80.0 + (bottom ?? 0)))`, containing `Transform.scale` (scaling down 1.0 -> 0.9), `ClipRRect` (corner radius 0 -> 42), and `IndexedStack` hosting 4 tab navigators (`HomePage`, `SearchPage`, `LibraryPage`, `SettingsPage`) created via `_controller.buildTabNavigator(...)`.
  2. **Bottom Navigation Bar (lines 153–203)**: `Align(alignment: Alignment.bottomCenter)` wrapping an `AnimatedBuilder` that translates vertically on sheet expansion (`Transform.translate(offset: Offset(0, clamp(0, 120)))`), holding a `Column` with `ExpressiveMiniplayerShadow` and `NavigationBar`.
  3. **Player Overlay Dimming (lines 206–238)**: `Positioned.fill` covering the body with `IgnorePointer` and animated black + surface dimming.
  4. **Morphing Player Layer (lines 241–252)**: `Selector<CurrentMusicProvider, bool>` -> `MiniplayerPresenceTransition` -> `NowPlaying(animation: _controller.animation, bottomInset: bottom ?? 0.0)`.

### 1.2 Orientation & Breakpoint Contract Observations
- In `test/e2e/tier2_boundary_corner_test.dart` lines 68–71:
  ```dart
  if (res.width > res.height) {
    expect(find.byType(NavigationRail), findsOneWidget);
  }
  ```
- In `test/e2e/tier2_boundary_corner_test.dart` lines 90–98:
  ```dart
  testWidgets('RES-09: Square aspect ratio (600x600) retains portrait bottom bar', (tester) async {
    tester.setViewport(E2EResolutions.squareRatio);
    await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
    await tester.pumpAndSettle();

    tester.expectNoOverflow();
    // When width == height (not landscape width > height), bottom navigation bar is used
    expect(find.byType(NavigationBar), findsOneWidget);
  });
  ```
- In `PROJECT.md` line 48:
  ```dart
  final bool isLandscape = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
  final double navBarHeight = isLandscape ? 0.0 : 80.0;
  final double navRailWidth = isLandscape ? 80.0 : 0.0;
  ```
- **Finding**: The condition for landscape mode in `NavigationScreen` is strictly `MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height`. It MUST NOT be `width >= 600` because a 600x600 square viewport must retain `NavigationBar`.

### 1.3 Test Suite Expectations on `NavigationRail` and Insets
- `test/e2e/tier1_feature_coverage_test.dart` lines 96–100:
  ```dart
  expect(find.byType(NavigationRail), findsOneWidget, reason: 'NavigationRail must be present in landscape');
  expect(find.byType(NavigationBar), findsNothing, reason: 'NavigationBar must be absent in landscape');
  final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
  expect(rail.destinations.length, 4);
  ```
- `test/e2e/tier1_feature_coverage_test.dart` lines 110–128:
  Tab switching via `NavigationRail` targets icons:
  `FlutterRemix.search_line`, `FlutterRemix.music_2_line`, `FlutterRemix.settings_3_line`, `FlutterRemix.home_line`.
- `test/e2e/tier1_feature_coverage_test.dart` line 171 (`T1-NAV-04`):
  ```dart
  final railRect = tester.getRect(railFinder);
  expect(railRect.width, greaterThanOrEqualTo(72.0));
  ```
- `test/e2e/tier1_feature_coverage_test.dart` line 758 (`T1-MINI-02`):
  ```dart
  final miniRect = tester.getRect(find.byType(NowPlaying));
  expect(miniRect.left, greaterThanOrEqualTo(72.0), reason: 'Miniplayer must not occlude NavigationRail');
  ```
- `test/e2e/tier2_boundary_corner_test.dart` lines 265–267 (`TC-CORNER-INSET-01`):
  ```dart
  final railTopLeft = tester.getTopLeft(rail);
  expect(railTopLeft.dx, greaterThanOrEqualTo(59.0));
  ```
  With asymmetrical leading notch (`left: 59px`), the `NavigationRail` top-left coordinate must satisfy `dx >= 59.0`.

### 1.4 Unmount Deactivation Bug Observed During Test Execution
Running `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 1: NavigationScreen"` yielded:
```
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
Expected: null
  Actual: FlutterError:<Looking up a deactivated widget's ancestor is unsafe.
          At this point the state of the widget's element tree is no longer stable.
          To safely refer to a widget's ancestor in its dispose() method, save a reference to the
ancestor by calling dependOnInheritedWidgetOfExactType() in the widget's didChangeDependencies()
method.>
Expected no layout exception, but encountered: Looking up a deactivated widget's ancestor is unsafe.
```
In `lib/ui/screens/navigation_screen.dart` line 58:
```dart
  @override
  void dispose() {
    _controller.disposeController(context);
    _controller.dispose();
    super.dispose();
  }
```
And in `lib/ui/screens/controllers/navigation_controller.dart` line 137:
```dart
  void disposeController(BuildContext context) {
    context.read<CurrentMusicProvider>().removeListener(_playbackListener);
    animation.dispose();
  }
```
Calling `context.read<CurrentMusicProvider>()` during `dispose()` is an anti-pattern that crashes widget tests when `NavigationScreen` unmounts. Caching the provider reference in `NavigationScreenController.init(...)` and changing `disposeController()` to take no parameters fixes this.

---

## 2. Logic Chain

### 2.1 Orientation Condition Derivation
1. `RES-09` in `tier2_boundary_corner_test.dart` specifies that a square aspect ratio (`Size(600, 600)`) must retain `NavigationBar` and must not render `NavigationRail`.
2. Evaluating `width >= 600` on `Size(600, 600)` evaluates to `true`, which would erroneously activate `NavigationRail` in square viewports.
3. Evaluating `width > height` on `Size(600, 600)` evaluates to `false` (`600 > 600` is false), retaining `NavigationBar`.
4. Across all landscape test profiles (`640x360`, `844x390`, `915x412`, `1280x800`, `960x320`, `800x300`), `width > height` is universally `true`.
5. **Conclusion**: The orientation condition must strictly be:
   ```dart
   final Size screenSize = MediaQuery.sizeOf(context);
   final bool isLandscape = screenSize.width > screenSize.height;
   ```

### 2.2 Layout Hierarchy: `Row` vs `Stack`
1. Requirement `T1-MINI-02` asserts that `tester.getRect(find.byType(NowPlaying)).left >= 72.0`.
2. Requirement `T1-NAV-04` asserts that `tester.getRect(find.byType(NavigationRail)).width >= 72.0`.
3. If `NowPlaying` and `IndexedStack` were arranged in a raw full-screen `Stack`, `NowPlaying` would start at `x = 0`, failing `T1-MINI-02` unless explicitly offset, and `IndexedStack` pages would render under the rail.
4. By structuring `Scaffold.body` as a `Row`:
   ```dart
   Row(
     children: [
       if (isLandscape)
         SafeArea(
           right: false,
           bottom: false,
           child: NavigationRail(...),
         ),
       Expanded(
         child: SizedBox(
           height: double.infinity,
           child: Stack(
             children: [ ... ],
           ),
         ),
       ),
     ],
   )
   ```
5. In landscape:
   - `NavigationRail` occupies the leading side with width `minWidth: 80.0`.
   - `Expanded` takes the remainder: `screenWidth - railWidth`.
   - `NowPlaying` resides inside `Expanded`, meaning its global left coordinate automatically equals the rail width (`80.0 >= 72.0`), cleanly satisfying `T1-MINI-02` without requiring coordinate patches in `NowPlaying`.
   - Content inside `IndexedStack` is automatically constrained to `screenWidth - railWidth`, preventing horizontal overflow and rail occlusion.
6. In portrait:
   - `isLandscape` is `false`. The `if (isLandscape)` block evaluates to nothing.
   - `Row` contains only `Expanded`, which takes the full `screenWidth`.
   - The tree behaves identically to the original layout.

### 2.3 Safe Area & Notch Inset Handling
1. `TC-CORNER-INSET-01` tests an asymmetric leading notch (`padding.left = 59.0`).
2. Wrapping `NavigationRail` with `SafeArea(right: false, bottom: false, child: NavigationRail(...))` ensures:
   - When `padding.left > 0`, `SafeArea` indents `NavigationRail` by `padding.left` (e.g. 59.0).
   - `tester.getTopLeft(rail).dx` equals `59.0 >= 59.0`, satisfying `TC-CORNER-INSET-01`.
   - `bottom: false` ensures `NavigationRail` destinations are not vertically compressed by home-indicator insets, preventing overflows on ultra-short viewports (`960x320`, `800x300`).

### 2.4 Bottom Navigation Bar & Shadow Conditional Rendering
1. `T1-NAV-01` requires `NavigationBar` to be absent (`findsNothing`) in landscape.
2. `ExpressiveMiniplayerShadow` is designed to sit directly above `NavigationBar`.
3. In landscape, miniplayer sits flush at the bottom of the screen (`miniRect.bottom == 390.0`). There is no bottom navigation bar underneath.
4. Therefore, the entire bottom navigation section (the `Align(alignment: Alignment.bottomCenter, ...)` widget containing `ExpressiveMiniplayerShadow` and `NavigationBar`) must be guarded by `if (!isLandscape)`.

### 2.5 Background Page Scaling Height Calculation
1. In portrait, `IndexedStack` height is scaled down on sheet expansion using:
   `screenSize.height - (1 - animation.value) * (80.0 + (bottom ?? 0))`
2. In landscape, there is no bottom bar (`navBarHeight = 0.0`).
3. Defining:
   ```dart
   final double effectiveNavBarHeight = isLandscape ? 0.0 : (80.0 + (bottom ?? 0));
   ```
   Ensures that in landscape, `(1 - animation.value) * effectiveNavBarHeight` evaluates to `0.0`, granting the content full viewport height (`screenSize.height`) while preserving the card scale-down (`Transform.scale`) and corner radius morphing (`ClipRRect`) during sheet expansion.

---

## 3. Caveats

1. **`NowPlaying` Constructor Parameters**: `PROJECT.md § Interface Contracts` specifies `NowPlaying({..., double navBarHeight = 80.0, double navRailWidth = 0.0})`. However, `NowPlaying` in `lib/ui/miniplayer/now_playing.dart` currently only takes `animation` and `bottomInset`. Milestone 2 (M2) is designated to update `now_playing.dart`. `M1 Worker` must NOT edit `now_playing.dart` (which is outside M1 exclusive file boundary). By placing `NowPlaying` inside `Expanded`, rail clearance (`left >= 72.0`) is satisfied automatically at the shell level.
2. **`NavigationScreenController` Dispose Signature**: If `explorer_m1_2` / `worker_m1` updates `NavigationScreenController.disposeController()` to remove the `BuildContext context` parameter, `NavigationScreenState.dispose()` must be updated accordingly from `_controller.disposeController(context)` to `_controller.disposeController()`.

---

## 4. Conclusion & Recommended Implementation

### 4.1 Exact Code Structure for `lib/ui/screens/navigation_screen.dart`

```dart
import 'package:flutter/material.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/widgets/expressive_miniplayer_shadow.dart';
import 'package:nix/ui/miniplayer/widgets/miniplayer_presence_transition.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/controllers/navigation_controller.dart';

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen>
    with SingleTickerProviderStateMixin {
  late final NavigationScreenController _controller;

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
  }

  @override
  void dispose() {
    // Note: If NavigationScreenController caches CurrentMusicProvider, call without context
    _controller.disposeController(context);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _controller.updateBottomInset(context);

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
              canPop: false,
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
            body: Row(
              children: [
                if (isLandscape)
                  SafeArea(
                    right: false,
                    bottom: false,
                    child: NavigationRail(
                      minWidth: 80.0,
                      backgroundColor: Theme.of(context).colorScheme.surface,
                      selectedIndex: _controller.selectedIndex,
                      onDestinationSelected: _controller.setSelectedIndex,
                      labelType: NavigationRailLabelType.all,
                      destinations: _navRailDestinations,
                    ),
                  ),
                Expanded(
                  child: SizedBox(
                    height: double.infinity,
                    child: Stack(
                      children: [
                        // Background Page Content (Scales down)
                        AnimatedBuilder(
                          animation: _controller.animation,
                          builder: (context, child) {
                            return SizedBox(
                              height:
                                  screenSize.height -
                                  (1 -
                                          (_controller.animation.value)
                                              .clamp(0.0, 1.0)) *
                                      effectiveNavBarHeight,
                              child: Transform.scale(
                                scale:
                                    (1 -
                                            _controller.animation.value
                                                .clamp(0.0, 1.0)) /
                                        10 +
                                    0.9,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    (_controller.animation.value * 150.0)
                                        .clamp(0.0, 42.0),
                                  ),
                                  child: child,
                                ),
                              ),
                            );
                          },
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
                                  Consumer2<SettingsProvider,
                                      CurrentMusicProvider>(
                                    builder: (context, settings, music, _) {
                                      final bool isVisible =
                                          settings.showMiniplayerShadow &&
                                          settings.miniplayerShadowStyle ==
                                              MiniplayerShadowStyle
                                                  .expressive &&
                                          music.currentTrack != null;

                                      return ExpressiveMiniplayerShadow(
                                        sheetAnimation:
                                            _controller.animation,
                                        isVisible: isVisible,
                                        shadowOpacity: settings
                                            .miniplayerShadowOpacity,
                                      );
                                    },
                                  ),
                                  MediaQuery(
                                    data: MediaQueryData(
                                      padding: EdgeInsets.only(
                                          bottom: bottom ?? 0),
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

                        // Player Overlay: Opacity (Black + onSecondary Dimming) & Wallpaper
                        Positioned.fill(
                          child: IgnorePointer(
                            ignoring: _controller.animation.value <= 0.01,
                            child: AnimatedBuilder(
                              animation: _controller.animation,
                              builder: (context, child) {
                                if (_controller.animation.value <= 0.01) {
                                  return const SizedBox();
                                }

                                final opacityValue = _controller
                                    .animation.value
                                    .clamp(0.0, 1.0);
                                final dimValue = (_controller
                                            .animation.value *
                                        1.2)
                                    .clamp(0.0, 1.0);
                                final surfaceColor = Theme.of(
                                  context,
                                ).colorScheme.surface;

                                return Stack(
                                  children: [
                                    Container(
                                      color: surfaceColor.withValues(
                                          alpha: dimValue),
                                    ),
                                    Opacity(
                                      opacity: opacityValue,
                                      child: Container(
                                          color: surfaceColor),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        // The Morphing Player Layer — smooth presence fade animation
                        Selector<CurrentMusicProvider, bool>(
                          selector: (_, p) => p.currentTrack != null,
                          builder: (context, hasTrack, _) {
                            return MiniplayerPresenceTransition(
                              hasTrack: hasTrack,
                              child: NowPlaying(
                                animation: _controller.animation,
                                bottomInset: bottom ?? 0.0,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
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
```

---

## 5. Verification Method

### 5.1 Automated Test Execution Commands
Once implemented, the worker can independently verify the implementation with:

```bash
# 1. Verify Tier 1 NavigationScreen feature tests (T1-NAV-01 to T1-NAV-05)
flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 1: NavigationScreen"

# 2. Verify Miniplayer Rail Clearance (T1-MINI-02)
flutter test test/e2e/tier1_feature_coverage_test.dart --name "T1-MINI-02: Miniplayer Rail Clearance"

# 3. Verify Tier 2 Boundary Resolutions & Square Viewport (Area 1)
flutter test test/e2e/tier2_boundary_corner_test.dart --name "Area 1: Boundary Dimensions Matrix"

# 4. Verify Asymmetrical Leading Notch Insets (TC-CORNER-INSET-01)
flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-INSET-01"

# 5. Verify Cross-Feature Background Audio + NavigationRail Tab Switching (E2E-T3-01)
flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-01"

# 6. Verify Static Analysis
flutter analyze
```

### 5.2 Specific Assertions to Inspect
1. `T1-NAV-01`: `find.byType(NavigationRail)` finds 1, `find.byType(NavigationBar)` finds 0, `rail.destinations.length == 4`.
2. `T1-NAV-02`: Tapping `FlutterRemix.search_line`, `music_2_line`, `settings_3_line`, `home_line` transitions between tabs without throwing layout exceptions.
3. `T1-NAV-03`: Pushing a sub-route on `LibraryPage` (e.g. `PlaylistsPage`), switching to `SearchPage`, and switching back keeps `PlaylistsPage` mounted in `IndexedStack`.
4. `T1-NAV-04`: `tester.getRect(find.byType(NavigationRail)).width >= 72.0`.
5. `T1-NAV-05`: `BackButton` inside `SettingsPage` sub-navigator pops properly under `PopScope`.
6. `TC-CORNER-INSET-01`: `tester.getTopLeft(find.byType(NavigationRail)).dx >= 59.0`.
7. `RES-09`: Square viewport (`600x600`) renders `NavigationBar` and zero `NavigationRail`.

### 5.3 Invalidation Conditions
- If `find.byType(NavigationBar)` finds any widget in landscape orientation, the conditional check is broken.
- If `find.byType(NavigationRail)` appears in square mode (600x600), the orientation check was incorrectly written as `width >= 600` instead of `width > height`.
- If `tester.getTopLeft(find.byType(NavigationRail)).dx < 59.0` under asymmetric notch, `SafeArea` was omitted or incorrectly configured.
