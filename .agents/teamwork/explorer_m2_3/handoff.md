# Handoff Report: FEAT-05 — 2-Column Expanded NowPlaying in Landscape

**Author**: explorer_m2_3 (Explorer / QA Specialist)  
**Parent Orchestrator**: `a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b`  
**Milestone**: Milestone 2 (M2_Player_Integrity)  
**Date**: 2026-11-04T16:10:00Z  

---

## 1. Observation

### Target Files and Lines
1. **`lib/ui/miniplayer/now_playing.dart`** (Lines 67–547):
   - In `NowPlaying.build`, layout is constructed as a single `Stack` inside `GestureDetector` and `Listener`.
   - Line 115: Background container interpolates height from 82.0 to `data.panelHeight` (`rangeProgress(a: 82.0, b: data.panelHeight, c: data.progress.clamp(0, 3))`).
   - Line 178: `TopBar` rendered at screen top if `data.topRowOpacity > 0.0`.
   - Line 186–229: Queue access button `IconButton(icon: FlutterRemix.play_list_line)` placed at `Alignment.bottomRight`.
   - Line 230–394: Action controls `M3EToggleButtonGroup` (Shuffle, Favorite, Repeat) placed at `Alignment.bottomCenter`.
   - Line 449–505: `ClipRRect` wrapping `SwipeFadeMask` containing `Stack` with `TrackInfo` and `TrackImage`.
   - Line 507–520: `PlayerControls` containing `_PlayerSlider`, `FloatingActionButton`, and `BouncingSkipButton`s.
   - Line 522–539: `QueueView` rendered on top.
   - Orientation is never evaluated in `now_playing.dart`; the same vertical translation stacking is used regardless of viewport width or height.

2. **`lib/ui/miniplayer/widgets/track_image.dart`** (Lines 106–197):
   - Line 106–115:
     ```dart
     final double maxStandardSize = widget.screenSize.width - 46.0;
     final double availableHeight =
         widget.screenSize.height -
         (widget.maxOffset / 2.30) -
         (widget.topInset + 80.0) -
         24.0;
     final double expandedSize = availableHeight < maxStandardSize
         ? availableHeight.clamp(120.0, maxStandardSize)
         : maxStandardSize;
     ```
   - Line 140–154: `Transform.translate(offset: Offset(0, widget.data.bottomOffset + rangeProgress(a: -widget.maxOffset / 2.30 * widget.data.bounceProgress.clamp(0, 2), ...)))`
   - Line 170–177: `Align(alignment: Alignment.lerp(Alignment.bottomLeft, Alignment.bottomCenter, widget.data.bounceClampedProgress * (1 - widget.lyricsAnim.value)) ?? Alignment.bottomLeft)`
   - In landscape (e.g. 844x390), `expandedSize` clamps to 120.0, and `Alignment.bottomCenter` centers the artwork horizontally at `x = 844 / 2 = 422.0`.

3. **`lib/ui/miniplayer/widgets/player_controls.dart`** (Lines 58–215):
   - Line 61–75: Controls translated up by `data.bottomOffset + (-maxOffset / 7.5 * data.bounceProgress)`.
   - Line 128–145: Play/Pause FAB has right padding:
     ```dart
     right: screenSize.width * data.reverseClampedProgress / 2 - 80 * data.reverseClampedProgress / 2
     ```
     This forces the Play/Pause button to the horizontal center of `screenSize.width` (`844 / 2 - 40 = 382px` right margin).
   - Line 191–214: `_PlayerSlider` translated up by `data.bottomOffset + (-maxOffset / 4.3 * data.progress)` with full-width horizontal padding 25.

4. **`lib/ui/miniplayer/controllers/now_playing_controller.dart`** (Lines 89–92, 365–385, 661, 757):
   - Line 89–92: `NowPlayingPhysics.calculateAnimationData` hardcodes `-80`:
     ```dart
     final double bottomOffset =
         (-80 * inverseClampedProgressValue +
             progressValue.clamp(-1, 0) * -200) -
         (bottomInset * inverseClampedProgressValue);
     ```
     This ignores dynamic `navBarHeight` (which is 0.0 in landscape).
   - Line 365–385: `updateDimensions` does not resynchronize `offset = _sheetAnimation.value * maxOffset` when screen rotates (only sets on `firstLoad`).
   - Line 661 & 757: `NowPlayingPhysics.deadSpace` is hardcoded to 100.0, deadening 28–31% of the entire screen height in landscape (320px–360px).

5. **`test/e2e/tier1_feature_coverage_test.dart`** (Lines 814–841):
   - Test `T1-EXP-01: Expanded NowPlaying 2-Column Responsive Split`:
     ```dart
     final artworkFinder = find.byType(TrackImage);
     final controlsFinder = find.byType(PlayerControls);
     expect(artworkFinder, findsWidgets);
     expect(controlsFinder, findsOneWidget);

     final artworkRect = tester.getRect(artworkFinder.first);
     final controlsRect = tester.getRect(controlsFinder);

     // In 2-column landscape, artwork is on left, controls are on right
     expect(artworkRect.center.dx, lessThan(844.0 * 0.5));
     expect(controlsRect.center.dx, greaterThan(844.0 * 0.4));
     tester.expectNoOverflow();
     ```

6. **`test/e2e/tier4_real_world_scenarios_test.dart`** (Lines 257–268):
   - Test `Scenario 4: Complete Landscape NowPlaying & Queue Orchestration`:
     ```dart
     final artworkRect = tester.getRect(artworkFinder.first);
     final controlsRect = tester.getRect(controlsFinder);
     expect(artworkRect.center.dx, lessThan(844.0 * 0.5));
     expect(controlsRect.center.dx, greaterThan(844.0 * 0.4));
     ```

### Verbatim Tool Commands and Test Failures

- **Command**: `flutter test test/e2e/tier1_feature_coverage_test.dart --name "T1-EXP"`
  ```
  00:00 +0: Tier 1: Feature Coverage (Landscape 844x390) Feature 10: NowPlaying Expanded & Queue T1-EXP-01: Expanded NowPlaying 2-Column Responsive Split
  ══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
  The following TestFailure was thrown running a test:
  Expected: a value less than <422.0>
    Actual: <422.0>
     Which: is not a value less than <422.0>

  When the exception was thrown, this was the stack:
  #4      main.<anonymous closure>.<anonymous closure>.<anonymous closure> (file:///home/edwardbawiceu/development/flutter/projects/nix/test/e2e/tier1_feature_coverage_test.dart:838:9)
  ...
  The test description was:
    T1-EXP-01: Expanded NowPlaying 2-Column Responsive Split
  ════════════════════════════════════════════════════════════════════════════════════════════════════
  00:01 +4 -1: Some tests failed.
  ```

- **Command**: `flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"`
  ```
  00:00 +0: Tier 4: Real-World Application Scenarios (Landscape 844x390) Scenario 4: Complete Landscape NowPlaying & Queue Orchestration
  ══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
  The following TestFailure was thrown running a test:
  Expected: a value less than <422.0>
    Actual: <422.0>
     Which: is not a value less than <422.0>

  When the exception was thrown, this was the stack:
  #4      main.<anonymous closure>.<anonymous closure> (file:///home/edwardbawiceu/development/flutter/projects/nix/test/e2e/tier4_real_world_scenarios_test.dart:263:7)
  ════════════════════════════════════════════════════════════════════════════════════════════════════
  ```

- **Command**: `flutter test test/e2e/tier1_feature_coverage_test.dart --name "T1-MINI"`
  ```
  00:02 +5: All tests passed!
  ```
  (Confirms that collapsed miniplayer docking, rail clearance, artwork & controls layout, play/pause toggle, and horizontal swipe-to-skip pass in landscape when collapsed).

- **Command**: `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"`
  ```
  00:02 +6: All tests passed!
  ```

---

## 2. Logic Chain

1. **Why Current Landscape Layout Fails**:
   - In portrait (height 844, width 390), the widgets are stacked vertically along the Y-axis. Translation offsets (`-maxOffset / 2.30`, `-maxOffset / 3.6`, `-maxOffset / 4.3`, `-maxOffset / 7.5`) distribute elements nicely across 844px of vertical space.
   - In landscape (height 320–390, width 640–960), total vertical height drops by >50%.
   - Required vertical height for the portrait column:
     TopBar (~70px) + TrackImage (~120px) + TrackInfo (~82px) + Slider (~40px) + PlayerControls (~80px) + ActionRow (~50px) = **442px**.
     On a screen with height 320px, 360px, or 390px, this exceeds available vertical space by 52px to 122px.
   - As a result, elements collide, pile on top of each other in the center, and trigger `RenderFlex overflow` whenever intrinsic constraints are exceeded.
   - Furthermore, both `TrackImage` and `PlayerControls` center themselves horizontally at `width / 2` (422.0 on 844 width). This fails the test requirement in `T1-EXP-01` and `Scenario 4`:
     `artworkRect.center.dx < 844 * 0.5` and `controlsRect.center.dx > 844 * 0.4`.

2. **Feasibility of 2-Column Responsive Layout**:
   - In landscape, horizontal width is abundant: 640px to 960px (or 1280px on tablet).
   - Dividing expanded NowPlaying into a 2-column split layout reclaims all vertical space:
     - **Left Column (~42–45% width)**: Houses scaled album artwork (`TrackImage`) plus Sleep Timer and Up Next chips.
       - Sizing: `(screenSize.height - topInset - bottomInset - 40.0).clamp(140.0, 240.0)`.
       - Artwork is centered in the left pane. On 844 width, its center X is `~177px < 422.0px`.
       - Sleep timer badge and Up Next indicator are already embedded in `TrackImage`.
     - **Right Column (~55–58% width)**: Houses `TopBar`, `TrackInfo`, `PlayerControls`, and `ActionRow`.
       - Compact `TopBar`: Snap-to-mini button (`FlutterRemix.arrow_down_s_line`), "Playing from" title, More menu (`FlutterRemix.more_fill`) (height ~38px).
       - `TrackInfo`: Track title (with long-press copy) and artist name (height ~36px).
       - `PlayerControls`: `_PlayerSlider` (`M3EWavySeekbar`) + row of `[Previous, Play/Pause FAB, Next]` (height ~96px).
       - `ActionRow`: `M3EToggleButtonGroup` (Shuffle, Favorite, Repeat) + Queue button (`FlutterRemix.play_list_line`) (height ~40px).
       - Total Right Column vertical height: `38 + 36 + 96 + 40 = 210px`.
       - Even on the shortest landscape screen (300px or 320px), 210px fits with 90–110px of margin, completely eliminating any possibility of overflow.
       - Right Column center X is `~600px > 337.6px (844 * 0.4)`, satisfying `T1-EXP-01` and `Scenario 4`.

3. **Preserving Gesture Handling & Physics Verbatim**:
   - In `NowPlaying`, `Listener` (lines 82–87) and `GestureDetector` (lines 88–100) wrap the entire sheet.
   - All pointer callbacks (`onPointerDown`, `onPointerMove`, `onPointerUp`, `onPointerCancel`) and drag callbacks (`onVerticalDragUpdate`, `onVerticalDragEnd`, `onHorizontalDragStart`, `onHorizontalDragUpdate`, `onHorizontalDragEnd`, `onHorizontalDragCancel`, `onTap`) remain untouched at the root level.
   - Physics snapping, velocity tracking via `VelocityTracker.withKind(PointerDeviceKind.touch)`, and sheet transitions continue to govern the root `_sheetAnimation`.
   - Collapsed miniplayer mode (`data.clampedProgress <= 0.0`) remains identical to the existing layout: docked flush at bottom edge with `navBarHeight = 0.0`, left cleared past `NavigationRail` (`x >= 72.0`), horizontal swipe-to-skip enabled.

4. **Test Finder Consistency**:
   - `T1-EXP-01` requires `find.byType(PlayerControls)` to find **exactly one** widget.
   - Therefore, when `isLandscape && data.clampedProgress > 0.0`, only the 2-column `PlayerControls` must be mounted; the collapsed miniplayer `PlayerControls` must not be duplicated in the tree.
   - `QueueView` remains mounted at the top of the Stack, sliding up when `data.queueProgress > 0.0`, satisfying `T1-EXP-05` and `E2E-T3-04`.

---

## 3. Caveats

- **Scope Delimitation**: This report covers FEAT-05 (2-column expanded NowPlaying in landscape) and its coordination with FEAT-03 (deadspace/insets) and FEAT-04 (rotation resynchronization). Detail pages (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) belong to Milestone 3 (FEAT-06/FEAT-07), and dialog keyboard clamping belongs to Milestone 4 (FEAT-08).
- **Warning on Missing Mock MediaStore on Desktop Linux**: Warning messages from `on_audio_query_forked:android` during test runs are expected plugin lookup notices on Linux desktop and do not affect widget test execution or assertion verification.
- **T1-EXP-01 controls Finder Constraint**: Notice `find.byType(PlayerControls)` checks `findsOneWidget`. Any implementation that stacks a hidden miniplayer underneath the expanded layout must use conditional branching or `Offstage` so that duplicate `PlayerControls` instances are not present.

---

## 4. Conclusion & Recommended Implementation Strategy

### Summary Assessment
FEAT-05 can be implemented cleanly, robustly, and without regressions by introducing an adaptive layout branch inside `lib/ui/miniplayer/now_playing.dart` when `isLandscape && data.clampedProgress > 0.0`, while keeping the portrait layout verbatim and preserving all sheet physics, gesture handling, and collapsed miniplayer behavior.

### Concrete Implementation Blueprint for Worker M2

#### 1. In `lib/ui/miniplayer/now_playing.dart`:
```dart
@override
Widget build(BuildContext context) {
  final Size screenSize = MediaQuery.sizeOf(context);
  final bool isLandscape = screenSize.width > screenSize.height;
  ...
  return ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      return Listener(
        // Keep all Listener callbacks verbatim
        child: GestureDetector(
          // Keep all GestureDetector callbacks verbatim
          child: AnimatedBuilder(
            animation: Listenable.merge([widget.animation, _controller.sAnim, _controller.swipeFadeAnim]),
            builder: (context, child) {
              final data = _controller.calculateAnimationData(widget.animation.value);

              // -------------------------------------------------------------
              // BRANCH A: Portrait or Collapsed Miniplayer
              // -------------------------------------------------------------
              if (!isLandscape || data.clampedProgress <= 0.0) {
                return Stack(
                  children: [
                    // Existing background container with data.bottomOffset
                    // Existing TopBar, ActionRow, QueueButton (hidden when progress == 0)
                    // Existing ClipRRect -> SwipeFadeMask -> TrackInfo & TrackImage
                    // Existing PlayerControls
                    // Existing QueueView
                  ],
                );
              }

              // -------------------------------------------------------------
              // BRANCH B: 2-Column Expanded NowPlaying in Landscape
              // -------------------------------------------------------------
              return Stack(
                children: [
                  // Full-screen background surface
                  Container(
                    width: double.infinity,
                    height: double.infinity,
                    color: Theme.of(context).colorScheme.surface,
                  ),
                  // 2-Column Split View
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Left Column: Artwork (scaled) + Timer/UpNext Chips
                      Expanded(
                        flex: 44,
                        child: Center(
                          child: TrackImage(
                            sAnim: _controller.sAnim,
                            sMaxOffset: _controller.sMaxOffset,
                            siParallax: _controller.siParallax,
                            bounceUp: _controller.bounceUp,
                            maxOffset: _controller.maxOffset,
                            topInset: _controller.topInset,
                            bounceDown: _controller.bounceDown,
                            screenSize: _controller.screenSize,
                            data: data,
                            lyricsAnim: _controller.lyricsAnim,
                            isLandscape: true,
                          ),
                        ),
                      ),
                      // Right Column: TopBar, TrackInfo, PlayerControls, ActionRow
                      Expanded(
                        flex: 56,
                        child: SafeArea(
                          top: true,
                          bottom: true,
                          left: false,
                          right: true,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TopBar(
                                  topRowOpacity: data.topRowOpacity > 0 ? data.topRowOpacity : 1.0,
                                  bounceProgressValue: 1.0,
                                  onSecondary: onSecondary,
                                  onSnapToMini: () => _controller.snapToMini(context),
                                  isLandscape: true,
                                ),
                                TrackInfo(
                                  sAnim: _controller.sAnim,
                                  sMaxOffset: _controller.sMaxOffset,
                                  stParallax: _controller.stParallax,
                                  maxOffset: _controller.maxOffset,
                                  topInset: _controller.topInset,
                                  bounceUp: _controller.bounceUp,
                                  bounceDown: _controller.bounceDown,
                                  screenSize: _controller.screenSize,
                                  data: data,
                                  lyricsAnim: _controller.lyricsAnim,
                                  onToggleLyrics: _controller.toggleLyrics,
                                  isLandscape: true,
                                ),
                                PlayerControls(
                                  maxOffset: _controller.maxOffset,
                                  topInset: _controller.topInset,
                                  bounceUp: _controller.bounceUp,
                                  bounceDown: _controller.bounceDown,
                                  onSecondary: onSecondary,
                                  screenSize: _controller.screenSize,
                                  onTogglePlay: () => _controller.togglePlay(context),
                                  playPauseAnim: _controller.playPauseAnim,
                                  data: data,
                                  lyricsAnim: _controller.lyricsAnim,
                                  onNext: () => _controller.snapToNext(context),
                                  onPrevious: () => _controller.snapToPrev(context),
                                  isLandscape: true,
                                ),
                                _buildLandscapeActionRow(context, onSecondary),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  // Queue View slide-up overlay
                  QueueView(
                    queueProgressValue: data.queueProgress,
                    maxOffset: _controller.maxOffset,
                    topInset: _controller.topInset,
                    controller: _controller.queueScrollController,
                    onReorderBegin: () { ... },
                    onReorderEnd: () { ... },
                    onClose: () => _controller.snapToExpanded(context),
                  ),
                ],
              );
            },
          ),
        ),
      );
    },
  );
}
```

#### 2. In `lib/ui/miniplayer/widgets/track_image.dart`:
Add optional `this.isLandscape = false`:
```dart
final bool isLandscape;

// Inside build():
if (widget.isLandscape) {
  final double artSize = (widget.screenSize.height - widget.topInset - 48.0).clamp(140.0, 240.0);
  return SizedBox(
    width: artSize,
    height: artSize,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        // sAnim swipe previous/next artwork
        // current artwork (NixArtwork) with BorderRadius.circular(16)
        // Sleep timer chip at Positioned(top: 10, left: 10)
        // Up next chip at Positioned(bottom: 8, left: 8, right: 8)
      ],
    ),
  );
}
// Existing portrait build continues unchanged
```

#### 3. In `lib/ui/miniplayer/widgets/player_controls.dart`:
Add optional `this.isLandscape = false`:
```dart
final bool isLandscape;

// Inside build():
if (isLandscape) {
  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      _PlayerSlider(
        currentMusic: currentMusic,
        duration: duration,
        onSecondary: onSecondary,
      ),
      const SizedBox(height: 8),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          BouncingSkipButton.previous(
            iconSize: 32.0,
            icon: FlutterRemix.skip_back_fill,
            color: onSecondary,
            onPressed: onPrevious ?? () => currentMusic.playPrevious(),
          ),
          const SizedBox(width: 24),
          SizedBox(
            height: 56,
            width: 56,
            child: FloatingActionButton(
              onPressed: onTogglePlay,
              elevation: 0,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(100.0)),
              child: AnimatedIcon(
                progress: playPauseAnim,
                icon: AnimatedIcons.play_pause,
                size: 34.0,
              ),
            ),
          ),
          const SizedBox(width: 24),
          BouncingSkipButton.next(
            iconSize: 32.0,
            icon: FlutterRemix.skip_forward_fill,
            color: onSecondary,
            onPressed: onNext ?? () => currentMusic.playNext(),
          ),
        ],
      ),
    ],
  );
}
// Existing portrait build continues unchanged
```

#### 4. In `lib/ui/miniplayer/widgets/top_bar.dart` & `track_info.dart`:
Add `isLandscape` flags to strip redundant `SafeArea` and full-screen `Transform.translate` paddings when nested within the Right Column.

---

## 5. Verification Method

To independently verify this investigation and the downstream implementation:

1. **Verify Feature 10 (Expanded NowPlaying 2-Column Split & Controls)**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 10: NowPlaying Expanded & Queue"
   ```
   *Expected*: All 5 tests (`T1-EXP-01` through `T1-EXP-05`) pass.

2. **Verify Feature 9 (Miniplayer Collapsed Mode in Landscape)**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer"
   ```
   *Expected*: All 5 tests (`T1-MINI-01` through `T1-MINI-05`) pass.

3. **Verify Rotation During Sheet States**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"
   ```
   *Expected*: All 6 tests pass without layout overflows.

4. **Verify Real-World End-to-End Scenario 4**:
   ```bash
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"
   ```
   *Expected*: Scenario 4 passes completely.

5. **Verify Baseline Miniplayer Widget Tests**:
   ```bash
   flutter test test/widgets/
   ```
   *Expected*: All 23 component tests pass.

6. **Static Analysis**:
   ```bash
   flutter analyze lib/ui/miniplayer/
   ```
   *Expected*: `No issues found!`.
