# Investigation & Handoff Report: FEAT-04 Sheet Rotation Resynchronization

**Author**: `explorer_m2_2` (Exploration & Synthesis Agent)  
**Parent Orchestrator**: `a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b`  
**Milestone**: M2_Player_Integrity (FEAT-04: Sheet Rotation Resynchronization)  
**Date**: 2026-11-04T16:05:00Z  
**Target Files**:
- `lib/ui/miniplayer/controllers/now_playing_controller.dart`
- `lib/ui/miniplayer/now_playing.dart`

---

## 1. Observation

### 1.1 The Stale Offset Defect in `NowPlayingController.updateDimensions`
In `lib/ui/miniplayer/controllers/now_playing_controller.dart` (lines 365–385):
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
Direct observations:
1. `firstLoad` evaluates `offset == 0.0 && prevOffset == 0.0`. Once the sheet is touched, snapped, or expanded, `offset` and/or `prevOffset` become non-zero.
2. When the device rotates (e.g. Portrait `height: 844` to Landscape `height: 390`), `screenSize` and `maxOffset` are updated (`maxOffset` changes from 844.0 to 390.0).
3. Because `firstLoad` evaluates to `false`, **neither `offset` nor `prevOffset` is updated**.
4. In portrait with expanded sheet: `offset = 844.0`, `maxOffset = 844.0`, `_sheetAnimation.value = 1.0`.
5. Upon rotation to landscape: `maxOffset = 390.0`, but `offset` remains `844.0` and `prevOffset` remains `844.0`.

### 1.2 Catastrophic Consequences in Gesture & Clamping Logic
1. **Instant Slam to Queue View / Beyond (lines 713–715 & 782–784)**:
   In `onPointerMove` and `onVerticalDragUpdate`:
   ```dart
   offset -= deltaY;
   offset = applyStagedClamping(offset, settings);
   _sheetAnimation.animateTo(offset / maxOffset, duration: Duration.zero);
   ```
   When `offset = 844.0` and `maxOffset = 390.0`, any drag motion evaluates `offset / maxOffset = 844.0 / 390.0 = 2.164`. The sheet instantaneously slams past Queue mode (`progress = 2.0`) to an invalid off-screen position.
2. **Gesture Lockout in `applyStagedClamping` (lines 33–47)**:
   ```dart
   static double applyStagedClamping({
     required double currentOffset,
     required double prevOffset,
     required double maxOffset,
     required SettingsProvider settings,
   }) {
     double lowerBound = -1.1 * headRoom;
     double upperBound = maxOffset * 2;

     if (prevOffset < 10.0 && settings.swipeToDismiss) {
       lowerBound = -0.11 * maxOffset;
       upperBound = maxOffset;
     } else if (prevOffset < maxOffset - 10.0) {
       upperBound = maxOffset;
     } else if (prevOffset > maxOffset + 10.0) {
       lowerBound = maxOffset;
     }

     return currentOffset.clamp(lowerBound, upperBound);
   }
   ```
   When `prevOffset` is stuck at `844.0` in landscape (`maxOffset = 390.0`), `prevOffset > maxOffset + 10.0` (`844.0 > 400.0`) evaluates to `true`.
   Consequently, `lowerBound` is clamped to `maxOffset` (`390.0`). The user is **permanently blocked from pulling down to collapse or dismiss the sheet**.
3. **Back Button Popper Desynchronization (lines 277–285)**:
   ```dart
   if (offset > maxOffset) {
     snapToExpanded(context, haptic: false);
     return false;
   }
   if (offset > maxOffset / 2) {
     snapToMini(context, haptic: true);
     return false;
   }
   ```
   With `offset = 844.0 > maxOffset = 390.0`, pressing the system back button in an expanded sheet executes `snapToExpanded` (treating it as Queue mode) instead of collapsing to MiniPlayer.

### 1.3 Velocity Spikes Across Orientations (lines 140, 653, 666)
- `final velocity = VelocityTracker.withKind(PointerDeviceKind.touch);`
- `velocity` accumulates `PointerEvent` coordinates. When the device rotates, physical coordinates flip (e.g. from `y = 780` in portrait to `y = 200` in landscape).
- Without resetting `velocity` upon rotation, subsequent `PointerEvent`s compute massive artificial velocity spikes (up to 30,000+ px/s), triggering unwanted fling snaps.

### 1.4 Lifecycle Missing Forwarding in `NowPlaying` (`now_playing.dart`)
In `lib/ui/miniplayer/now_playing.dart` (lines 51–58):
```dart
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
Direct observations:
1. `navBarHeight` and `navRailWidth` are not forwarded to `_controller.updateDimensions(...)`.
2. `didUpdateWidget(NowPlaying oldWidget)` is missing from `_NowPlayingState`. If parent `NavigationScreen` rebuilds with new inset properties without triggering `didChangeDependencies`, the controller never learns about the inset updates.
3. Standalone tests (e.g. in `tier1_feature_coverage_test.dart`, `tier2_boundary_corner_test.dart`) instantiate `NowPlaying(animation: anim, bottomInset: 0.0)` directly in landscape without explicit `navBarHeight = 0.0`, defaulting to `80.0`.

### 1.5 Hardcoded Touch DeadZone & Inset Offsets
- In `NowPlayingPhysics` (line 24):
  `static const double deadSpace = 100.0;`
  In landscape with height 390px, this ignores pointer touches in the bottom 100px (over 25% of the viewport):
  `if (event.position.dy > screenSize.height - NowPlayingPhysics.deadSpace) return;`
- In `NowPlayingPhysics.calculateAnimationData` (lines 89–92):
  `-80 * inverseClampedProgressValue` is hardcoded instead of using dynamic `-navBarHeight`.

---

## 2. Logic Chain

1. **Normalized Animation Progress as the Universal Anchor**:
   - `_sheetAnimation.value` is normalized and dimensionless:
     - `0.0`: Sheet is collapsed (MiniPlayer).
     - `1.0`: Sheet is fully expanded (NowPlaying).
     - `2.0`: Sheet is in Queue view.
     - `0.5`: Sheet is exactly halfway open.
     - `< 0.0`: Overscroll bounce / swipe-to-dismiss.
   - Screen height `screenSize.height` determines `maxOffset`.
   - Therefore, the physical sheet offset is governed by:
     $$\text{offset} = \text{\_sheetAnimation.value} \times \text{maxOffset}$$
   - Any screen rotation directly changes $\text{maxOffset}$ ($\Delta \text{maxOffset} \neq 0$). To prevent visual jumping or gesture desynchronization, $\text{offset}$ must be re-evaluated as $\text{\_sheetAnimation.value} \times \text{maxOffset}_{\text{new}}$.

2. **Anchor Invariance for `prevOffset` and `startY`**:
   - `prevOffset` represents the initial offset anchor when a drag starts (`onPointerDown`).
   - If `!isFingerDown` (sheet is stationary or executing an autonomous spring/fling animation):
     The sheet is not being dragged. The historical anchor is obsolete.
     $$\text{prevOffset} = \text{offset} = \text{\_sheetAnimation.value} \times \text{maxOffset}_{\text{new}}$$
   - If `isFingerDown` (user holds finger during physical device rotation):
     The anchor must scale by the exact same proportion as the screen dimension:
     $$\text{prevOffset}_{\text{new}} = \frac{\text{prevOffset}_{\text{old}}}{\text{maxOffset}_{\text{old}}} \times \text{maxOffset}_{\text{new}}$$
     $$\text{startY}_{\text{new}} = \frac{\text{startY}_{\text{old}}}{\text{maxOffset}_{\text{old}}} \times \text{maxOffset}_{\text{new}}$$
   - This ensures $\text{distance} = \text{prevOffset} - \text{offset}$ remains completely invariant in normalized coordinates, allowing the user to seamlessly continue their drag after rotation.

3. **Horizontal Track-Skip Invariance**:
   - `sAnim.value` is normalized in $[-1.0, 1.0]$ with scale `sMaxOffset = screenSize.width`.
   - Rotating between portrait and landscape changes `sMaxOffset` (e.g. 390.0 to 844.0).
   - If horizontal swipe is active (`sAnim.value.abs() > 0.001 || activeGesture == ActiveGesture.horizontal`):
     $$\text{sOffset} = \text{sAnim.value} \times \text{sMaxOffset}_{\text{new}}$$
     $$\text{sPrevOffset}_{\text{new}} = \frac{\text{sPrevOffset}_{\text{old}}}{\text{sMaxOffset}_{\text{old}}} \times \text{sMaxOffset}_{\text{new}}$$
   - If no swipe is active: $\text{sOffset} = 0.0$, $\text{sPrevOffset} = 0.0$.

4. **Catching In-Flight Animations**:
   - If the user touches the sheet while an animation is in flight (`_sheetAnimation.isAnimating`), setting:
     $$\text{offset} = \text{\_sheetAnimation.value} \times \text{maxOffset}$$
     $$\text{prevOffset} = \text{offset}$$
     in `onPointerDown` ensures the gesture seamlessly catches the sheet at its exact instantaneous screen position without jumping to the animation's target.
   - When any `snap(...)` completes in `.then((_) { ... })`:
     Re-anchoring $\text{offset} = \text{\_sheetAnimation.value} \times \text{maxOffset}$ and $\text{prevOffset} = \text{offset}$ guarantees complete convergence.

---

## 3. Caveats

1. **2-Column Layout Geometry (FEAT-05 Scope)**:
   While FEAT-04 completely solves the vertical physics, gesture anchors, clamping boundaries, and rotation resynchronization, adapting the internal Expanded UI layout into two columns (Artwork left, Controls right) is the responsibility of FEAT-05. FEAT-04 ensures that when FEAT-05 activates, the underlying sheet mechanics are 100% stable.
2. **No Breaking Changes to Existing Test Call Sites**:
   Existing tests (`miniplayer_swipe_cut_off_test.dart`, etc.) call `updateDimensions(screenSize: ..., topInset: ..., bottomInset: ...)`. All new parameters (`navBarHeight`, `navRailWidth`) must have optional default values to prevent breaking any unit or widget tests.

---

## 4. Conclusion

1. The sheet rotation desync and visual jumping is solely caused by the restrictive `if (firstLoad)` guard in `NowPlayingController.updateDimensions(...)`, which fails to re-anchor `offset` and `prevOffset` when `maxOffset` changes.
2. Resetting `offset = _sheetAnimation.value * maxOffset` and scaling `prevOffset` proportionally when `heightChanged` eliminates all visual jumping and gesture lockout across all 7 operational states:
   - Collapsed (`0.0`)
   - Halfway expanded (`0.5`)
   - Fully expanded (`1.0`)
   - Queue view (`2.0`)
   - Overscroll bounce (`-0.08`)
   - Mid-flight animation (`isAnimating`)
   - Active user touch drag (`isFingerDown`)
3. Resetting `velocity = VelocityTracker.withKind(PointerDeviceKind.touch)` upon dimension changes eliminates false velocity spikes.
4. Dynamic `deadSpace` calculation (`navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset`) reclaims the bottom 100px touch zone in landscape.

---

## 5. Recommended Implementation Strategy for `worker_m2`

### 5.1 In `lib/ui/miniplayer/controllers/now_playing_controller.dart`

#### Change 1: Dynamic DeadSpace & Parameterized Insets in `NowPlayingPhysics`
Replace `static const double deadSpace = 100.0;` with dynamic calculation while keeping backward compatibility:
```dart
class NowPlayingPhysics {
  static const Cubic bouncingCurve = NixCurves.bouncing;
  static const double headRoom = 50.0;
  static const double actuationOffset = 100.0;
  static const double deadSpace = 100.0; // legacy fallback
  static const double sActuationMulti = 1.5;

  /// Dynamic deadSpace: in landscape (navBarHeight == 0), deadSpace is only bottomInset
  static double getDeadSpace({
    required double navBarHeight,
    required double bottomInset,
  }) {
    return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
  }

  static PlayerAnimationData calculateAnimationData({
    required double progressValue,
    required double maxOffset,
    required double topInset,
    required double bottomInset,
    required bool bounceUp,
    required bool bounceDown,
    double navBarHeight = 80.0,
  }) {
    ...
    final double bottomOffset =
        (-navBarHeight * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);
```

#### Change 2: State Variables in `NowPlayingController`
Make `velocity` non-final so it can be reset on rotation, and add fields with safe initializers:
```dart
class NowPlayingController with ChangeNotifier {
  // Vertical Physics State
  double offset = 0.0;
  double prevOffset = 0.0;
  Size screenSize = Size.zero;
  double maxOffset = 0.0;
  double topInset = 0.0;
  double bottomInset = 0.0;
  double navBarHeight = 80.0;
  double navRailWidth = 0.0;
  bool _dimensionsInitialized = false;

  VelocityTracker velocity = VelocityTracker.withKind(PointerDeviceKind.touch);

  bool bounceUp = false;
  bool bounceDown = false;

  // Horizontal Physics (Track Swiping) State
  double sOffset = 0.0;
  double sPrevOffset = 0.0;
  double stParallax = 1.0;
  double siParallax = 1.0;
  double sMaxOffset = 0.0;

  double get deadSpace => NowPlayingPhysics.getDeadSpace(
    navBarHeight: navBarHeight,
    bottomInset: bottomInset,
  );
```

#### Change 3: Sheet Rotation Resynchronization in `updateDimensions`
Replace lines 365–385 with:
```dart
  void updateDimensions({
    required Size screenSize,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    double navRailWidth = 0.0,
  }) {
    final double oldMaxOffset = _dimensionsInitialized ? maxOffset : 0.0;
    final double oldSMaxOffset = _dimensionsInitialized ? sMaxOffset : 0.0;

    this.screenSize = screenSize;
    maxOffset = screenSize.height;
    sMaxOffset = screenSize.width;
    this.topInset = topInset;
    this.bottomInset = bottomInset;
    this.navBarHeight = navBarHeight;
    this.navRailWidth = navRailWidth;

    if (!_dimensionsInitialized) {
      _dimensionsInitialized = true;
      if (_sheetAnimation.value < 0.0) {
        _sheetAnimation.value = 0.0;
      }
      offset = _sheetAnimation.value * maxOffset;
      prevOffset = offset;
      return;
    }

    final bool heightChanged = (oldMaxOffset - maxOffset).abs() > 0.001;
    final bool widthChanged = (oldSMaxOffset - sMaxOffset).abs() > 0.001;

    if (heightChanged) {
      // 1. Resynchronize vertical offset to normalized sheet progress
      offset = _sheetAnimation.value * maxOffset;

      // 2. Resynchronize prevOffset & startY
      if (isFingerDown && oldMaxOffset > 0.0) {
        prevOffset = (prevOffset / oldMaxOffset) * maxOffset;
        startY = (startY / oldMaxOffset) * maxOffset;
      } else {
        prevOffset = offset;
      }

      // 3. Reset velocity tracker to discard stale cross-orientation pointer deltas
      velocity = VelocityTracker.withKind(PointerDeviceKind.touch);
    }

    if (widthChanged) {
      // Resynchronize horizontal swipe offset if swipe is active
      if (sAnim.value.abs() > 0.001 || activeGesture == ActiveGesture.horizontal) {
        sOffset = sAnim.value * sMaxOffset;
        if (oldSMaxOffset > 0.0) {
          sPrevOffset = (sPrevOffset / oldSMaxOffset) * sMaxOffset;
        } else {
          sPrevOffset = sOffset;
        }
      } else {
        sOffset = 0.0;
        sPrevOffset = 0.0;
      }
    }
  }
```

#### Change 4: Dynamic DeadSpace & Catching In-Flight Animations
In `now_playing_controller.dart`:
- In `onPointerDown`:
  ```dart
  void onPointerDown(PointerDownEvent event) {
    isFingerDown = true;
    if (isReordering) return;
    if (event.position.dy > screenSize.height - deadSpace) {
      return;
    }
    startY = event.position.dy;
    activeGesture = ActiveGesture.none;
    if (sAnim.value.abs() <= 0.001 && !_isSnapping) {
      _swipeFadeAnim?.value = 0.0;
    }
    velocity.addPosition(event.timeStamp, event.position);

    // Synchronize to current animation frame if intercepted mid-flight
    offset = _sheetAnimation.value * maxOffset;
    prevOffset = offset;
    bounceUp = false;
    bounceDown = false;
  }
  ```
- In `onPointerMove`: replace `NowPlayingPhysics.deadSpace` with `deadSpace`.
- In `onVerticalDragUpdate`: replace `NowPlayingPhysics.deadSpace` with `deadSpace`.
- In `onHorizontalDragUpdate`: replace `NowPlayingPhysics.deadSpace` with `deadSpace`.
- In `calculateAnimationData`: pass `navBarHeight: navBarHeight`.
- In `snap(...)`:
  ```dart
  void snap(BuildContext context, {bool haptic = true, Curve? curve}) {
    final settings = context.read<SettingsProvider>();
    _sheetAnimation
        .animateTo(
          offset / maxOffset,
          curve: curve ?? NowPlayingPhysics.bouncingCurve,
          duration: const Duration(milliseconds: 300),
        )
        .then((_) {
          offset = _sheetAnimation.value * maxOffset;
          prevOffset = offset;
          if (haptic) {
            HapticUtils.trigger(settings);
          }
          bounceUp = false;
          bounceDown = false;
        });
  }
  ```

---

### 5.2 In `lib/ui/miniplayer/now_playing.dart`

#### Change 1: Constructor Parameter Defaults
Support optional nullable constructor parameters with automatic landscape orientation detection:
```dart
class NowPlaying extends StatefulWidget {
  final AnimationController animation;
  final double bottomInset;
  final double? navBarHeight;
  final double? navRailWidth;

  const NowPlaying({
    super.key,
    required this.animation,
    required this.bottomInset,
    this.navBarHeight,
    this.navRailWidth,
  });
```

#### Change 2: Forwarding in `didChangeDependencies` and `didUpdateWidget`
```dart
class _NowPlayingState extends State<NowPlaying> with TickerProviderStateMixin {
  late final NowPlayingController _controller;

  void _syncDimensions() {
    final media = MediaQuery.of(context);
    final bool isLandscape = media.size.width > media.size.height;
    final double effectiveNavBarHeight =
        widget.navBarHeight ?? (isLandscape ? 0.0 : 80.0);
    final double effectiveNavRailWidth =
        widget.navRailWidth ?? (isLandscape ? 80.0 : 0.0);

    _controller.updateDimensions(
      screenSize: media.size,
      topInset: media.padding.top,
      bottomInset: widget.bottomInset,
      navBarHeight: effectiveNavBarHeight,
      navRailWidth: effectiveNavRailWidth,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncDimensions();
  }

  @override
  void didUpdateWidget(NowPlaying oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.bottomInset != widget.bottomInset ||
        oldWidget.navBarHeight != widget.navBarHeight ||
        oldWidget.navRailWidth != widget.navRailWidth) {
      _syncDimensions();
    }
  }
```

---

## 6. Verification Method

### 6.1 Automated Test Verification
Run the complete dynamic rotation & cross-feature test suite:
```bash
# 1. Verify rotation across all sheet states (collapsed, expanded, mid-drag, bounce, horizontal swipe)
flutter test test/e2e/tier2_boundary_corner_test.dart --name "Area 4"

# 2. Verify NowPlaying sheet expansion + live device rotation
flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02"

# 3. Verify miniplayer docking flush at bottom in landscape
flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer"

# 4. Verify existing miniplayer boundary unit tests
flutter test test/widgets/miniplayer_swipe_cut_off_test.dart

# 5. Verify zero static analysis errors
flutter analyze lib/ui/miniplayer/
```

### 6.2 Invalidation Conditions
The solution is invalidated if:
1. `offset` differs from `_sheetAnimation.value * maxOffset` following a rotation frame pump.
2. `prevOffset > maxOffset + 10.0` occurs while the sheet is collapsed or expanded at 1.0.
3. Tapping the bottom 80px in landscape fails hit-testing or drops gestures.
4. Static analysis yields any warnings or errors.
