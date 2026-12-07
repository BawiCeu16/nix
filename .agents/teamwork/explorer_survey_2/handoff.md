# Miniplayer & NowPlaying Architecture & Responsive Landscape Survey Report

**Author**: Survey Explorer 2  
**Date**: 2026-11-03  
**Status**: Final  
**Scope**: Miniplayer and NowPlaying architecture, gesture mechanics, sheet physics, animations, controllers, state management, and responsive landscape adaptation strategy for the Nix music application.

---

## 1. Observation

### 1.1 Source File Inventory & Component Architecture

A thorough inspection of the Nix codebase reveals the complete file hierarchy, classes, and responsibilities governing playback UI and sheet interactions:

| File Path | Primary Classes / Types | Core Responsibilities |
|---|---|---|
| `lib/ui/miniplayer/now_playing.dart` | `NowPlaying`, `_NowPlayingState`, `MiniplayerContainerClipper`, `SwipeFadeMask`, `RenderSwipeFadeMask` | Host widget for morphing sheet, root gesture detectors, background container rendering, linear edge fading mask, and container clipping. |
| `lib/ui/miniplayer/controllers/now_playing_controller.dart` | `NowPlayingPhysics`, `NowPlayingController`, `enum ActiveGesture` | Sheet math, staged clamping, velocity tracking, gesture arbitration/locking, horizontal & vertical snapping, back-button popper, and audio stream listeners. |
| `lib/ui/miniplayer/models/animation_data.dart` | `PlayerAnimationData` | Immutable data model holding all 16 calculated animation values (progress, clampedProgress, inverseProgress, bounceProgress, opacity, fastOpacity, bottomOffset, panelHeight, borderRadius, etc.). |
| `lib/ui/miniplayer/widgets/miniplayer_presence_transition.dart` | `MiniplayerPresenceTransition`, `_MiniplayerPresenceTransitionState` | Manages high-performance fade in / fade out of the miniplayer when `CurrentMusicProvider.currentTrack` starts or clears; unmounts to `SizedBox.shrink`. |
| `lib/ui/miniplayer/widgets/expressive_miniplayer_shadow.dart` | `ExpressiveMiniplayerShadow` | Renders the expressive linear gradient shadow above the bottom navigation bar with fade in/out driven by `sheetAnimation` and user settings. |
| `lib/ui/miniplayer/widgets/track_image.dart` | `TrackImage`, `_TrackImageState` | Album artwork (`NixArtwork`), horizontal swipe parallax (`siParallax`), `SleepTimerDialog` indicator badge, and `NixUpNextIndicator`. |
| `lib/ui/miniplayer/widgets/track_info.dart` | `TrackInfo`, `_TrackInfoState` | Track title and artist, long-press copy to clipboard, horizontal swipe parallax (`stParallax`), and typography font-size interpolation. |
| `lib/ui/miniplayer/widgets/player_controls.dart` | `PlayerControls`, `_PlayerSlider`, `_PlayerSliderState` | Material 3 Expressive wavy seekbar (`M3EWavySeekbar`), animated Play/Pause FAB, and `BouncingSkipButton` next/previous controls. |
| `lib/ui/miniplayer/widgets/bouncing_skip_button.dart` | `BouncingSkipButton` | Next/previous skip buttons featuring spring physics velocity compounding and touch scale feedback. |
| `lib/ui/miniplayer/widgets/top_bar.dart` | `TopBar` | Sheet collapse button (`snapToMini`), album/source title display, and options menu modal trigger (`NixDialog`). |
| `lib/ui/miniplayer/widgets/queue_view.dart` | `QueueView`, `_QueueViewState` | Material 3 Expressive reorderable queue list (`M3EReorderableSegmentedList`), top overscroll pull-down gesture to collapse, auto-scroll to current track, floating toolbar. |
| `lib/ui/screens/navigation_screen.dart` | `NavigationScreen`, `_NavigationScreenState` | Root stack orchestrating background page scale-down, bottom navigation translation, dimming overlay, and mounting `NowPlaying`. |
| `lib/ui/screens/controllers/navigation_controller.dart` | `NavigationScreenController` | Manages root `AnimationController animation` (bounds `[-0.1, 2.1]`), tab navigation keys, bottom inset tracking, and back-button routing via `WillPopProvider`. |
| `lib/core/motion/nix_curves.dart` | `NixCurves`, `NixCurvedMotions` | Motion tokens: signature `bouncing` curve (`Cubic(0.25, 1.0, 0.78, 1.0)`), `expressiveEmphasized`, `expressiveDecelerated`. |
| `lib/core/motion/nix_springs.dart` | `NixSprings` | Component spring tokens: `miniplayerSnap`, `trackSwipe`, `buttonPress`, `queueSlide`, `artworkMorph`. |
| `lib/core/motion/nix_durations.dart` | `NixDurations` | Duration tokens: `fast` (180ms), `short` (250ms), `medium` (350ms), `long` (500ms). |
| `lib/core/constants.dart` | `NixConstants` | Global UI constants: `kMiniPlayerHeight = 82.0`, `kNavBarHeight = 80.0`, `kBottomPadding = 0.0`. |
| `lib/core/math_utils.dart` | `rangeProgress`, `progressValue`, `norm`, `inverseAboveOne` | Linear interpolation and progress clamping helpers. |

---

### 1.2 Gesture Mechanics & Physics Architecture

#### 1.2.1 Gesture Arbitration & Locking
In `NowPlayingController` (`lib/ui/miniplayer/controllers/now_playing_controller.dart:660-691`):
```dart
    final dy = event.delta.dy.abs();
    final dx = event.delta.dx.abs();

    if (activeGesture == ActiveGesture.none) {
      if (dy > dx && dy > 2) {
        if (offset >= maxOffset - 10.0) {
          final bool isHandle = event.position.dy < topInset + 160.0;
          if (!isHandle) return;
        }
        activeGesture = ActiveGesture.vertical;
      } else if (dx > dy && dx > 2) {
        if (offset <= maxOffset * 0.4 &&
            (!isInsideMiniplayer(event.position) ||
                !settings.swipeToChangeTrack)) {
          return;
        }
        activeGesture = ActiveGesture.horizontal;
        return;
      } else {
        return;
      }
    }
```
- **Vertical Lock**: Triggered when `dy > dx && dy > 2`. If the sheet is expanded (`offset >= maxOffset - 10.0`), vertical dragging is only permitted when touching the top handle zone (`dy < topInset + 160.0`).
- **Horizontal Lock**: Triggered when `dx > dy && dx > 2`. Only permitted when collapsed in miniplayer (`offset <= maxOffset * 0.4`), inside visible miniplayer bounds (`isInsideMiniplayer`), and `settings.swipeToChangeTrack` is true.

#### 1.2.2 Vertical Physics, Bounds & Snapping
- **Bounds**: `lowerBound = -1.1 * headRoom` (-55.0px), `upperBound = maxOffset * 2`. When `settings.swipeToDismiss` is enabled and sheet is near miniplayer (`prevOffset < 10.0`), `lowerBound = -0.11 * maxOffset`.
- **Velocity Tracking**: `VelocityTracker.withKind(PointerDeviceKind.touch)` tracks vertical fling velocity (`speed`) and displacement (`distance = prevOffset - offset`).
- **Snapping Decisions** (`now_playing_controller.dart:427-458`):
  - Collapsed state (`prevOffset < maxOffset - 100.0`):
    - Fling up (`-speed > 500.0`) or drag up (`-distance > 100.0`): snaps to **Expanded** (`snapToExpanded`).
    - Drag down past threshold (`offset < -50.0`) with `swipeToDismiss`: snaps to **Dismissed** (`snapToDismissed`), halting playback via `CurrentMusicProvider.stop()`.
    - Otherwise settles back to **Mini** (`snapToMini`).
  - Expanded state (`maxOffset - 100.0 <= prevOffset <= maxOffset + 100.0`):
    - Fling down (`speed > 500.0`) or drag down (`distance > 100.0`): snaps to **Mini** (`snapToMini`).
    - Fling up (`-speed > 500.0`) or drag up (`-distance > 100.0`): snaps to **Queue** (`snapToQueue`).
    - Otherwise settles back to **Expanded** (`snapToExpanded`).
  - Queue view state (`prevOffset > maxOffset + 100.0`):
    - Fling down (`speed > 500.0 && distance > 10.0`) or drag down (`distance > 100.0`): snaps back to **Expanded** (`snapToExpanded`).
    - Otherwise settles at **Queue** (`snapToQueue`).
- **Snap Animation**: Animated via `_sheetAnimation.animateTo(offset / maxOffset, curve: NowPlayingPhysics.bouncingCurve, duration: const Duration(milliseconds: 300))`. The curve is `NixCurves.bouncing = Cubic(0.25, 1.0, 0.78, 1.0)`.

#### 1.2.3 Horizontal Track Swiping Physics
- Displaces `sOffset` within `[-sMaxOffset, sMaxOffset]` (where `sMaxOffset = screenSize.width`).
- Drives `sAnim` (`AnimationController` bounded `[-1.0, 1.0]`).
- Parallax offsets: `stParallax = 1.0` (TrackInfo), `siParallax = 1.0` (TrackImage).
- Thresholds for skip: `distance > distanceThreshold` (60px if `fastSwipeArtwork`, else 150px) or `speed > speedThreshold` (400 px/s if `fastSwipeArtwork`, else 1000 px/s).
- Snapping:
  - Previous: `sAnim.animateTo(-1.0, curve: Curves.easeOutQuad, duration: 160ms)` -> `currentMusic.playPrevious()` -> `sAnim.value = 0` -> `_swipeFadeAnim.animateTo(0.0, curve: Curves.easeInQuad, duration: 200ms)`.
  - Next: `sAnim.animateTo(1.0, curve: Curves.easeOutQuad, duration: 160ms)` -> `currentMusic.playNext()` -> `sAnim.value = 0` -> `_swipeFadeAnim.animateTo(0.0, curve: Curves.easeInQuad, duration: 200ms)`.
  - Cancel/Return: `sAnim.animateTo(0.0, curve: NowPlayingPhysics.bouncingCurve, duration: 180ms)`.

---

### 1.3 How the Miniplayer to NowPlaying Transition Works

The transition is a **continuous geometric and visual morphing process** parameterized by `_sheetAnimation.value` ($0.0 \le \text{progress} \le 1.0$ for NowPlaying, up to $2.0$ for Queue):

1. **Background Container Morphing** (`now_playing.dart:110-171`):
   - In Miniplayer ($\text{progress} = 0$): Height is 82.0px, horizontal padding is 12px, vertical padding is 12px, border radius is 20px on all 4 corners.
   - Sits at `bottomOffset = -80.0 - bottomInset` (directly above the 80px bottom NavigationBar).
   - In Expanded NowPlaying ($\text{progress} = 1.0$): Height expands to `panelHeight = maxOffset / 1.6`, horizontal/vertical padding reduces to 0, bottom border radii become 0, top border radii become 26px (`20.0 + 6.0 * progress`).
   - Simultaneously, `NavigationScreen`'s dimming layer cross-fades to opaque surface color, completely covering the background.
2. **Artwork Morphing** (`track_image.dart:124-201`):
   - In Miniplayer: Aligned at `bottomLeft`, sized $58 \times 58$px, border radius 15px (circular).
   - In Expanded NowPlaying: Moves to `bottomCenter`, sizes up to `expandedSize` (up to $\text{width} - 46$px), sits at vertical offset $-maxOffset / 2.30$.
3. **Track Information Morphing** (`track_info.dart:172-284`):
   - In Miniplayer: Aligned at `bottomLeft`, positioned beside the artwork thumbnail (left spacing 82px, right spacing 88px leaving space for play/skip controls), title font size 18px, artist font size 15px.
   - In Expanded NowPlaying: Moves to $-maxOffset / 3.6$ from bottom, centered width, title font size grows to 24px, artist font size grows to 17px.
4. **Playback Controls Morphing** (`player_controls.dart:61-185`):
   - In Miniplayer: Aligned at `bottomRight`. Play button is a 60px FAB with a 32px play/pause icon. Skip buttons are completely hidden (`fastOpacity = 0.0`).
   - In Expanded NowPlaying: Play button moves to bottom-center (right margin $\frac{\text{width}}{2} - 40$), scales up to 80px FAB with 46px animated play/pause icon. Skip buttons fade in (`fastOpacity = (bounceClampedProgress * 10 - 9).clamp(0, 1)`).
5. **Seekbar & Actions Entrance**:
   - The M3E wavy seekbar sits at vertical offset $-maxOffset / 4.3$ and fades in via `fastOpacity`.
   - The M3E action toggle group (Shuffle, Favorite, Repeat) and Queue button sit at the bottom and fade in via `opacity = (bounceClampedProgress * 5 - 4).clamp(0, 1)`.

---

## 2. Logic Chain: Analysis of Landscape Behavior & Failure Modes

### 2.1 Failure Mode 1: Vertical Layout Crowding & Overlap in Landscape
- **Direct Observation**:
  - In landscape on a typical mobile device, screen height is between 360px and 420px (e.g. 840x390 or 800x380).
  - In `now_playing.dart`, elements are vertically stacked using offsets scaled from `maxOffset` (where `maxOffset = screenSize.height = 380.0`):
    - TopBar: height ~60-70px.
    - Artwork: `expandedSize` is clamped to at least 120px (`availableHeight.clamp(120.0, maxStandardSize)`). Offset is $-380 / 2.30 = -165.2$px from bottom.
    - TrackInfo: offset is $-380 / 3.6 = -105.5$px from bottom (height 82px).
    - Slider (Seekbar): offset is $-380 / 4.3 = -88.4$px from bottom (height ~40px).
    - PlayControls: offset is $-380 / 7.5 = -50.7$px from bottom (height 80px).
    - ActionButtons (Shuffle, Favorite, Repeat): sits at bottom 0 to 73px.
- **Inference**:
  - Total vertical height required for single-column stack: $60 + 120 + 82 + 40 + 80 + 73 = 455\text{px}$.
  - Available height is only $360\text{--}380\text{px}$.
  - **Result**: TrackInfo (at $-105$px), Slider (at $-88$px), PlayControls (at $-50$px), and ActionButtons (at $0$ to $73$px) directly collide and overlap each other. The layout becomes completely unusable and aesthetically broken.
- **Deduction**: A single-column vertical stack is physically impossible on landscape mobile screens. An adaptive 2-column layout in landscape is mandatory.

---

### 2.2 Failure Mode 2: Miniplayer Floating Above Screen Bottom
- **Direct Observation**:
  - `NowPlayingPhysics.calculateAnimationData` (`now_playing_controller.dart:89-92`):
    ```dart
    final double bottomOffset =
        (-80 * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);
    ```
  - The constant `-80` hardcodes the portrait bottom `NavigationBar` height.
- **Inference**:
  - In landscape, navigation switches to a side `NavigationRail`; there is no bottom `NavigationBar`.
  - If `-80` remains hardcoded, when $\text{progress} = 0$, `bottomOffset` is $-80 - \text{bottomInset}$.
  - The Miniplayer will float 80px in mid-air above the bottom of the screen with a massive empty void underneath.
- **Deduction**: The bottom navigation bar height (80.0 in portrait, 0.0 in landscape) must be dynamically passed into `NowPlayingPhysics.calculateAnimationData` and `NowPlayingController`.

---

### 2.3 Failure Mode 3: DeadSpace Touch Deadzone in Landscape
- **Direct Observation**:
  - `NowPlayingPhysics.deadSpace = 100.0` (`now_playing_controller.dart:24`).
  - Used in pointer and drag event filters (`lines 645, 661, 757, 815`):
    ```dart
    if (event.position.dy > screenSize.height - NowPlayingPhysics.deadSpace) {
      return;
    }
    ```
- **Inference**:
  - In portrait ($H = 800$), $100$px covers the bottom `NavigationBar` (80px + inset).
  - In landscape ($H = 380$), $100$px is **26.3% of the entire screen height**.
  - In landscape, the Miniplayer is at the bottom: $Y = 380 - 82 = 298$px to $380$px.
  - The deadspace check ignores any touch where $Y > 380 - 100 = 280$px.
  - Since $298 > 280$, **100% of touches on the Miniplayer in landscape will be rejected**.
  - Tapping to expand, dragging up to expand, and swiping left/right to skip tracks will be completely disabled.
- **Deduction**: `deadSpace` must not be a static 100.0 constant. It must reflect the actual bottom bar height ($80.0 + \text{bottomInset}$ in portrait, $\text{bottomInset}$ or $0.0$ in landscape).

---

### 2.4 Failure Mode 4: Dimension Update & State Desync on Screen Rotation
- **Direct Observation**:
  - `NowPlayingController.updateDimensions` (`now_playing_controller.dart:365-385`):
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
- **Inference**:
  - Suppose NowPlaying is expanded in portrait ($H = 800$, $\text{offset} = 800$, $\text{maxOffset} = 800$, $\text{animation.value} = 1.0$).
  - Device rotates to landscape ($H = 380$).
  - `updateDimensions` is called: `firstLoad` evaluates to `false` (since $\text{offset} = 800 \ne 0$).
  - `maxOffset` becomes $380$, but `offset` remains $800$!
  - `offset / maxOffset` becomes $800 / 380 = 2.105$!
  - The controller now incorrectly believes the sheet is in the **Queue View** (or beyond maximum upper bound).
  - Any subsequent touch will snap or jump violently.
  - Conversely, rotating from landscape expanded ($\text{offset} = 380$) to portrait ($H = 800$) leaves $\text{offset} = 380$, resulting in $\text{progress} = 380 / 800 = 0.475$ (sheet collapses halfway down).
- **Deduction**: Whenever `updateDimensions` runs and `screenSize` changes, `offset` and `prevOffset` must be re-synchronized to the normalized animation progress:
  ```dart
  offset = _sheetAnimation.value * maxOffset;
  prevOffset = offset;
  ```

---

### 2.5 Failure Mode 5: Miniplayer Overlap with Side NavigationRail
- **Direct Observation**:
  - In `NavigationScreen`, `NowPlaying` is mounted in a full-screen `Stack`.
  - When collapsed in portrait:
    - Width is `double.infinity`.
    - Horizontal padding is 12px on both sides (`hPadding = 12.0`).
    - Clipper and shader mask bounds use `left = hPadding; right = screenSize.width - hPadding;`.
- **Inference**:
  - In landscape, a `NavigationRail` of width $W_{\text{rail}} \approx 72\text{--}80$px is placed on the start/left edge.
  - If the Miniplayer spans from $X = 0$, its thumbnail artwork (left: 12px) will overlap and obscure the bottom destination of the `NavigationRail`.
  - When expanded, NowPlaying should cover the entire screen for an immersive player experience.
- **Deduction**: The Miniplayer's left coordinate when collapsed must offset by $W_{\text{rail}}$. As the sheet expands ($\text{clampedProgress} \to 1.0$), the left offset should smoothly transition from $W_{\text{rail}}$ to $0.0$:
  $$\text{leftMargin} = (W_{\text{rail}} \cdot \text{inverseClampedProgress}) + \text{hPadding}$$
  This preserves the continuous morphing animation without visual jumps.

---

## 3. Core Invariant Checklist (Must Be Preserved Verbatim)

To fulfill Requirement **R3 (Preservation of Miniplayer and NowPlaying Core Foundation)**, the following invariants must remain strictly intact:

- [x] **Gesture Recognizer Hierarchy & Routing**:
  - The outer `Listener` (`onPointerDown`, `onPointerMove`, `onPointerUp`, `onPointerCancel`) and inner `GestureDetector` (`onTap`, `onVerticalDragUpdate`, `onVerticalDragEnd`, `onHorizontalDragStart`, etc.) in `now_playing.dart:77-95` must remain the top-level touch pipeline.
- [x] **Velocity Tracking & Fling Thresholds**:
  - `VelocityTracker.withKind(PointerDeviceKind.touch)` tracking dy and dx.
  - Vertical fling threshold: $500.0\text{ px/s}$.
  - Horizontal fling threshold: $400.0\text{ px/s}$ (fast swipe) / $1000.0\text{ px/s}$ (standard).
  - Distance actuation threshold: `NowPlayingPhysics.actuationOffset` ($100.0\text{ px}$).
- [x] **Gesture Arbitration & Locking**:
  - `ActiveGesture` state machine (`none`, `vertical`, `horizontal`).
  - Disambiguation threshold: $\Delta > 2\text{ px}$ with dominant axis comparison.
  - Drag handle check at top of sheet when expanded ($Y < \text{topInset} + 160$).
- [x] **Spring Physics & Curves**:
  - Signature sheet snapping curve: `NowPlayingPhysics.bouncingCurve` (`NixCurves.bouncing` = `Cubic(0.25, 1.0, 0.78, 1.0)`).
  - Horizontal swipe settle curve: `Curves.easeOutQuad` (160ms) and `Curves.easeInQuad` (200ms).
  - Skip button bounce: `BouncingSkipButton` spring velocity compounding.
- [x] **State Controllers & Stream Hooks**:
  - `NavigationScreenController.animation` normalized progress controller ($[-0.1, 2.1]$).
  - `CurrentMusicProvider` audio hooks (`onBeforePlayNext`, `onAfterPlayNext`, `onBeforePlayPrevious`, `onAfterPlayPrevious`).
  - `playPauseAnim` (500ms) synchronized with `isPlayingStream`.
  - `lyricsAnim` (300ms) toggle state.
- [x] **Back Navigation Integration**:
  - `WillPopProvider` popper registration:
    - If $\text{offset} > \text{maxOffset}$: snaps to expanded, returns `false`.
    - If $\text{offset} > \text{maxOffset} / 2$: snaps to mini, returns `false`.
    - Otherwise returns `true` (allows tab/app pop).
- [x] **Queue Rebound Gesture**:
  - `queueScrollController` overscroll listener detecting forward pull at scroll offset 0 to smoothly collapse queue back to expanded player.
- [x] **Dynamic Anti-Aliased Clipping & Linear Edge Shader Fade**:
  - `MiniplayerContainerClipper` and `SwipeFadeMask` activated only when `clampedProgress <= 0.4 && isSwipingTrack`. Zero overhead when resting or expanded.

---

## 4. Concrete Landscape Adaptation Strategy

### 4.1 Architecture Diagram: Responsive Sheet Transformation

```
+-----------------------------------------------------------------------------------+
| PORTRAIT LAYOUT                                                                   |
|                                                                                   |
|  [ TopBar: Album & Menu ]                                                         |
|                                                                                   |
|  +-----------------------+                                                        |
|  |                       |                                                        |
|  |     Album Artwork     |  (Height = width - 46, centered)                       |
|  |                       |                                                        |
|  +-----------------------+                                                        |
|                                                                                   |
|  Track Title & Artist                                                             |
|                                                                                   |
|  [ Wavy Seekbar & Timestamps ]                                                    |
|                                                                                   |
|  [ Prev ]    (( PLAY/PAUSE FAB ))    [ Next ]                                     |
|                                                                                   |
|  [ Shuffle ] [ Favorite ] [ Repeat ]        [ Queue ]                             |
+-----------------------------------------------------------------------------------+

+-----------------------------------------------------------------------------------+
| LANDSCAPE LAYOUT (2-COLUMN RESPONSIVE SPLIT)                                      |
|                                                                                   |
|  LEFT COLUMN (42% width)            RIGHT COLUMN (58% width)                      |
|  +-----------------------+          +------------------------------------------+  |
|  |                       |          | [ TopBar: Album Source & Options Menu ]  |  |
|  |     Album Artwork     |          |                                          |  |
|  |    (200x200 square)   |          | Track Title (Font 22)                    |  |
|  |   [Timer]   [UpNext]  |          | Artist Name (Font 16)                    |  |
|  +-----------------------+          |                                          |  |
|                                     | [ ~~~~~ M3E Wavy Seekbar ~~~~~ ]         |  |
|                                     | 01:24                              03:45 |  |
|                                     |                                          |  |
|                                     | [Prev]     (( PLAY/PAUSE ))     [Next]   |  |
|                                     |                                          |  |
|                                     | [ Shuffle | Fav | Repeat ]     [ Queue ] |  |
|                                     +------------------------------------------+  |
+-----------------------------------------------------------------------------------+
```

### 4.2 Mathematical Model & Parameterization Updates

#### 1. Parameterized Inset Model
Extend `NowPlayingPhysics.calculateAnimationData` and `NowPlayingController.updateDimensions` with navigation geometry:
- `navBarHeight`: $80.0$ in portrait, $0.0$ in landscape.
- `navRailWidth`: $0.0$ in portrait, $80.0$ (or configured rail width) in landscape.

```dart
// NowPlayingPhysics.calculateAnimationData:
final double bottomOffset =
    (-navBarHeight * inverseClampedProgressValue +
        progressValue.clamp(-1, 0) * -200) -
    (bottomInset * inverseClampedProgressValue);
```

#### 2. Dynamic Deadspace
```dart
// NowPlayingPhysics.getDeadSpace:
static double getDeadSpace({required double navBarHeight, required double bottomInset}) {
  return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
}
```
This ensures zero deadzone interference in landscape while maintaining navigation bar touch pass-through in portrait.

#### 3. Proportional Orientation Rescaling
```dart
// NowPlayingController.updateDimensions:
void updateDimensions({
  required Size screenSize,
  required double topInset,
  required double bottomInset,
  double navBarHeight = 80.0,
  double navRailWidth = 0.0,
}) {
  final bool isSizeChanged = this.screenSize != screenSize;
  this.screenSize = screenSize;
  maxOffset = screenSize.height;
  sMaxOffset = screenSize.width;
  this.topInset = topInset;
  this.bottomInset = bottomInset;
  this.navBarHeight = navBarHeight;
  this.navRailWidth = navRailWidth;

  // Re-synchronize absolute offsets to normalized sheet progress on rotation
  offset = _sheetAnimation.value * maxOffset;
  prevOffset = offset;
}
```

#### 4. Responsive Two-Column Layout in Expanded NowPlaying
In `now_playing.dart`:
- When `isLandscape` is true and `data.clampedProgress > 0.5`:
  - Split the screen horizontally into two columns using a `Row`:
    - **Left Column** (`Expanded(flex: 42)` or `SizedBox(width: artworkWidth)`):
      - Hosts `TrackImage` with responsive sizing: $\text{artworkSize} = (\text{screenHeight} - \text{topInset} - \text{bottomInset} - 48)\text{.clamp}(160.0, 240.0)$.
      - Sleep timer chip and Up Next indicator remain attached to artwork.
    - **Right Column** (`Expanded(flex: 58)`):
      - Header: `TopBar` (compact layout).
      - Track Info: Title & Artist.
      - Timeline: `_PlayerSlider` (`M3EWavySeekbar`).
      - Playback Controls: `BouncingSkipButton.previous`, Play/Pause FAB ($70\text{px}$), `BouncingSkipButton.next`.
      - Actions Bar: `M3EToggleButtonGroup` (Shuffle, Favorite, Repeat) and Queue button side by side.
- When `data.clampedProgress <= 0.5` (Miniplayer resting or early drag):
  - Preserves the existing horizontal miniplayer bar at the bottom right of the NavigationRail, retaining artwork thumbnail on the left, title/artist in center, and controls on the right.

---

## 5. Caveats

1. **Large Foldables and Square Tablets**:
   - Devices with square aspect ratios (e.g., 1:1 or 4:3 with height > 600px in landscape) have sufficient vertical height to accommodate either portrait or landscape layouts. The 2-column layout should activate based on aspect ratio ($\text{width} > \text{height}$) or height threshold ($\text{height} < 600$).
2. **Desktop / Web Environments**:
   - Nix is currently focused on Android/mobile. If extended to desktop, NavigationRail width and window resizing will require listening to window metrics, which the proposed `navRailWidth` parameterization natively supports.
3. **Queue Reorder in Landscape**:
   - When the queue view is expanded in landscape, it can either cover the full width or cover the right column while preserving artwork on the left. The full-width slide-up is easiest to maintain without changing `QueueView` internals.

---

## 6. Conclusion

1. **Root Cause of Landscape Incompatibility**:
   - The current Miniplayer/NowPlaying implementation is hardcoded for vertical portrait geometry:
     - Hardcoded $-80$px in `bottomOffset` creates a floating gap in landscape.
     - Hardcoded `deadSpace = 100.0` blocks all touch inputs on the miniplayer in landscape.
     - Single-column vertical stacking exceeds available landscape screen height (455px required vs 360-380px available), causing severe overlap and unreadability.
     - Unsynchronized `offset` in `updateDimensions` creates erratic jumps and queue false-triggers on screen rotation.
2. **Preservation of Core Integrity**:
   - None of the core mechanics (gesture arbitration, velocity tracking, spring physics, cubic curves, back-button poppers, audio hooks, anti-aliasing shaders) need to be rewritten or replaced.
   - All core mechanisms are preserved verbatim by parameterizing navigation insets (`navBarHeight`, `navRailWidth`) and adopting an adaptive 2-column layout in the expanded state.
3. **Actionable Next Steps**:
   - Provide this architectural survey and parameterization contract to the implementation team to ensure zero regressions while enabling production-quality responsive landscape support.

---

## 7. Verification Method

To independently verify the architecture and validate proposed changes:

1. **Automated Test Suite**:
   Run the project test suite to verify existing miniplayer tests pass:
   ```bash
   flutter test test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/miniplayer_swipe_cut_off_test.dart test/widgets/bouncing_skip_button_test.dart
   ```
2. **Static Analysis**:
   Ensure zero analyzer warnings or errors:
   ```bash
   flutter analyze
   ```
3. **Landscape Widget Tests**:
   Verify landscape layout with simulated landscape constraints:
   ```dart
   tester.view.physicalSize = const Size(840, 390);
   tester.view.devicePixelRatio = 1.0;
   // Pump NavigationScreen and verify no RenderFlex overflow exceptions occur
   ```
4. **Invalidation Conditions**:
   - If `NowPlayingController` velocity tracking or gesture disambiguation is modified such that swipe-to-skip or vertical sheet drag fails to trigger.
   - If `deadSpace` calculation continues to reject touches when $Y > \text{screenHeight} - 100$ in landscape.
   - If any `RenderFlex` overflow is logged in the console during orientation switching between portrait ($400 \times 800$) and landscape ($800 \times 400$).
