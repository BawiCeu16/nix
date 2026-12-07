# Milestone 1 Navigation Controller Lifecycle & Architecture Report

**Explorer**: `explorer_m1_2` (Navigation Controller Lifecycle Explorer)  
**Milestone**: M1 (Navigation Shell & Inset Propagation)  
**Target Files**:
- `lib/ui/screens/controllers/navigation_controller.dart`
- `lib/ui/screens/navigation_screen.dart`  
**Date**: 2026-11-03T20:43:00Z  

---

## 1. Observation

### 1.1 Unmount & Deactivation Crash in `NavigationScreenController.disposeController`
During E2E testing (identified by `challenger_e2e_1` in `.agents/teamwork/challenger_e2e_1/handoff.md:117-131`), unmounting `NavigationScreen` threw the following unhandled Flutter exception:
```
══╡ EXCEPTION CAUGHT BY WIDGETS LIBRARY ╞═══════════════════════════════════════════════════════════
The following assertion was thrown while finalizing the widget tree:
Looking up a deactivated widget's ancestor is unsafe.
At this point the state of the widget's element tree is no longer stable.
To safely refer to a widget's ancestor in its dispose() method, save a reference to the ancestor by
calling dependOnInheritedWidgetOfExactType() in the widget's didChangeDependencies() method.

When the exception was thrown, this was the stack:
#5      ReadContext.read (package:provider/src/provider.dart:683:21)
#6      NavigationScreenController.disposeController (package:nix/ui/screens/controllers/navigation_controller.dart:137:13)
#7      _NavigationScreenState.dispose (package:nix/ui/screens/navigation_screen.dart:58:17)
```

In `lib/ui/screens/controllers/navigation_controller.dart:136-139`:
```dart
  void disposeController(BuildContext context) {
    context.read<CurrentMusicProvider>().removeListener(_playbackListener);
    animation.dispose();
  }
```

In `lib/ui/screens/navigation_screen.dart:56-61`:
```dart
  @override
  void dispose() {
    _controller.disposeController(context);
    _controller.dispose();
    super.dispose();
  }
```

### 1.2 Exhaustive Audit of `BuildContext` Usages in `NavigationScreenController`
Direct inspection of `lib/ui/screens/controllers/navigation_controller.dart` reveals 5 occurrences where `BuildContext` is passed as a parameter:

| Line # | Method / Signature | `context` Usage | Lifecycle / Safety Assessment |
|---|---|---|---|
| 25 | `void init(TickerProvider vsync, BuildContext context)` | `final musicProvider = context.read<CurrentMusicProvider>();` (Line 44) | Called once in `_NavigationScreenState.initState()`. Safe for initial lookup, but `musicProvider` is stored only as a local closure variable, forcing `disposeController` to re-query `context`. |
| 66 | `void updateBottomInset(BuildContext context)` | `double? newBottom = MediaQuery.viewPaddingOf(context).bottom;` (Line 67) | Called during `NavigationScreen.build()`. Element is active, so `MediaQuery.viewPaddingOf` is safe, but schedules `notifyListeners()` via `addPostFrameCallback`. |
| 77 | `Future<void> handlePopInvoked({required bool didPop, required BuildContext context, required WillPopProvider willPop})` | `ModalRoute.of(context)` (Line 88), `Navigator.of(context, rootNavigator: true).pop()` (Line 93) | Invoked by `PopScope.onPopInvokedWithResult`. Safe if `context.mounted`, but lacks a mounted check to guard against popping after unmount. |
| 113 | `Widget buildTabNavigator({required BuildContext context, required int index, required Widget page})` | `ModalRoute.of(context)` (Line 118), `MaterialPageRoute(builder: (context) => page)` (Line 128) | Called synchronously inside `NavigationScreen.build()`. Safe. |
| 136 | `void disposeController(BuildContext context)` | `context.read<CurrentMusicProvider>().removeListener(_playbackListener);` (Line 137) | **FATAL DEFECT**. Called during `_NavigationScreenState.dispose()` when the element lifecycle is defunct (`_ElementLifecycle.defunct`). Unconditionally throws `Looking up a deactivated widget's ancestor is unsafe`. |

### 1.3 Double Disposal Code Smell in `_NavigationScreenState.dispose()`
In `_NavigationScreenState.dispose()` (`navigation_screen.dart:57-61`):
1. `_controller.disposeController(context);` is called (which disposes `animation`).
2. `_controller.dispose();` is called (which calls `ChangeNotifier.dispose()`).
If `NavigationScreenController` overrides `dispose()` without a guard boolean `_isDisposed`, `animation.dispose()` would be called twice or `notifyListeners()` could be called post-disposal from queued `addPostFrameCallback` handlers.

### 1.4 Baseline Test Execution & Static Analysis
- `flutter analyze` runs with zero errors: `No issues found! (ran in 5.3s)`.
- All 24 baseline tests in `test/widget_test.dart` and `test/widgets/` pass without failure: `00:09 +24: All tests passed!`.
- Tier 1 navigation test `T1-NAV-01` (`flutter test test/e2e/tier1_feature_coverage_test.dart --plain-name="T1-NAV-01"`) currently fails specifically on the missing `NavigationRail`: `Expected: exactly one matching candidate, Actual: Found 0 widgets with type "NavigationRail"`.

---

## 2. Logic Chain

### 2.1 The Flutter Deactivation Assertion Mechanics
1. **From Observation 1.1**: When a widget tree unmounts or replaces `NavigationScreen` (e.g. during test teardown or navigation transition), Flutter calls `deactivate()` on the `StatefulElement`, setting its lifecycle to `_ElementLifecycle.inactive`.
2. At the end of the frame, during element tree finalization, Flutter calls `State.dispose()`, where the element lifecycle transitions to `_ElementLifecycle.defunct`.
3. In `Element.getElementForInheritedWidgetOfExactType<T>()` (which `ReadContext.read<T>()` executes), Flutter asserts:
   ```dart
   assert(_lifecycle == _ElementLifecycle.active, "Looking up a deactivated widget's ancestor is unsafe.");
   ```
4. Because `NavigationScreenController.disposeController(BuildContext context)` calls `context.read<CurrentMusicProvider>()` from `State.dispose()`, the assertion fails 100% of the time on unmount.

### 2.2 Provider Caching Architecture
1. **From Observation 1.2**: In `NavigationScreenController.init`, `context.read<CurrentMusicProvider>()` is already invoked while the element is active.
2. If `NavigationScreenController` declares a private field `CurrentMusicProvider? _musicProvider;`, it can cache the reference immediately upon initialization:
   ```dart
   _musicProvider = context.read<CurrentMusicProvider>();
   _playbackListener = () => _onPlaybackChanged(_musicProvider!);
   _musicProvider!.addListener(_playbackListener);
   ```
3. During disposal, `disposeController` can directly execute:
   ```dart
   _musicProvider?.removeListener(_playbackListener);
   _musicProvider = null;
   ```
   This requires zero ancestor lookups and eliminates the need to pass `BuildContext` into `disposeController()`.
4. To strictly satisfy the Flutter documentation advice (*"save a reference to the ancestor by calling dependOnInheritedWidgetOfExactType() in the widget's didChangeDependencies() method"*), `NavigationScreenController` should also expose `void didChangeDependencies(BuildContext context)`. If an ancestor replaces `CurrentMusicProvider`, the controller swaps listeners seamlessly.

### 2.3 Post-Frame Callback Safety & Idempotent Disposal
1. In `NavigationScreenController`, several callbacks (`animation.addListener`, `updateBottomInset`, `_onPlaybackChanged`) schedule listener notifications via `WidgetsBinding.instance.addPostFrameCallback`.
2. If the widget unmounts before a scheduled post-frame callback fires, invoking `notifyListeners()` or `animation.value = 0.0` throws:
   `FlutterError: A NavigationScreenController was used after being disposed` or `AnimationController.value cannot be set after dispose()`.
3. By introducing a boolean flag `bool _isDisposed = false;`:
   - Every `addPostFrameCallback` checks `if (!_isDisposed) { ... }`.
   - `disposeController()` checks `if (_isDisposed) return; _isDisposed = true;`.
   - Overriding `ChangeNotifier.dispose()` ensures that calling either `_controller.dispose()` or `_controller.disposeController()` is idempotent and safe against double-disposal.

### 2.4 Animation & Navigation Shell Behavior: Portrait vs Landscape
1. **Portrait Navigation Dynamics**:
   - Bottom `NavigationBar` height: 80.0 px.
   - Background page content sized height: `MediaQuery.of(context).size.height - (1 - animation.value) * (80.0 + bottom)`.
   - When the NowPlaying sheet expands (`animation.value` transitions from 0.0 to 1.0):
     - Background content scales from 1.0 down to 0.9 with rounded corners up to 42.0 px.
     - `NavigationBar` translates downward off-screen: `Transform.translate(offset: Offset(0, (animation.value * (20.0 + bottom)).clamp(0, 120)))`.
     - `NowPlaying` expands vertically to cover the screen.
2. **Landscape Navigation Dynamics (`isLandscape = width > height`)**:
   - Bottom `NavigationBar` is NOT rendered (`findsNothing`).
   - Leading `NavigationRail` is rendered at width ~80.0 px (`>= 72.0 px` per `T1-NAV-04`).
   - Collapsed Miniplayer state (`animation.value == 0.0`):
     - `NavigationRail` remains pinned and interactive on the leading edge.
     - Miniplayer sits flush at bottom (`Y = 390.0`, `navBarHeight = 0.0` per `T1-MINI-01`).
     - Miniplayer left margin/offset clears the rail (`X >= 72.0` per `T1-MINI-02`).
   - Expanded NowPlaying state (`animation.value == 1.0`):
     - `NowPlaying` expands into a full-screen 2-column layout (Artwork left, Controls right per `T1-EXP-01`).
     - Player dimmer overlay (`Positioned.fill` with `opacityValue = animation.value`) dims the background shell.
     - `NavigationRail` should translate smoothly off-screen to the left:
       `Transform.translate(offset: Offset(-(animation.value * 80.0).clamp(0, 80), 0), child: ...)`
       This mirrors the portrait `NavigationBar` downward slide, preventing accidental tab taps while scrubbing playback or reordering queue items.
   - Pinned vs Collapsing:
     - The rail remains **pinned** during all standard user navigation and content scrolling.
     - The rail **collapses/slides out** only when the NowPlaying sheet expands into its modal full-screen state.

### 2.5 Tab Navigator State Persistence Across Rebuilds
1. `NavigationScreenController` maintains 4 separate `GlobalKey<NavigatorState>` instances:
   `final List<GlobalKey<NavigatorState>> navigatorKeys = [ GlobalKey<NavigatorState>(), ... ];`
2. In `NavigationScreen`, the 4 tabs are held in an `IndexedStack(index: _controller.selectedIndex, children: ...)`.
3. Because `IndexedStack` maintains the state of all children in the element tree simultaneously, sub-routes (e.g. browsing inside `PlaylistsPage` in Library) remain alive and unmounted when switching to other tabs (`T1-NAV-03`).
4. **Orientation Rotation Resilience**:
   - `_NavigationScreenState` is preserved across orientation changes.
   - To prevent unmounting sub-navigators during rotation, the worker must ensure `IndexedStack` maintains a stable widget hierarchy. Avoid placing `IndexedStack` in a conditional `Row([rail, child])` in landscape vs `Stack([child, navBar])` in portrait where mismatched element types at the same slot force element deactivation.
   - Instead, maintaining `Stack` with `Positioned` in both portrait and landscape guarantees zero reparenting or reconciliation disruptions.

---

## 3. Caveats

1. **`NowPlaying` Constructor Contract**:
   `NavigationScreen` will pass `navBarHeight: isLandscape ? 0.0 : 80.0` and `navRailWidth: isLandscape ? 80.0 : 0.0` to `NowPlaying`. As noted in Section 1, `NowPlaying` currently expects only `animation` and `bottomInset`. The M2 Worker must add these parameters, or M1 Worker can supply them once M2 updates `NowPlaying`.
2. **`minWidth` on `NavigationRail`**:
   The E2E test `T1-NAV-04` asserts `railRect.width >= 72.0`. M3 `NavigationRail` standard width is 80.0 px (or `minWidth: 80.0`), which satisfies this constraint. `minExtendedWidth` should not be used unless extended rail mode is explicitly requested.
3. **Multi-Window and Split-Screen**:
   In split-screen where aspect ratio is narrow (e.g. `600x600` square ratio tested in `RES-09`), the condition `MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height` correctly evaluates to `false`, retaining the bottom `NavigationBar` as required by `RES-09`.

---

## 4. Conclusion & Concrete Recommendations

### 4.1 Recommended Refactoring for `lib/ui/screens/controllers/navigation_controller.dart`

Apply the following complete, drop-in refactored implementation to eliminate the deactivation bug, protect post-frame callbacks, and support provider dependency changes:

```dart
// lib/ui/screens/controllers/navigation_controller.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

class NavigationScreenController extends ChangeNotifier {
  int _selectedIndex = 0;
  int get selectedIndex => _selectedIndex;

  late final AnimationController animation;
  double? bottom;
  bool _isPlayerOpen = false;
  bool get isPlayerOpen => _isPlayerOpen;

  final List<GlobalKey<NavigatorState>> navigatorKeys = [
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
    GlobalKey<NavigatorState>(),
  ];

  CurrentMusicProvider? _musicProvider;
  late final VoidCallback _playbackListener;
  bool _isDisposed = false;
  bool get isDisposed => _isDisposed;

  /// Initializes the controller with vsync and safely caches CurrentMusicProvider.
  void init(TickerProvider vsync, BuildContext context) {
    animation = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 500),
      upperBound: 2.1,
      lowerBound: -0.1,
      value: 0.0,
    );

    animation.addListener(() {
      if (_isDisposed) return;
      final bool isOpen = animation.value > 0.01;
      if (isOpen != _isPlayerOpen) {
        _isPlayerOpen = isOpen;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isDisposed) {
            notifyListeners();
          }
        });
      }
    });

    _musicProvider = context.read<CurrentMusicProvider>();
    _playbackListener = () {
      if (_musicProvider != null) {
        _onPlaybackChanged(_musicProvider!);
      }
    };
    _musicProvider!.addListener(_playbackListener);
  }

  /// Alias for init to match naming conventions if required.
  void initController(TickerProvider vsync, BuildContext context) =>
      init(vsync, context);

  /// Synchronizes cached provider if inherited dependencies update.
  void didChangeDependencies(BuildContext context) {
    if (_isDisposed) return;
    final newProvider = Provider.of<CurrentMusicProvider>(context, listen: false);
    if (_musicProvider != newProvider) {
      _musicProvider?.removeListener(_playbackListener);
      _musicProvider = newProvider;
      _musicProvider?.addListener(_playbackListener);
    }
  }

  void _onPlaybackChanged(CurrentMusicProvider provider) {
    if (_isDisposed) return;
    if (provider.currentTrack != null && animation.value < 0.0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed && animation.value < 0.0) {
          animation.value = 0.0;
        }
      });
    }
  }

  void setSelectedIndex(int index) {
    if (_selectedIndex != index) {
      _selectedIndex = index;
      notifyListeners();
    }
  }

  void updateBottomInset(BuildContext context) {
    if (_isDisposed) return;
    double? newBottom = MediaQuery.viewPaddingOf(context).bottom;
    if (newBottom == 0) newBottom = null;
    if (bottom != newBottom) {
      bottom = newBottom;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_isDisposed) {
          notifyListeners();
        }
      });
    }
  }

  Future<void> handlePopInvoked({
    required bool didPop,
    required BuildContext context,
    required WillPopProvider willPop,
  }) async {
    if (_isDisposed || !context.mounted) return;
    debugPrint(
      "NavigationScreenController: handlePopInvoked. didPop: $didPop, handler isNull: ${willPop.handler == null}",
    );
    if (didPop) return;

    // 1. Handle dialogs or pages pushed on top of the root navigator first
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) {
      debugPrint(
        "NavigationScreenController: popping top route on root navigator",
      );
      Navigator.of(context, rootNavigator: true).pop();
      return;
    }

    // 2. Ask the provider if the player is open and needs to be closed
    final canPopApp = willPop.handler != null ? willPop.handler!() : true;
    debugPrint("NavigationScreenController: canPopApp: $canPopApp");
    if (!canPopApp) return;

    // 3. If player is closed, check if the current tab has a page to go back to
    final currentNavigator = navigatorKeys[_selectedIndex].currentState;
    if (currentNavigator != null && currentNavigator.canPop()) {
      currentNavigator.pop();
      return;
    }

    // 4. If at the root of the tab and player is closed, allow app to close
    SystemNavigator.pop();
  }

  Widget buildTabNavigator({
    required BuildContext context,
    required int index,
    required Widget page,
  }) {
    final route = ModalRoute.of(context);
    final isCurrent = route == null || route.isCurrent;
    final canPopTab = isCurrent && !_isPlayerOpen;

    return PopScope(
      canPop: canPopTab,
      child: Navigator(
        key: navigatorKeys[index],
        onGenerateRoute: (settings) {
          return MaterialPageRoute(
            builder: (context) => page,
            settings: settings,
          );
        },
      ),
    );
  }

  /// Safely disposes controller resources without querying deactivated BuildContext.
  /// [context] parameter is retained as optional for backward compatibility.
  void disposeController([BuildContext? context]) {
    if (_isDisposed) return;
    _isDisposed = true;
    _musicProvider?.removeListener(_playbackListener);
    _musicProvider = null;
    animation.dispose();
  }

  @override
  void dispose() {
    disposeController();
    super.dispose();
  }
}
```

### 4.2 Recommended Updates in `lib/ui/screens/navigation_screen.dart`

1. **State Lifecycle Updates**:
   ```dart
   @override
   void didChangeDependencies() {
     super.didChangeDependencies();
     _controller.didChangeDependencies(context);
   }

   @override
   void dispose() {
     _controller.dispose();
     super.dispose();
   }
   ```
2. **Orientation Detection**:
   ```dart
   final bool isLandscape = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
   final double navBarHeight = isLandscape ? 0.0 : 80.0;
   final double navRailWidth = isLandscape ? 80.0 : 0.0;
   ```
3. **Adaptive Shell Structure with Pinned / Slide Animation**:
   - In portrait: Render `NavigationBar` translating down:
     `Transform.translate(offset: Offset(0, (_controller.animation.value * (20.0 + (bottom ?? 0))).clamp(0, 120)))`
   - In landscape: Render `NavigationRail` translating left:
     `Transform.translate(offset: Offset(-(_controller.animation.value * navRailWidth).clamp(0, navRailWidth), 0), child: ...)`
   - Wrap `NavigationRail` in `SafeArea(bottom: false, right: false, child: ...)` to handle display cutouts properly (`TC-CORNER-INSET-01`).
   - Content area `Positioned.fill`:
     ```dart
     Positioned.fill(
       left: isLandscape ? navRailWidth : 0.0,
       bottom: isLandscape ? 0.0 : (80.0 + (bottom ?? 0)),
       child: ... IndexedStack ...,
     )
     ```
   - Pass insets to `NowPlaying`:
     ```dart
     NowPlaying(
       animation: _controller.animation,
       bottomInset: bottom ?? 0.0,
       // navBarHeight: navBarHeight,
       // navRailWidth: navRailWidth,
     )
     ```

---

## 5. Verification Method

### 5.1 Verification Commands
Execute the following verification commands to independently validate the implementation:

1. **Run Unit & E2E Navigation Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --plain-name="T1-NAV"
   ```
   *Expected*: Passes all 5 navigation tests (`T1-NAV-01` to `T1-NAV-05`), verifying `NavigationRail` rendering, tab switching, state persistence, clearance, and back navigation.

2. **Run Cross-Feature Background Audio + Navigation Test**:
   ```bash
   flutter test test/e2e/tier3_cross_feature_test.dart --plain-name="E2E-T3-01"
   ```
   *Expected*: Passes `E2E-T3-01`, verifying tab switching while audio is actively playing.

3. **Verify Clean Unmount Lifecycle (No Deactivation Errors)**:
   ```bash
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --plain-name="Scenario 1"
   ```
   *Expected*: Passes without throwing `Looking up a deactivated widget's ancestor is unsafe` when unmounting `OnboardingPage` or `NavigationScreen`.

4. **Verify Baseline Widget Test Suite**:
   ```bash
   flutter test test/widget_test.dart test/widgets/
   ```
   *Expected*: All 24 baseline tests pass.

5. **Static Analysis**:
   ```bash
   flutter analyze
   ```
   *Expected*: `No issues found!`.

### 5.2 Invalidation Conditions
- Any occurrence of `context.read` inside `disposeController()` or `dispose()`.
- Double disposal crashes caused by calling `animation.dispose()` twice.
- Tab navigator sub-routes resetting to index 0 on screen rotation.
- `NavigationRail` width measuring less than 72.0 px in landscape.
