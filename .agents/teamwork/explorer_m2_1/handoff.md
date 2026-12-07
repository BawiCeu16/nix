# Handoff Report: Milestone 2 — FEAT-03 Investigation (Miniplayer Inset & DeadSpace Fix)

**Explorer**: explorer_m2_1 (read-only investigation, architecture analysis)  
**Parent Orchestrator**: `a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b`  
**Milestone**: M2_Player_Integrity  
**Date**: 2026-11-04T16:00:00Z  

---

## 1. Observation

### 1.1 Target File Locations and Declarations
1. **`NowPlayingPhysics` Location**:
   - The dispatch prompt referenced `lib/ui/miniplayer/utils/now_playing_physics.dart`. However, inspection of the filesystem confirms that this file does **not** currently exist:
     ```bash
     $ find lib/ui/miniplayer -type f
     lib/ui/miniplayer/controllers/now_playing_controller.dart
     lib/ui/miniplayer/controllers/audio_output_controller.dart
     lib/ui/miniplayer/now_playing.dart
     lib/ui/miniplayer/models/animation_data.dart
     lib/ui/miniplayer/widgets/expressive_miniplayer_shadow.dart
     lib/ui/miniplayer/widgets/top_bar.dart
     lib/ui/miniplayer/widgets/queue_view.dart
     lib/ui/miniplayer/widgets/player_controls.dart
     lib/ui/miniplayer/widgets/bouncing_skip_button.dart
     lib/ui/miniplayer/widgets/track_info.dart
     lib/ui/miniplayer/widgets/lyrics_section.dart
     lib/ui/miniplayer/widgets/miniplayer_presence_transition.dart
     lib/ui/miniplayer/widgets/audio_output_button.dart
     lib/ui/miniplayer/widgets/track_image.dart
     ```
   - `NowPlayingPhysics` is declared directly inside `lib/ui/miniplayer/controllers/now_playing_controller.dart` at lines 20–129.

2. **Hardcoded Bottom Offset Calculation in `NowPlayingPhysics`**:
   - In `lib/ui/miniplayer/controllers/now_playing_controller.dart` (lines 50–93):
     ```dart
     static PlayerAnimationData calculateAnimationData({
       required double progressValue,
       required double maxOffset,
       required double topInset,
       required double bottomInset,
       required bool bounceUp,
       required bool bounceDown,
     }) {
       ...
       final double bottomOffset =
           (-80 * inverseClampedProgressValue +
               progressValue.clamp(-1, 0) * -200) -
           (bottomInset * inverseClampedProgressValue);
     ```
   - The value `80` (representing the portrait bottom `NavigationBar` height) is hardcoded. It does not accept or account for `navBarHeight = 0.0` in landscape mode.

3. **Hardcoded DeadSpace Constant and Gesture Dropping**:
   - In `lib/ui/miniplayer/controllers/now_playing_controller.dart` (line 24):
     ```dart
     static const double deadSpace = 100.0;
     ```
   - In `NowPlayingController`, four primary pointer and drag event handlers check against this static constant:
     - Line 645 (`onPointerDown`):
       ```dart
       if (event.position.dy > screenSize.height - NowPlayingPhysics.deadSpace) {
         return;
       }
       ```
     - Line 661 (`onPointerMove`):
       ```dart
       if (event.position.dy > screenSize.height - NowPlayingPhysics.deadSpace) {
         return;
       }
       ```
     - Line 757–759 (`onVerticalDragUpdate`):
       ```dart
       if (details.globalPosition.dy >
           screenSize.height - NowPlayingPhysics.deadSpace) {
         return;
       }
       ```
     - Line 815–817 (`onHorizontalDragUpdate`):
       ```dart
       if (details.globalPosition.dy >
           screenSize.height - NowPlayingPhysics.deadSpace) {
         return;
       }
       ```
   - On a compact phone in landscape (e.g. `Size(640, 360)`), `screenSize.height - 100.0 = 260.0`. Any touch where `dy > 260.0` is immediately dropped. Because the Miniplayer is 82.0px high and positioned near the bottom, virtually all touches on the Miniplayer fall in this dropped zone.

4. **Missing Inset Parameterization in `NowPlayingController.updateDimensions`**:
   - In `lib/ui/miniplayer/controllers/now_playing_controller.dart` (lines 365–385):
     ```dart
     void updateDimensions({
       required Size screenSize,
       required double topInset,
       required double bottomInset,
     }) {
       final bool firstLoad = offset == 0.0 && prevOffset == 0.0;

       this.screenSize = screenSize;
       maxOffset = screenSize.height;
       sMaxOffset = screenSize.width;
       this.topInset = topInset;
       this.bottomInset = bottomInset;

       if (firstLoad) {
         if (_sheetAnimation.value < 0.0) {
           _sheetAnimation.value = 0.0;
         }
         offset = _sheetAnimation.value * maxOffset;
         prevOffset = offset;
       }
     }
     ```
   - `updateDimensions` does not accept `navBarHeight` or `navRailWidth`. Furthermore, upon rotation (when `firstLoad` is `false`), `offset` and `prevOffset` are not resynchronized with `_sheetAnimation.value * maxOffset`.

5. **NowPlaying Lifecycle and Parameter Forwarding**:
   - In `lib/ui/miniplayer/now_playing.dart` (lines 28–58):
     ```dart
     class NowPlaying extends StatefulWidget {
       final AnimationController animation;
       final double bottomInset;
       final double navBarHeight;
       final double navRailWidth;

       const NowPlaying({
         super.key,
         required this.animation,
         required this.bottomInset,
         this.navBarHeight = 80.0,
         this.navRailWidth = 0.0,
       });
       ...
       @override
       void didChangeDependencies() {
         super.didChangeDependencies();
         _controller.updateDimensions(
           screenSize: MediaQuery.of(context).size,
           topInset: MediaQuery.of(context).padding.top,
           bottomInset: widget.bottomInset,
         );
       }
     ```
   - `_NowPlayingState` receives `widget.navBarHeight` and `widget.navRailWidth` (passed by `NavigationScreen`), but discards them without passing them to `_controller.updateDimensions`.
   - `_NowPlayingState` does not implement `didUpdateWidget(NowPlaying oldWidget)`. If `navBarHeight` or `bottomInset` changes upon rebuild without a `MediaQuery` change, the controller dimensions are never refreshed.

6. **Miniplayer Horizontal Bounds in `isInsideMiniplayer`**:
   - In `lib/ui/miniplayer/controllers/now_playing_controller.dart` (lines 174–192):
     ```dart
     bool isInsideMiniplayer(Offset globalPosition) {
       ...
       final double left = hPadding;
       final double right = screenSize.width - hPadding;

       final rect = Rect.fromLTRB(left, top, right, bottom);
       return rect.contains(globalPosition);
     }
     ```
   - In landscape mode, `NavigationRail` occupies `x = 0.0` to `x = 80.0`. `NowPlaying` is rendered inside an `Expanded` starting at `x = 80.0`. `isInsideMiniplayer` evaluates `left` starting at `hPadding` (12.0) instead of `navRailWidth + hPadding` (92.0).

7. **All Miniplayer Widgets Depend on `data.bottomOffset`**:
   - The following five locations in `lib/ui/miniplayer/` directly bind vertical translation to `data.bottomOffset`:
     - `lib/ui/miniplayer/now_playing.dart:118`: background container `Transform.translate(offset: Offset(0, data.bottomOffset))`
     - `lib/ui/miniplayer/now_playing.dart:574`: `MiniplayerContainerClipper.getClip` uses `size.height + data.bottomOffset - vPadding - margin.bottom`
     - `lib/ui/miniplayer/widgets/player_controls.dart:64`: play/pause button `Transform.translate(offset: Offset(0, data.bottomOffset + ...))`
     - `lib/ui/miniplayer/widgets/track_info.dart:175`: track title & artist `Transform.translate(offset: Offset(0, widget.data.bottomOffset + ...))`
     - `lib/ui/miniplayer/widgets/track_image.dart:141`: artwork thumbnail `Transform.translate(offset: Offset(0, widget.data.bottomOffset + ...))`
   - Because all five components use `data.bottomOffset`, parameterizing `navBarHeight` in `NowPlayingPhysics.calculateAnimationData` will simultaneously fix all five components without requiring separate manual offsets in each widget!

8. **Existing Unit Test Call Sites**:
   - In `test/widgets/miniplayer_swipe_cut_off_test.dart` (lines 13–20, 49–56, 341–348, 395–402):
     - `NowPlayingPhysics.calculateAnimationData` is called directly without `navBarHeight`.
     - Therefore, `double navBarHeight = 80.0` **must** be an optional named parameter with a default value of `80.0` to maintain 100% backward compatibility with existing unit tests.

---

## 2. Logic Chain

1. **Root Cause of Landscape Miniplayer Floating/Gap**:
   - In portrait orientation, `NavigationScreen` renders an 80px `NavigationBar` at the bottom.
   - When collapsed (`progressValue = 0.0`), `inverseClampedProgressValue = 1.0`. `bottomOffset` computes to `(-80.0 * 1.0) - (bottomInset * 1.0) = -80.0 - bottomInset`.
   - In landscape orientation, `NavigationScreen` removes the bottom bar (`navBarHeight = 0.0`) and introduces a side `NavigationRail`.
   - Because `calculateAnimationData` hardcodes `-80`, `bottomOffset` remains `-80.0 - bottomInset`.
   - This causes the miniplayer background container, clipper, play controls, track info, and artwork to float 80px above the bottom screen edge, creating an unsightly 80px dead gap in landscape.

2. **Root Cause of Landscape Touch Deadzone**:
   - In portrait mode, the bottom 100px of the screen (`80px navBar + ~20px inset`) is reserved for `NavigationBar` tab switching. To prevent NowPlaying drag gestures from intercepting tab taps, `NowPlayingPhysics.deadSpace` was set to `100.0`.
   - In landscape mode, there is no bottom bar; the miniplayer sits at the very bottom of the screen (`height = 82.0`).
   - Because `onPointerDown`, `onPointerMove`, `onVerticalDragUpdate`, and `onHorizontalDragUpdate` all enforce `if (dy > screenSize.height - 100.0) return;`, any touch in the bottom 100px is immediately discarded.
   - On a screen with height 360px (e.g. 640x360), touches at `dy > 260px` are rejected. The entire miniplayer (located at `dy = 296` to `378`) is completely unresponsive.

3. **Dynamic DeadSpace Formulation**:
   - In accordance with `PROJECT.md` line 83:
     ```dart
     static double getDeadSpace({
       required double navBarHeight,
       required double bottomInset,
     }) {
       return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
     }
     ```
   - In portrait: `navBarHeight = 80.0`. If `bottomInset = 20.0`, `getDeadSpace` returns `100.0`. (Preserves portrait behavior exactly).
   - In landscape: `navBarHeight = 0.0`. `getDeadSpace` returns `bottomInset`.
     - When `bottomInset = 0.0` (tablet, standard landscape phone): `getDeadSpace` returns `0.0`. `screenSize.height - 0.0 = screenSize.height`. Touches across 100% of the screen height are recognized. The touch deadzone is completely eliminated.
     - When `bottomInset = 21.0` (iPhone landscape home bar): `getDeadSpace` returns `21.0`. Only the bottom 21px system home bar is reserved; the remaining 61px of the miniplayer remains fully interactive.

4. **Preservation of Spring Physics, Curves & Velocity Tracking**:
   - All fling gestures rely on `VelocityTracker.withKind(PointerDeviceKind.touch)`.
   - All spring transitions rely on `NixCurves.bouncing` and `NowPlayingPhysics.bouncingCurve`.
   - Snapping thresholds rely on `NowPlayingPhysics.actuationOffset` (100.0) and velocity speed threshold (`500.0 px/s`).
   - None of these formulas or curves require changes. By merely updating `bottomOffset` and `deadSpace`, all gestures, velocity calculations, and spring snaps function continuously and identically in both portrait and landscape.

---

## 3. Caveats

1. **File Location Architectural Decision**:
   - The dispatch asked to examine `lib/ui/miniplayer/utils/now_playing_physics.dart`. As observed in Section 1.1, `NowPlayingPhysics` is currently co-located inside `lib/ui/miniplayer/controllers/now_playing_controller.dart`.
   - **Recommendation**: Keep `NowPlayingPhysics` in `lib/ui/miniplayer/controllers/now_playing_controller.dart` as defined in `PROJECT.md` Code Layout (which assigns `lib/ui/miniplayer/controllers/now_playing_controller.dart` to the M2 Worker). If worker_m2 chooses to extract it into `lib/ui/miniplayer/utils/now_playing_physics.dart`, they **must** add `export 'package:nix/ui/miniplayer/utils/now_playing_physics.dart';` inside `now_playing_controller.dart` to prevent breaking existing unit tests and callers.

2. **Milestone 2 Feature Coupling (FEAT-03, FEAT-04, FEAT-05)**:
   - Milestone 2 encompasses FEAT-03 (Miniplayer Inset & DeadSpace Fix), FEAT-04 (Sheet Rotation Resynchronization), and FEAT-05 (2-Column Expanded NowPlaying).
   - FEAT-04 resynchronization (`offset = _sheetAnimation.value * maxOffset`) takes place directly inside `updateDimensions` and is included in this recommendation because updating screen dimensions directly affects `maxOffset`.
   - FEAT-05 (2-column layout in `NowPlaying.build`) is purely UI widget restructuring in `NowPlaying` and child widgets, which worker_m2 will implement following the interface contracts in `PROJECT.md`.

3. **Display Cutouts & Notches**:
   - In landscape mode with asymmetrical cutouts (e.g. `left: 59`), `NavigationScreen` pads the `NavigationRail`. The `NowPlaying` container inside `Expanded` starts after the rail. The `bottomInset` passed to `NowPlaying` handles bottom notches/bars gracefully.

---

## 4. Conclusion & Recommended Implementation Strategy for worker_m2

### 4.1 Implementation Changes Summary

worker_m2 should apply the following targeted modifications across two files:
1. `lib/ui/miniplayer/controllers/now_playing_controller.dart`
2. `lib/ui/miniplayer/now_playing.dart`

### 4.2 Exact Code Implementation for worker_m2

#### File 1: `lib/ui/miniplayer/controllers/now_playing_controller.dart`

##### Change 1: Update `NowPlayingPhysics` (Lines 20–93)
```dart
class NowPlayingPhysics {
  static const Cubic bouncingCurve = NixCurves.bouncing;
  static const double headRoom = 50.0;
  static const double actuationOffset = 100.0;
  static const double deadSpace = 100.0; // Retained for backward compatibility
  static const double sActuationMulti = 1.5;

  /// Dynamically computes touch deadspace at the bottom of the viewport.
  /// In portrait (navBarHeight > 0), reserves navBarHeight + bottomInset.
  /// In landscape (navBarHeight == 0), reserves only bottomInset (or 0.0),
  /// completely eliminating touch deadzones on the landscape miniplayer.
  static double getDeadSpace({
    required double navBarHeight,
    required double bottomInset,
  }) {
    return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
  }

  /// Applies staged offset clamping based on active sheet position and user settings.
  static double applyStagedClamping({
    required double currentOffset,
    required double prevOffset,
    required double maxOffset,
    required SettingsProvider settings,
  }) {
    ...
  }

  /// Transforms raw progress value into fully computed [PlayerAnimationData].
  static PlayerAnimationData calculateAnimationData({
    required double progressValue,
    required double maxOffset,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    required bool bounceUp,
    required bool bounceDown,
  }) {
    ...
    final double bottomOffset =
        (-navBarHeight * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);
    ...
```

##### Change 2: Update `NowPlayingController` State & Inset Fields (Lines 133–145)
```dart
  // Vertical Physics State
  double offset = 0.0;
  double prevOffset = 0.0;
  late Size screenSize;
  late double maxOffset;
  late double topInset;
  late double bottomInset;
  double navBarHeight = 80.0;
  double navRailWidth = 0.0;
  final velocity = VelocityTracker.withKind(PointerDeviceKind.touch);

  /// Dynamically calculates deadSpace based on orientation insets.
  double get deadSpace => NowPlayingPhysics.getDeadSpace(
        navBarHeight: navBarHeight,
        bottomInset: bottomInset,
      );
```

##### Change 3: Update `isInsideMiniplayer` for Rail Clearance (Lines 186–192)
```dart
      final double bottom = screenSize.height + data.bottomOffset - vPadding;
      final double top = bottom - containerHeight;
      final double left = navRailWidth + hPadding;
      final double right = screenSize.width - hPadding;

      final rect = Rect.fromLTRB(left, top, right, bottom);
      return rect.contains(globalPosition);
```

##### Change 4: Update `updateDimensions` and `calculateAnimationData` (Lines 365–405)
```dart
  /// Updates viewport dimensions and orientation insets based on active layout context.
  void updateDimensions({
    required Size screenSize,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    double navRailWidth = 0.0,
  }) {
    this.screenSize = screenSize;
    maxOffset = screenSize.height;
    sMaxOffset = screenSize.width;
    this.topInset = topInset;
    this.bottomInset = bottomInset;
    this.navBarHeight = navBarHeight;
    this.navRailWidth = navRailWidth;

    // FEAT-04: Sheet Rotation Resynchronization
    // Recalculate offset proportionally based on normalized progress
    if (_sheetAnimation.value < 0.0) {
      _sheetAnimation.value = 0.0;
    }
    offset = _sheetAnimation.value * maxOffset;
    prevOffset = offset;
  }

  PlayerAnimationData calculateAnimationData(double progressValue) {
    return NowPlayingPhysics.calculateAnimationData(
      progressValue: progressValue,
      maxOffset: maxOffset,
      topInset: topInset,
      bottomInset: bottomInset,
      navBarHeight: navBarHeight,
      bounceUp: bounceUp,
      bounceDown: bounceDown,
    );
  }
```

##### Change 5: Update DeadSpace Pointer & Drag Handlers
Replace `NowPlayingPhysics.deadSpace` with `deadSpace`:
- Line 645 (`onPointerDown`):
  ```dart
  if (event.position.dy > screenSize.height - deadSpace) {
    return;
  }
  ```
- Line 661 (`onPointerMove`):
  ```dart
  if (event.position.dy > screenSize.height - deadSpace) {
    return;
  }
  ```
- Line 757–759 (`onVerticalDragUpdate`):
  ```dart
  if (details.globalPosition.dy > screenSize.height - deadSpace) {
    return;
  }
  ```
- Line 815–817 (`onHorizontalDragUpdate`):
  ```dart
  if (details.globalPosition.dy > screenSize.height - deadSpace) {
    return;
  }
  ```

---

#### File 2: `lib/ui/miniplayer/now_playing.dart`

##### Change 1: In `_NowPlayingState.didChangeDependencies` and Add `didUpdateWidget` (Lines 50–65)
```dart
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller.updateDimensions(
      screenSize: MediaQuery.of(context).size,
      topInset: MediaQuery.of(context).padding.top,
      bottomInset: widget.bottomInset,
      navBarHeight: widget.navBarHeight,
      navRailWidth: widget.navRailWidth,
    );
  }

  @override
  void didUpdateWidget(covariant NowPlaying oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bottomInset != widget.bottomInset ||
        oldWidget.navBarHeight != widget.navBarHeight ||
        oldWidget.navRailWidth != widget.navRailWidth) {
      _controller.updateDimensions(
        screenSize: MediaQuery.of(context).size,
        topInset: MediaQuery.of(context).padding.top,
        bottomInset: widget.bottomInset,
        navBarHeight: widget.navBarHeight,
        navRailWidth: widget.navRailWidth,
      );
    }
  }
```

---

## 5. Verification Method

### 5.1 Verification Commands for worker_m2

1. **Targeted Static Analysis**:
   ```bash
   flutter analyze lib/ui/miniplayer/now_playing.dart lib/ui/miniplayer/controllers/now_playing_controller.dart
   ```
   *Expected Result*: `No issues found!`

2. **Miniplayer Gesture & Clipping Unit Tests**:
   ```bash
   flutter test test/widgets/miniplayer_swipe_cut_off_test.dart
   ```
   *Expected Result*: All 13 tests pass without regressions.

3. **Miniplayer Presence & Shadow Tests**:
   ```bash
   flutter test test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/bouncing_skip_button_test.dart
   ```
   *Expected Result*: All tests pass.

4. **Tier 1 Miniplayer Feature Coverage Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer"
   ```
   *Expected Result*: All 5 tests (`T1-MINI-01` through `T1-MINI-05`) pass cleanly without tap hit-test warning at (480, 195).

5. **Tier 2 Rotation & DeadSpace Boundary Tests**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "Area 4: Dynamic Rotation"
   ```
   *Expected Result*: All 6 tests (`TC-CORNER-ROTATION-01` through `TC-CORNER-ROTATION-06`) pass.

6. **Tier 3 Cross-Feature Rotation Test**:
   ```bash
   flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02"
   ```
   *Expected Result*: Test passes.

### 5.2 Invalidation Conditions
- If `NowPlayingPhysics.calculateAnimationData` is modified without providing `double navBarHeight = 80.0` as a default parameter, `test/widgets/miniplayer_swipe_cut_off_test.dart` will fail compilation.
- If `deadSpace` does not dynamically resolve to `bottomInset` in landscape, touch events near the bottom of landscape screens will be silently ignored.
- If `_NowPlayingState` does not pass `widget.navBarHeight` to `_controller.updateDimensions`, the miniplayer will remain elevated 80px above the screen bottom in landscape.
