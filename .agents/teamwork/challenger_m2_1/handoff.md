# Milestone 2 Adversarial Challenge Report: M2_Player_Integrity

**Reviewer**: `challenger_m2_1` (Empirical Challenger 1)  
**Parent Orchestrator**: `a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b`  
**Milestone**: `M2_Player_Integrity`  
**Date**: 2026-11-04T16:50:00Z  
**Verdict**: **APPROVE**  
**Overall Risk Assessment**: **LOW**

---

## 1. Observation

### 1.1 Implementation Architecture Observed
1. **Dynamic DeadSpace Computation (`lib/ui/miniplayer/controllers/now_playing_controller.dart:29–36`)**:
   ```dart
   static double getDeadSpace({
     required double navBarHeight,
     required double bottomInset,
   }) {
     return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
   }
   ```
   - In portrait: `navBarHeight = 80.0`, returning `80.0 + bottomInset` (e.g. 100.0px), preserving clearance for bottom tab navigation.
   - In landscape: `navBarHeight = 0.0`, returning only `bottomInset` (0.0 on standard devices, 21.0 on modern iPhones).
   - In `onPointerDown` (`lib/ui/miniplayer/controllers/now_playing_controller.dart:709–711`), touches are evaluated against `screenSize.height - deadSpace`. When `deadSpace == 0.0`, no touches in the miniplayer area are discarded.

2. **Miniplayer Left Offset Clearance (`lib/ui/miniplayer/controllers/now_playing_controller.dart:209`)**:
   ```dart
   final double left = navRailWidth + hPadding;
   ```
   Where `navRailWidth = 80.0` in landscape and `0.0` in portrait, ensuring coordinates within the leading `NavigationRail` are excluded by `isInsideMiniplayer`.

3. **Sheet Offset Resynchronization (`lib/ui/miniplayer/controllers/now_playing_controller.dart:416–430`)**:
   ```dart
   if (heightChanged) {
     offset = _sheetAnimation.value * maxOffset;
     if (isFingerDown && oldMaxOffset > 0.0) {
       prevOffset = (prevOffset / oldMaxOffset) * maxOffset;
       startY = (startY / oldMaxOffset) * maxOffset;
     } else {
       prevOffset = offset;
     }
     velocity = VelocityTracker.withKind(PointerDeviceKind.touch);
   }
   ```
   During viewport resize (e.g. 844h -> 390h), `offset` is rescaled by `_sheetAnimation.value * maxOffset`, avoiding jumps or slam-through into queue. `velocity` is reinitialized to eliminate cross-orientation fling spikes.

4. **Adaptive 2-Column Split in Landscape (`lib/ui/miniplayer/now_playing.dart:137, 570–665`)**:
   - Condition: `if (!isLandscape || data.clampedProgress <= 0.0)` branches to standard Stack layout for portrait and collapsed landscape miniplayer.
   - For `isLandscape && data.clampedProgress > 0.0`:
     - Row with Left Column (`flex: 44`) containing `TrackImage(isLandscape: true)`. Artwork height/width clamped to `(screenSize.height - topInset - 48.0).clamp(140.0, 240.0)`.
     - Right Column (`flex: 56`) containing `TopBar(isLandscape: true)`, `TrackInfo(isLandscape: true)`, `PlayerControls(isLandscape: true)`, and `_buildLandscapeActionRow`.
     - Exactly one `PlayerControls` widget is rendered in the tree across all progress states (0.0 to 2.0).

### 1.2 Empirical Test Execution & Results
1. **Adversarial Test Suite (`test/e2e/challenger_m2_adversarial_test.dart`)**:
   Command: `flutter test test/e2e/challenger_m2_adversarial_test.dart`
   Result: **57 / 57 tests passed (100%)**
   - 10 landscape viewports tested across Collapsed Miniplayer, Expanded 2-Column NowPlaying, and QueueView:
     - 1280x400 (Ultra-wide short tablet/desktop): Zero overflow, layout valid.
     - 1920x600 (32:10 super-wide monitor): Zero overflow, layout valid.
     - 2560x720 (Double-wide external display): Zero overflow, layout valid.
     - 800x320 (Ultra-short compact phone): Zero overflow, layout valid.
     - 720x300 (Low-resolution compact phone): Zero overflow, layout valid.
     - 640x360 (Classic 16:9 phone): Zero overflow, layout valid.
     - 844x390 (Modern iPhone landscape): Zero overflow, layout valid.
     - 926x428 (iPhone Pro Max landscape): Zero overflow, layout valid.
     - 800x300 (Multi-window split screen): Zero overflow, layout valid.
     - 960x320 (Sony Xperia 21:9 landscape): Zero overflow, layout valid.
   - Viewport with iPhone notch & bottom safe area insets: Zero overflow.
   - Touch deadspace oracle & hit-testing:
     - Tap in bottom 100px (`y = 350` on 390h screen) activates expansion.
     - Upward drag from `y = 355` lifts sheet.
     - Rail clearance: tap at `(40, 200)` does not activate miniplayer.
   - PlayerControls Finder uniqueness: exactly 1 match at progress 0.0, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0 in both landscape and portrait.
   - Rotation resynchronization:
     - Sheet collapsed (0.0): offset remains 0.0, miniplayer docks flush.
     - Sheet expanded (1.0): offset synchronizes 844.0 -> 390.0 -> 844.0.
     - Sheet in queue (2.0): offset synchronizes 1688.0 -> 780.0 -> 1688.0.
     - Rapid alternating rotation (6 cycles): zero overflow, zero crash, gestures remain active.
   - Controls interactivity:
     - Play/Pause FAB toggles playback.
     - BouncingSkipButtons trigger next/previous skip without overflow.
     - Toggle button group triggers Shuffle and Repeat.
     - Queue navigation & TopBar snap-to-mini functional.

2. **Milestone Baseline Suites**:
   - `flutter test test/widgets/miniplayer_swipe_cut_off_test.dart test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/bouncing_skip_button_test.dart`: **23 / 23 passed**
   - `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer|Feature 10: NowPlaying Expanded & Queue"`: **10 / 10 passed**
   - `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"`: **6 / 6 passed**
   - `flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02|E2E-T3-03|E2E-T3-04"`: **3 / 3 passed**
   - `flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"`: **1 / 1 passed**

3. **Static Analysis**:
   Command: `flutter analyze`
   Output: `No issues found! (ran in 2.6s)`

---

## 2. Logic Chain

1. **DeadSpace & Bottom Region Responsiveness**:
   - By observation 1.1(1), `NowPlayingPhysics.getDeadSpace` dynamically evaluates `navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset`.
   - When in landscape (`navBarHeight = 0.0`), deadspace drops from 100.0px to 0.0px (or bottom safe area inset).
   - In test `ADV-M2-06`, tapping at `Offset(400, 350)` on an 844x390 screen (within the bottom 40px) successfully actuates expansion to NowPlaying, confirming that the miniplayer is no longer blocked by deadzone logic.
   - In test `ADV-M2-07`, an upward drag originating at `Offset(400, 355)` smoothly lifts the sheet, confirming gesture detection across the bottom screen edge.

2. **2-Column Layout Bounds & Overflow Hardening**:
   - By observation 1.1(4), expanded NowPlaying in landscape splits artwork (left column, flex 44) and controls (right column, flex 56).
   - In test `ADV-M2-02`, across 10 resolutions ranging from ultra-wide (2560x720) down to compact (720x300 and 800x300), artwork centers strictly at `dx < res.width * 0.5` while controls center at `dx > res.width * 0.4`.
   - Inner artwork size is bounded by `(screenSize.height - topInset - 48.0).clamp(140.0, 240.0)`, preventing artwork from expanding beyond available vertical height or blowing out the column flex width.
   - Right column Column layout with `mainAxisAlignment: MainAxisAlignment.spaceEvenly` fits all 4 sub-components (TopBar, TrackInfo, PlayerControls, ActionRow) within 263px, easily fitting within viewports down to 300px height.
   - In all 10 viewport dimensions, `tester.expectNoOverflow()` confirmed zero RenderFlex overflows.

3. **Single PlayerControls Finder Match**:
   - `PlayerControls` is conditionally rendered in either Branch A (when `!isLandscape || clampedProgress <= 0.0`) or Branch B (when `isLandscape && clampedProgress > 0.0`).
   - In test `ADV-M2-09` and `ADV-M2-10`, across progress snapshots 0.0, 0.25, 0.5, 0.75, 1.0, 1.5, 2.0 in both orientations, `find.byType(PlayerControls)` yielded exactly 1 widget at every point.
   - This eliminates key collisions, duplicate state listeners, or ambiguous test finder matches.

4. **Rotation Resynchronization & Motion Stability**:
   - By observation 1.1(3), `NowPlayingController.updateDimensions` synchronizes `offset = _sheetAnimation.value * maxOffset` when height changes.
   - In tests `ADV-M2-11`, `ADV-M2-12`, `ADV-M2-13`, rotating between 390x844 and 844x390 at progress 0.0, 1.0, and 2.0 maintained proportional positions without invalid offset jumping or lockout.
   - In test `ADV-M2-14`, 6 consecutive rapid orientation flips caused zero errors or state lockouts; tapping the miniplayer immediately following churn smoothly expanded the player.

---

## 3. Caveats

- **Scope Boundary Compliance**: Detail screen split views (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) belong to Milestone 3; modal dialog keyboard handling belongs to Milestone 4. Verification was strictly scoped to Milestone 2 (`NowPlaying`, `Miniplayer`, and navigation shell inset integration).
- **No caveats**: All 57 adversarial stress tests and all 43 baseline / E2E tests pass 100% with zero static analysis issues.

---

## 4. Conclusion

**Verdict: APPROVE**

Milestone 2 (`M2_Player_Integrity`) meets all architectural contracts, responsive layout bounds, and gesture physics requirements:
1. Collapsed Miniplayer docks flush at the bottom edge in landscape with NavigationRail left clearance.
2. Bottom deadspace is eliminated in landscape, allowing taps and drags throughout the entire miniplayer surface.
3. Expanded NowPlaying renders a responsive 2-column split layout (artwork left, controls right) with zero RenderFlex overflow across all resolutions down to 720x300.
4. Exactly one `PlayerControls` widget is mounted across all states and orientations.
5. Proportional sheet rotation resynchronization preserves sheet state across dynamic orientation flips and rapid churn without gesture lockout or velocity spikes.

---

## 5. Verification Method

### 5.1 Independent Verification Commands

```bash
# 1. Execute challenger adversarial stress suite (57 tests)
flutter test test/e2e/challenger_m2_adversarial_test.dart

# 2. Execute baseline miniplayer unit and widget tests (23 tests)
flutter test test/widgets/miniplayer_swipe_cut_off_test.dart test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/bouncing_skip_button_test.dart

# 3. Execute Tier 1 Features 9 & 10 E2E tests (10 tests)
flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer|Feature 10: NowPlaying Expanded & Queue"

# 4. Execute Tier 2 sheet rotation corner tests (6 tests)
flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"

# 5. Execute Tier 3 cross-feature interaction tests (3 tests)
flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02|E2E-T3-03|E2E-T3-04"

# 6. Execute Tier 4 real-world player orchestration scenario (1 test)
flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"

# 7. Static analysis across entire codebase (zero warnings/errors)
flutter analyze
```

### 5.2 Invalidation Conditions
- Any `RenderFlex overflow` error occurring in `NowPlaying`, `Miniplayer`, or `QueueView` on viewports between 640x300 and 2560x720.
- `find.byType(PlayerControls)` matching fewer or more than 1 widget across any sheet animation progress.
- Bottom taps on the collapsed miniplayer in landscape failing to trigger expansion due to deadspace filtering.
- Any crash, NaN offset, or gesture lockout occurring after rotating device between portrait and landscape.
- Any error or warning reported by `flutter analyze`.
