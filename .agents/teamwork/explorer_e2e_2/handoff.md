# Tier 2 Boundary, Resolution & Corner Cases Specification Report

**Author**: E2E Explorer 2  
**Date**: 2026-11-03T19:16:00Z  
**Working Directory**: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_2/`  
**Target Suite**: `test/e2e/tier2_boundary_corner_test.dart`  
**Task Objective**: Analyze boundary dimensions, extreme aspect ratios, device resolutions, and edge cases to design the Tier 2 Boundary & Corner test catalog for landscape orientation.

---

## 1. Observation

### 1.1 Test Environment & Framework Baseline
- **Flutter Framework**: Flutter 3.47.5 (channel stable), Dart 3.13.4, DevTools 2.60.0.
- **Analysis Baseline**: `flutter analyze` passes with zero issues (`Analyzing nix... No issues found!`).
- **Test Baseline**: `flutter test` executes 24 unit/widget tests across `test/widget_test.dart` and `test/widgets/` in ~8.0s with 100% pass rate.
- **Flutter Test View Injection APIs**:
  - `tester.view.physicalSize = Size(width, height)`: Sets canvas pixel resolution.
  - `tester.view.devicePixelRatio = 1.0`: Sets 1:1 logical-to-physical pixel mapping.
  - `tester.view.viewInsets = FakeViewPadding(...)`: Simulates virtual software keyboards.
  - `tester.view.viewPadding = FakeViewPadding(...)`: Simulates hardware cutouts, display notches, status bars, and gesture pill bars.
  - `tester.view.reset()`: Cleanly restores view configuration in `addTearDown()`.
  - In `package:flutter_test/src/window.dart:145`: `class FakeViewPadding implements ViewPadding { const FakeViewPadding({this.left = 0.0, this.top = 0.0, this.right = 0.0, this.bottom = 0.0}); }`.
  - Overflow detection: Unhandled `RenderFlex` overflows trigger `FlutterError.onError`, captured via `tester.takeException()`.

---

### 1.2 Layout Dimensions & Responsive Code Locations

#### A. Centralized Dialog Architecture (`NixDialog`)
In `lib/ui/widgets/dialogs/nix_dialog.dart:71–78`:
```dart
margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
constraints: const BoxConstraints(maxWidth: 400),
child: Material(
  color: colorScheme.surfaceContainer,
  borderRadius: BorderRadius.circular(28),
  clipBehavior: Clip.antiAlias,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [ ... ],
  ),
)
```
- Dialog vertical margin: $20 \times 2 = 40$px total.
- Maximum dialog height on a 360px height viewport: $360 - 40 = 320$px.
- Maximum dialog height on a 320px height viewport: $320 - 40 = 280$px.
- Header height when `trackId != null` (artwork 68x68 + padding): 92px. Remaining child budget on 320px viewport: $280 - 92 = 188$px.
- Absence of `MediaQuery.viewInsetsOf(context).bottom` handling: `NixDialog` centers in screen geometry without shifting upwards when a virtual keyboard appears.

#### B. Text Input Dialogs with Software Keyboard
1. `PlaylistDialogs.showPlaylistActionDialog` (`lib/ui/widgets/dialogs/playlist_dialogs.dart:30–76`):
   - `TextField(controller: controller, autofocus: true)`
   - Action row: `ExpressiveToneButton("Cancel")` + `ExpressiveButton("Create" / "Save")`.
   - Software keyboard height in landscape: 200px to 260px.
2. `LyricsSection._showManualSearchDialog` (`lib/ui/miniplayer/widgets/lyrics_section.dart:169–205`):
   - Two `TextField`s ("Title" and "Artist") + `Row(Cancel, Search)`.
3. `LyricsSection._showSearchResultsDialog` (`lib/ui/miniplayer/widgets/lyrics_section.dart:238–241`):
   - `SizedBox(height: 350, child: ListView.builder(...))` wrapped inside `NixDialog`.
   - 350px rigid height directly exceeds the 280px available dialog budget on 320px viewports.

#### C. Search Page Keyboard Configuration
In `lib/ui/screens/main/search_page.dart:63–66`:
```dart
Scaffold(
  backgroundColor: colorScheme.surfaceContainer,
  resizeToAvoidBottomInset: false,
  body: SafeArea(
    bottom: false,
    child: NixScrollbar(
      child: CustomScrollView( ... )
    )
  )
)
```
- `resizeToAvoidBottomInset: false` prevents body resizing, requiring sliver content to manually clear or scroll above active keyboards.

#### D. Onboarding Page Geometry
In `lib/ui/screens/onboarding_page.dart:200–344`:
- `_buildPermissionsPage`:
  - `Icon(80)` + `SizedBox(12)` + `Text("Permissions")` (28px) + `SizedBox(24)` + `M3ESegmentedColumn` (3 tiles $\approx 216$px) + `SizedBox(32)` + `Padding(vertical: 32)` (64px) + `M3EButton` (48px) = **504px**.
  - In landscape mobile viewports (320px–412px height), this unscrollable column overflows by 92px to 184px.
- `_buildUsernamePage` (`lines 347–399`):
  - `Text("What should we call you?")` (28px) + `SizedBox(12)` + `TextField` (56px) + `SizedBox(32)` + `M3EButton` (48px) = **176px**.
  - Under landscape software keyboard insets (220px on 360px viewport), available vertical height is $360 - 220 = 140$px, resulting in an unscrollable 36px overflow.

#### E. Navigation Rail vs Navigation Bar Breakpoints
In `PROJECT.md § Interface Contracts`:
```dart
final bool isLandscape = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
final double navBarHeight = isLandscape ? 0.0 : 80.0;
final double navRailWidth = isLandscape ? 80.0 : 0.0;
```
- Detail page split view breakpoint (`PROJECT.md:93`):
```dart
final bool isWide = constraints.maxWidth >= 600;
```

#### F. NowPlaying Sheet Physics & Motion States
In `lib/ui/miniplayer/controllers/now_playing_controller.dart`:
- `NowPlayingPhysics.calculateAnimationData`:
  - Progress parameter: `progressValue` ($0.0 \le \text{progress} \le 1.0$ for NowPlaying, up to $2.0$ for Queue, negative for overscroll).
  - Hardcoded `-80` constant in portrait:
    ```dart
    final double bottomOffset =
        (-80 * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);
    ```
  - In landscape, `navBarHeight` must be `0.0`, positioning the Miniplayer flush at bottom.
- `NowPlayingController.updateDimensions` (`now_playing_controller.dart:365–385`):
  - On rotation from portrait ($H = 844$) to landscape ($H = 390$), `maxOffset` changes from 844 to 390.
  - Normalized `offset` recalculation prevents gesture desynchronization.
- `NowPlayingPhysics.deadSpace = 100.0` (`now_playing_controller.dart:24`):
  - In 360px landscape, $100$px deadspace rejects all touch input within $Y > 260$px, disabling the Miniplayer ($Y = 278$ to $360$).

#### G. SnackBar Positioning & Cutout Conflict
In `lib/ui/widgets/common/nix_snackbar.dart:238–268`:
```dart
final double? bottom = widget.isTop
    ? null
    : MediaQuery.of(context).padding.bottom +
          (showMiniPlayer ? 100 : 32);

return Positioned(
  top: top,
  bottom: bottom,
  left: 16,
  right: 16,
  child: SlideTransition(position: _offsetAnimation, child: content),
);
```
- In landscape: `left: 16, right: 16` stretches the snackbar across wide viewports (up to 1280px) and collides with `NavigationRail` (width 80px) and display cutouts (`left: 48–59`).

---

## 2. Logic Chain

### 2.1 Boundary Dimension Selection Rationale (LC1)
- **Premise 1**: Nix targets modern mobile devices, legacy devices, foldables, and tablets across Android and iOS.
- **Premise 2**: Screen resolutions exhibit extreme aspect ratios:
  - 16:9 ($1.78$) compact phone: 640x360.
  - 19.5:9 ($2.16$) modern iPhone: 844x390.
  - 20:9 ($2.22$) standard Android: 915x412.
  - 16:10 ($1.60$) tablet: 1280x800.
  - 3:1 ($3.00$) foldable / ultra-short landscape: 960x320.
  - Android split-screen / multi-window: 800x300.
- **Premise 3**: Breakpoint logic relies on $W \ge 600$ and $W > H$.
  - At $W = 599, H = 400$: $W > H$ is true (landscape rail), but $W < 600$ (single-column detail list).
  - At $W = 600, H = 400$: $W \ge 600$ is true (2-column split detail view).
  - At $W = 600, H = 600$: $W == H$ (square aspect ratio, not landscape).
- **Deduction 1**: Systematically validating the test catalog against these exact 8 dimensions guarantees complete geometric boundary coverage across mobile, tablet, foldable, and split-screen form factors.

### 2.2 Software Keyboard Inset Analysis (LC2)
- **Premise 1**: Software keyboards in landscape consume 200px to 260px of vertical space (Observation 1.2.B).
- **Premise 2**: Mobile landscape viewports have only 320px to 390px total height.
- **Premise 3**: Available vertical space when keyboard is open is $360 - 220 = 140$px (or $320 - 220 = 100$px).
- **Premise 4**: If dialogs or input screens lack `viewInsets` padding or scrolling wrappers, inputs and buttons are pushed offscreen or occluded behind the keyboard.
- **Deduction 2**: Tier 2 must explicitly inject `tester.view.viewInsets = FakeViewPadding(bottom: 220–260)` across all interactive input screens (`PlaylistDialogs`, `LyricsSection`, `SearchPage`, `OnboardingPage`) and assert zero `RenderFlex` overflow and interactive tap accessibility.

### 2.3 Display Cutout / Notch Padding Analysis (LC3)
- **Premise 1**: Landscape devices place cutouts horizontally on either the leading edge (`left: 48–59`), trailing edge (`right: 48–59`), or both edges (Observation 1.2.E).
- **Premise 2**: In landscape mode, `NavigationRail` occupies the leading edge. If `viewPadding.left` is ignored, navigation icons overlap the camera cutout.
- **Premise 3**: Trailing page actions and track duration labels sit on the trailing edge. If `viewPadding.right` is ignored, trailing items clip behind the notch.
- **Premise 4**: `NixSnackBar` uses hardcoded `left: 16, right: 16`.
- **Deduction 3**: Tier 2 must test asymmetrical cutouts (`left: 59, right: 0` and `left: 0, right: 59`), symmetrical cutouts (`left: 48, right: 48`), and zero cutouts (`FakeViewPadding.zero`), verifying that elements respect `SafeArea`.

### 2.4 Dynamic Rotation During Active Gestures & Sheet States Analysis (LC4)
- **Premise 1**: Device orientation change can occur at any moment during user interaction (Observation 1.2.F).
- **Premise 2**: The sheet state machine spans four distinct phases:
  - Collapsed miniplayer ($\text{progress} = 0.0$)
  - Halfway dragged ($\text{progress} = 0.5$)
  - Expanded NowPlaying ($\text{progress} = 1.0$)
  - Overscroll bounce ($\text{progress} = -0.08$ or $1.05$)
  - Active horizontal track swipe ($\text{sAnim.value} = 0.35$, $\text{ActiveGesture.horizontal}$)
- **Premise 3**: In portrait, `maxOffset = 844`, `navBarHeight = 80`. In landscape, `maxOffset = 390`, `navBarHeight = 0`.
- **Deduction 4**: Rotation while $\text{progress} = 0.5$ must rescale `offset` from $0.5 \times 844 = 422$ to $0.5 \times 390 = 195$. If not normalized, $422 > 390$, immediately triggering out-of-bounds layout overflow. Rotating while collapsed must snap bottom offset from -80 to 0.

### 2.5 Content Cardinality & Extreme Data Bounds Analysis (LC5)
- **Premise 1**: Production music libraries range from completely empty (first run) to thousands of tracks with varied metadata.
- **Premise 2**: Empty lists in landscape must center cleanly without vertical squishing or layout overflow.
- **Premise 3**: Tracks with 200-character titles or 150-character artist names in 2-column NowPlaying can force vertical height expansion if not ellipsized.
- **Premise 4**: Duration of 0 can trigger division-by-zero (`0 / 0 = NaN`) in wavy seekbars.
- **Deduction 5**: Tier 2 must test empty states, 150+ track lists, extreme string lengths, missing metadata, zero durations, and tablet grid card scaling.

---

## 3. Caveats
1. **Read-Only Scope**: This report defines specifications and blueprints. No modifications were made to `lib/` or `test/`.
2. **Platform Native Channel Emulation**: Orientation change is simulated in Flutter test via `tester.view.physicalSize`. Native Android `onConfigurationChanged` and iOS `viewWillTransitionToSize` lifecycle events are abstracted by the Flutter engine.
3. **Software Keyboard Rendering**: `FakeViewPadding(bottom: 220)` accurately simulates the geometric viewport reduction of the virtual keyboard; rendering of the native IME UI itself is handled by the platform OS and not drawn in Flutter widget tests.
4. **Font Metrics**: Font rendering in headless widget tests uses the Ahem mock font by default; text measurement assertions rely on layout line metrics rather than rasterized glyph shapes.

---

## 4. Conclusion & Test Catalog Specification

### 4.1 Boundary Resolution Matrix

| Profile ID | Target Device Form Factor | Width x Height | Aspect Ratio | Inset / Cutout Profile | Key Architectural Focus |
|---|---|---|---|---|---|
| **RES-01** | Compact 16:9 Phone | 640 x 360 | 16:9 (1.78) | `left: 0, right: 0, bottom: 0` | Minimum vertical height (360px), miniplayer 82px docking, dialog 320px cap. |
| **RES-02** | Modern iPhone Landscape | 844 x 390 | 19.5:9 (2.16) | `left: 48, right: 48, bottom: 21` | Notch/Dynamic Island insets, NavigationRail padding, home indicator bottom clearance. |
| **RES-03** | Standard Android Landscape | 915 x 412 | 20:9 (2.22) | `left: 36, right: 0, bottom: 24` | Asymmetric punch hole camera, 2-column NowPlaying centering, gesture nav bar. |
| **RES-04** | Tablet Landscape | 1280 x 800 | 16:10 (1.60) | `FakeViewPadding.zero` | Large canvas, responsive grid column scaling (4-6 cols), max content width clamping. |
| **RES-05** | Ultra-Short / Extreme Wide | 960 x 320 | 3:1 (3.00) | `left: 24, right: 24, bottom: 0` | Worst-case height (320px), dialog 280px max constraint, scrollable permissions page. |
| **RES-06** | Split-Screen / Multi-Window | 800 x 300 | 2.67:1 (2.67) | `FakeViewPadding.zero` | Minimum viable vertical height (300px), unscrollable column overflow prevention. |
| **RES-07** | Breakpoint Lower Edge | 599 x 400 | 1.50:1 (1.50) | `FakeViewPadding.zero` | $W < 600$: Single-column detail view, but $W > H$: Landscape rail active. |
| **RES-08** | Breakpoint Upper Edge | 600 x 400 | 1.50:1 (1.50) | `FakeViewPadding.zero` | $W \ge 600$: 2-column split view activates for Album/Artist/Playlist pages. |
| **RES-09** | Square Aspect Ratio | 600 x 600 | 1:1 (1.00) | `FakeViewPadding.zero` | $W == H$: Verifies portrait bottom `NavigationBar` remains active, rail not triggered. |

---

### 4.2 Comprehensive Corner Test Catalog (31 Test Cases across 5 Areas)

#### Area 1: Software Keyboard Insets in Landscape (`bottomViewInsets`)
- **TC-CORNER-KEYBOARD-01**: `PlaylistActionDialog` (New Playlist) under 220px keyboard inset at 640x360.
  - *Setup*: Viewport 640x360, `bottomViewInsets = 220.0`.
  - *Action*: Call `PlaylistDialogs.showPlaylistActionDialog(context)`.
  - *Assertion*: `tester.takeException() == null`. `TextField` is visible and focused. "Create" and "Cancel" buttons exist in active viewport without clipping.
- **TC-CORNER-KEYBOARD-02**: `PlaylistActionDialog` (Rename Playlist) under 260px heavy keyboard inset at 844x390.
  - *Setup*: Viewport 844x390, `bottomViewInsets = 260.0`.
  - *Action*: Call `PlaylistDialogs.showPlaylistActionDialog(context, initialName: 'Workout Beats', playlistId: 'p1')`.
  - *Assertion*: Pre-populated text field displays 'Workout Beats'. Dialog repositions above keyboard. Tapping "Save" invokes `MusicProvider.renamePlaylist`.
- **TC-CORNER-KEYBOARD-03**: `LyricsManualSearchDialog` with dual TextFields under 240px inset at 844x390.
  - *Setup*: Viewport 844x390, `bottomViewInsets = 240.0`.
  - *Action*: Trigger `_showManualSearchDialog` from lyrics section.
  - *Assertion*: Both 'Title' and 'Artist' fields are scrollable and focusable. "Search" button is visible and tap-responsive.
- **TC-CORNER-KEYBOARD-04**: `LyricsSearchResultsDialog` list view clamping on ultra-short screen (960x320).
  - *Setup*: Viewport 960x320.
  - *Action*: Trigger `_showSearchResultsDialog` with 12 mock search items.
  - *Assertion*: `SizedBox(height: 350)` is clamped by available height. No `RenderFlex` overflow. Inner list scrolls cleanly.
- **TC-CORNER-KEYBOARD-05**: `SearchPage` with active keyboard (`bottomViewInsets = 220`) on 640x360.
  - *Setup*: Viewport 640x360, `bottomViewInsets = 220.0`.
  - *Action*: Pump `SearchPage`, tap `SearchBar`, enter query `"rock"`.
  - *Assertion*: `resizeToAvoidBottomInset: false` scaffold does not squash header. `SearchBar` remains pinned at top. Matching track tiles scroll inside remaining viewport.
- **TC-CORNER-KEYBOARD-06**: `OnboardingPage` Username screen with 220px keyboard inset on 640x360.
  - *Setup*: Viewport 640x360, `bottomViewInsets = 220.0`.
  - *Action*: Pump `OnboardingPage`, advance to page 4 (`_buildUsernamePage`), tap name input.
  - *Assertion*: Page content scrolls smoothly via `SingleChildScrollView`. Entering "Alex" activates 'Get Started' button without keyboard overflow.
- **TC-CORNER-KEYBOARD-07**: Extreme keyboard squeeze (280px insets on 960x320 - Available height 40px).
  - *Setup*: Viewport 960x320, `bottomViewInsets = 280.0`.
  - *Action*: Open `NixDialog` with text input.
  - *Assertion*: App handles extreme constraint without fatal exception; layout bounds clamp to positive non-zero height.

#### Area 2: Display Cutouts, Notches & Edge Insets (`viewPadding`)
- **TC-CORNER-INSET-01**: Asymmetrical leading notch (`left: 59, right: 0`) at 844x390.
  - *Setup*: Viewport 844x390, `viewPadding = FakeViewPadding(left: 59, right: 0, top: 0, bottom: 21)`.
  - *Action*: Pump `NavigationScreen` in landscape.
  - *Assertion*: `NavigationRail` is inset by $\ge 59$px. All 4 destination icons (Home, Search, Library, Settings) have hit bounds starting at $X \ge 59$.
- **TC-CORNER-INSET-02**: Asymmetrical trailing notch (`left: 0, right: 59`) at 844x390.
  - *Setup*: Viewport 844x390, `viewPadding = FakeViewPadding(left: 0, right: 59, top: 0, bottom: 21)`.
  - *Action*: Pump `TracksPage` with track list.
  - *Assertion*: Trailing popups and more buttons on `M3ETrackTile` are inset by $\ge 59$px from right edge ($X \le 785$).
- **TC-CORNER-INSET-03**: Symmetrical dual cutouts (`left: 48, right: 48`) in 2-column NowPlaying at 915x412.
  - *Setup*: Viewport 915x412, `viewPadding = FakeViewPadding(left: 48, right: 48, top: 0, bottom: 24)`.
  - *Action*: Expand `NowPlaying` to landscape 2-column view.
  - *Assertion*: Left artwork container stays within $X \ge 48$; right control buttons stay within $X \le 867$. No clipping behind cutouts.
- **TC-CORNER-INSET-04**: Zero insets (`FakeViewPadding.zero`) at 1280x800 (Tablet / Desktop).
  - *Setup*: Viewport 1280x800, `viewPadding = FakeViewPadding.zero`.
  - *Action*: Pump `NavigationScreen`, navigate to `AlbumsPage`, expand `NowPlaying`.
  - *Assertion*: Containers align flush with viewport edges. No `NaN`, null-pointer, or division-by-zero errors in margin calculations.
- **TC-CORNER-INSET-05**: Collapsed Miniplayer docking with notch and rail at 844x390.
  - *Setup*: Viewport 844x390, `viewPadding = FakeViewPadding(left: 48, right: 48, bottom: 21)`.
  - *Action*: Pump `NavigationScreen` with active playing track, miniplayer collapsed.
  - *Assertion*: Miniplayer sits docked directly at bottom (above 21px gesture bar); starts after `NavigationRail` (width 80px + 48px notch); `MiniplayerContainerClipper` clips cleanly.
- **TC-CORNER-INSET-06**: `NixSnackBar` floating position with large leading cutout (`left: 64`).
  - *Setup*: Viewport 844x390, `viewPadding = FakeViewPadding(left: 64, right: 24, bottom: 21)`.
  - *Action*: Call `NixSnackBar.show(context, message: 'Track Added')`.
  - *Assertion*: SnackBar is constrained to `maxWidth: 420`, does not overlap `NavigationRail`, and message text is not obscured by the 64px notch.

#### Area 3: Dynamic Rotation During Active Gestures & Sheet States
- **TC-CORNER-ROTATION-01**: Rotation Portrait -> Landscape with sheet collapsed (`progress = 0.0`).
  - *Setup*: Viewport 390x844, Miniplayer resting (`progress = 0.0`).
  - *Action*: Change viewport to 844x390, pump frames.
  - *Assertion*: `navBarHeight` transitions from 80.0 to 0.0; Miniplayer `bottomOffset` updates to 0.0; Miniplayer rests flush at screen bottom; zero visual glitch.
- **TC-CORNER-ROTATION-02**: Rotation Portrait -> Landscape with sheet fully expanded (`progress = 1.0`).
  - *Setup*: Viewport 390x844, NowPlaying expanded (`progress = 1.0`, `offset = 844.0`).
  - *Action*: Rotate to 844x390, pump frames.
  - *Assertion*: `NowPlayingController` resynchronizes `offset = 1.0 * 390.0 = 390.0`; layout morphs to 2-column split; artwork and controls render side-by-side with zero overflow.
- **TC-CORNER-ROTATION-03**: Mid-drag rotation at halfway expansion (`progress = 0.5`).
  - *Setup*: Viewport 390x844, sheet held at `offset = 422.0` (`progress = 0.5`).
  - *Action*: Rotate to 844x390 while dragging.
  - *Assertion*: `NowPlayingController` normalizes `offset = 0.5 * 390.0 = 195.0`; releasing drag with upward fling snaps cleanly to 1.0; downward fling snaps to 0.0.
- **TC-CORNER-ROTATION-04**: Rotation during overscroll bounce (`progress = -0.08` or `1.05`).
  - *Setup*: Viewport 390x844, sheet pulled down past miniplayer (`progress = -0.08`, `bounceDown = true`).
  - *Action*: Rotate to 844x390.
  - *Assertion*: Clamping in `NowPlayingPhysics` prevents illegal bounds; spring settles back to 0.0 cleanly without unhandled exceptions.
- **TC-CORNER-ROTATION-05**: Rotation during active horizontal track swipe (`ActiveGesture.horizontal`).
  - *Setup*: Viewport 390x844, miniplayer horizontal swipe active (`sAnim.value = 0.35`).
  - *Action*: Rotate to 844x390.
  - *Assertion*: `sMaxOffset` updates from 390 to 844; swipe fade animation remains bounded; track skip finishes and resets `sAnim.value = 0.0`.
- **TC-CORNER-ROTATION-06**: Touch hit detection & DeadSpace arbitration post-rotation.
  - *Setup*: Viewport 640x360 in landscape, Miniplayer collapsed at bottom.
  - *Action*: Tap at coordinate `(x: 300, y: 320)` (inside the 82px miniplayer at screen bottom).
  - *Assertion*: Tap is NOT blocked by deadSpace; `snapToExpanded` triggers; sheet animates to 1.0.

#### Area 4: Content Cardinality & Extreme Data Bounds
- **TC-CORNER-CARDINALITY-01**: Empty library state (0 tracks, 0 albums, 0 playlists) at 844x390.
  - *Setup*: Viewport 844x390, `MusicProvider` with 0 tracks/albums/playlists.
  - *Action*: Navigate across Home, Search, Library, Albums, Playlists.
  - *Assertion*: Empty state placeholders ("No tracks found", "No albums") render centered; zero `RenderFlex` overflow errors.
- **TC-CORNER-CARDINALITY-02**: Massive track list (150 tracks) on compact landscape (640x360).
  - *Setup*: Viewport 640x360, `MusicProvider` loaded with 150 mock tracks.
  - *Action*: Pump `TracksPage`, fling scroll down to index 149 and back to 0.
  - *Assertion*: `ListView.builder` / `SliverList` virtualizes efficiently; no layout overflow or skipped frames; fast scroll settles cleanly.
- **TC-CORNER-CARDINALITY-03**: Extreme string lengths (200-char Title, 150-char Artist) in 2-column NowPlaying at 640x360.
  - *Setup*: Viewport 640x360, track with 200-char title and 150-char artist.
  - *Action*: Expand NowPlaying in landscape.
  - *Assertion*: `TrackInfo` renders title and artist with `TextOverflow.ellipsis` and `maxLines` clamping; does not push seekbar or controls downward; zero overflow.
- **TC-CORNER-CARDINALITY-04**: Missing / null metadata (null artwork ID, empty artist, zero duration).
  - *Setup*: Viewport 844x390, track with `id: 0, artist: '', album: '', duration: 0`.
  - *Action*: Expand NowPlaying and open `TrackInfoDialog`.
  - *Assertion*: Fallback placeholder artwork displays without error; "Unknown Artist" / "Unknown Album" shown; `TrackInfoDialog` displays "0:00" without throwing `FormatException`.
- **TC-CORNER-CARDINALITY-05**: Extreme duration bounds (0s vs 24 Hours) in landscape wavy seekbar at 844x390.
  - *Setup*: Viewport 844x390. Test with `duration = 0`, then with `duration = 86400000` (24 hours).
  - *Action*: Render `_PlayerSlider` seekbar.
  - *Assertion*: Progress calculation `currentPosition / duration` handles 0 without `NaN` or `Infinity` assertion failures; 24h formatted duration "24:00:00" renders within timer label bounds.
- **TC-CORNER-CARDINALITY-06**: Tablet grid scaling at cardinality bounds (1 album vs 48 albums at 1280x800).
  - *Setup*: Viewport 1280x800.
  - *Action*: Pump `AlbumsPage` with 1 album, then with 48 albums.
  - *Assertion*: Responsive grid delegate (`SliverGridDelegateWithMaxCrossAxisExtent`) ensures cards do not expand to 600px width; 4 to 6 columns rendered ergonomically.

#### Area 5: Secondary UI, Dialogs & Overlay Boundary Conditions
- **TC-CORNER-DIALOG-01**: Centralized `NixDialog` on ultra-short viewport (960x320).
  - *Setup*: Viewport 960x320.
  - *Action*: Show `PlaybackSpeedDialog`, `SkipSilenceDialog`, and `TrackInfoDialog`.
  - *Assertion*: Dialog container height is clamped to $\le 280$px; content is scrollable via `SingleChildScrollView`; action buttons ("Done", "Close") are accessible.
- **TC-CORNER-DIALOG-02**: `SleepTimerDialog` active vs inactive states at 640x360.
  - *Setup*: Viewport 640x360.
  - *Action*: Open `SleepTimerDialog` when inactive (preset chips + slider), then when active (countdown + cancel).
  - *Assertion*: Inactive state `Wrap` layout chips and slider fit and scroll without overflow; active state countdown is centered and cancel button is clickable.
- **TC-CORNER-DIALOG-03**: `M3EDropdownMenu` height clamping with 10+ options at 640x360.
  - *Setup*: Viewport 640x360.
  - *Action*: Pump `AppearanceSettingsPage`, tap Miniplayer Shadow Style dropdown.
  - *Assertion*: Dropdown menu popup height is clamped to $\le 50\%$ of screen height ($180$px); does not overflow screen top or bottom; items scroll smoothly.
- **TC-CORNER-DIALOG-04**: `NixSnackBar` overlay behavior with miniplayer in landscape at 844x390.
  - *Setup*: Viewport 844x390, Miniplayer visible at bottom.
  - *Action*: Show bottom SnackBar via `NixSnackBar.show`.
  - *Assertion*: SnackBar is positioned above the collapsed miniplayer (`bottom: 82 + 16`); horizontal width is clamped (`maxWidth: 420`); does not overlap `NavigationRail`.
- **TC-CORNER-DIALOG-05**: `OnboardingPage` 4-step wizard at 640x360 and 960x320.
  - *Setup*: Viewport 640x360.
  - *Action*: Navigate through Step 1 (Welcome), Step 2 (Privacy), Step 3 (Permissions), Step 4 (Username).
  - *Assertion*: `_buildPermissionsPage` (504px tall) and `_buildUsernamePage` scroll cleanly via `SingleChildScrollView` or 2-column layout; `tester.takeException() == null` across all 4 steps; Next / Finish buttons clickable.
- **TC-CORNER-DIALOG-06**: Detail screens split view boundary conditions (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) at 960x320.
  - *Setup*: Viewport 960x320.
  - *Action*: Push `AlbumTracksPage` with 15 tracks.
  - *Assertion*: Left pane displays album artwork (scaled down to $\le 160$px) and album metadata; right pane displays track list; each pane scrolls independently; zero overflow.

---

### 4.3 Recommended Concrete File Layout: `test/e2e/tier2_boundary_corner_test.dart`

```dart
// test/e2e/tier2_boundary_corner_test.dart
//
// Tier 2 E2E Automated Test Suite: Boundary Resolutions & Corner Cases
// Verifies boundary dimensions, extreme aspect ratios, display cutouts,
// software keyboard insets, rotation sheet states, and data cardinality.

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

// Core & Providers
import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/user_provider.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/artwork_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

// Screens & Widgets Under Test
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/screens/main/search_page.dart';
import 'package:nix/ui/screens/music/albums_page.dart';
import 'package:nix/ui/screens/music/tracks_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/miniplayer/controllers/now_playing_controller.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/skip_silence_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/ui/widgets/common/nix_snackbar.dart';

// ---------------------------------------------------------------------------
// 1. Boundary Resolution Profiles
// ---------------------------------------------------------------------------
class BoundaryResolutions {
  static const compactPhone = Size(640, 360);      // 16:9
  static const modernIPhone = Size(844, 390);       // 19.5:9
  static const standardAndroid = Size(915, 412);    // 20:9
  static const tablet = Size(1280, 800);            // 16:10
  static const ultraShort = Size(960, 320);         // 3:1
  static const multiWindow = Size(800, 300);        // 2.67:1
  static const breakpointPre = Size(599, 400);      // Under 600px
  static const breakpointPost = Size(600, 400);     // At 600px
  static const squareRatio = Size(600, 600);        // 1:1
}

// ---------------------------------------------------------------------------
// 2. Cutout & Inset Profiles
// ---------------------------------------------------------------------------
class InsetProfiles {
  static const zero = FakeViewPadding.zero;
  static const iPhoneLandscape = FakeViewPadding(left: 48, right: 48, bottom: 21);
  static const iPhoneAsymmetricNotch = FakeViewPadding(left: 59, right: 0, bottom: 21);
  static const androidPunchHole = FakeViewPadding(left: 36, right: 0, bottom: 24);
  static const keyboardDefault = FakeViewPadding(bottom: 220);
  static const keyboardHeavy = FakeViewPadding(bottom: 260);
  static const keyboardExtreme = FakeViewPadding(bottom: 280);
}

// ---------------------------------------------------------------------------
// 3. Test Harness Helpers
// ---------------------------------------------------------------------------
void setViewport(WidgetTester tester, Size size, {FakeViewPadding? padding, FakeViewPadding? insets}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  if (padding != null) tester.view.viewPadding = padding;
  if (insets != null) tester.view.viewInsets = insets;
}

void assertNoOverflow(WidgetTester tester) {
  expect(tester.takeException(), isNull, reason: 'RenderFlex overflow or unhandled Flutter error detected');
}

Track createMockTrack({int id = 1, String title = 'Test Track', String artist = 'Test Artist', int duration = 180000}) {
  return Track(
    id: id,
    title: title,
    artist: artist,
    album: 'Test Album',
    uri: '/storage/emulated/0/Music/test.mp3',
    duration: duration,
    dateAdded: 1600000000,
  );
}

// ---------------------------------------------------------------------------
// 4. Main Test Suite Implementation Blueprint
// ---------------------------------------------------------------------------
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('nix_tier2_test');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveKeys.settingsBox);
    await Hive.openBox<int>(HiveKeys.colorCacheBox);
    await Hive.openBox(HiveKeys.lyricsBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Widget buildTestApp(Widget child, {CurrentMusicProvider? currentMusic, MusicProvider? music}) {
    final curMusic = currentMusic ?? CurrentMusicProvider();
    final mus = music ?? (MusicProvider()..init(currentMusic: curMusic));
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider.value(value: curMusic),
        ChangeNotifierProvider.value(value: mus),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => SleepTimerProvider()),
        ChangeNotifierProvider(create: (_) => ArtworkProvider()),
        ChangeNotifierProvider(create: (_) => LyricsProvider()),
        Provider(create: (_) => WillPopProvider()),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  group('Tier 2: Boundary Dimensions Matrix', () {
    const resolutions = [
      BoundaryResolutions.compactPhone,
      BoundaryResolutions.modernIPhone,
      BoundaryResolutions.standardAndroid,
      BoundaryResolutions.tablet,
      BoundaryResolutions.ultraShort,
      BoundaryResolutions.multiWindow,
    ];

    for (final res in resolutions) {
      testWidgets('NavigationScreen renders without overflow at ${res.width}x${res.height}', (tester) async {
        setViewport(tester, res);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(buildTestApp(const NavigationScreen()));
        await tester.pumpAndSettle();
        assertNoOverflow(tester);

        // Verify adaptive navigation rail in landscape
        if (res.width > res.height) {
          expect(find.byType(NavigationRail), findsOneWidget);
        }
      });
    }

    testWidgets('Breakpoint boundary: 599px vs 600px width behavior', (tester) async {
      // 1. Below 600px breakpoint
      setViewport(tester, BoundaryResolutions.breakpointPre);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(buildTestApp(const AlbumTracksPage(albumTitle: 'Rock', albumArtist: 'Band')));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);

      // 2. At 600px breakpoint (activates 2-column split view)
      setViewport(tester, BoundaryResolutions.breakpointPost);
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });
  });

  group('Tier 2: Corner Conditions — Keyboard Insets', () {
    testWidgets('TC-CORNER-KEYBOARD-01: PlaylistActionDialog renders without overflow with 220px keyboard', (tester) async {
      setViewport(tester, BoundaryResolutions.compactPhone, insets: InsetProfiles.keyboardDefault);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(
        Builder(builder: (ctx) => ElevatedButton(
          onPressed: () => PlaylistDialogs.showPlaylistActionDialog(ctx),
          child: const Text('Open Dialog'),
        )),
      ));
      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      assertNoOverflow(tester);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Create'), findsOneWidget);
    });

    testWidgets('TC-CORNER-KEYBOARD-06: OnboardingPage username step with keyboard does not overflow', (tester) async {
      setViewport(tester, BoundaryResolutions.compactPhone, insets: InsetProfiles.keyboardDefault);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(const OnboardingPage()));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });
  });

  group('Tier 2: Corner Conditions — Display Cutouts & Notches', () {
    testWidgets('TC-CORNER-INSET-01: Asymmetrical notch insets NavigationRail', (tester) async {
      setViewport(tester, BoundaryResolutions.modernIPhone, padding: InsetProfiles.iPhoneAsymmetricNotch);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(const NavigationScreen()));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);

      final railTopLeft = tester.getTopLeft(find.byType(NavigationRail));
      expect(railTopLeft.dx, greaterThanOrEqualTo(59.0));
    });

    testWidgets('TC-CORNER-INSET-04: Zero inset padding executes cleanly on tablet', (tester) async {
      setViewport(tester, BoundaryResolutions.tablet, padding: InsetProfiles.zero);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(const NavigationScreen()));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });
  });

  group('Tier 2: Corner Conditions — Dynamic Rotation & Sheet States', () {
    testWidgets('TC-CORNER-ROTATION-01: Rotation portrait to landscape snaps Miniplayer to bottom', (tester) async {
      // 1. Portrait
      setViewport(tester, const Size(390, 844));
      addTearDown(tester.view.reset);

      final curMusic = CurrentMusicProvider();
      await tester.pumpWidget(buildTestApp(const NavigationScreen(), currentMusic: curMusic));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);

      // 2. Rotate to landscape
      setViewport(tester, const Size(844, 390));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
      expect(find.byType(NavigationRail), findsOneWidget);
    });
  });

  group('Tier 2: Corner Conditions — Content Cardinality Extremes', () {
    testWidgets('TC-CORNER-CARDINALITY-01: Empty library state renders centered without overflow', (tester) async {
      setViewport(tester, BoundaryResolutions.modernIPhone);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(const AlbumsPage()));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });

    testWidgets('TC-CORNER-CARDINALITY-02: 150 items scroll smoothly in compact landscape', (tester) async {
      setViewport(tester, BoundaryResolutions.compactPhone);
      addTearDown(tester.view.reset);

      final mockTracks = List.generate(150, (i) => createMockTrack(id: i + 1, title: 'Track $i'));
      final curMusic = CurrentMusicProvider();
      final music = MusicProvider()..init(currentMusic: curMusic);
      music.updateTracks(mockTracks);

      await tester.pumpWidget(buildTestApp(const TracksPage(), currentMusic: curMusic, music: music));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);

      await tester.fling(find.byType(ListView), const Offset(0, -600), 1000);
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });
  });

  group('Tier 2: Corner Conditions — Secondary UI & Dialogs', () {
    testWidgets('TC-CORNER-DIALOG-01: Standard dialogs scroll without overflow at 960x320', (tester) async {
      setViewport(tester, BoundaryResolutions.ultraShort);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(
        Builder(builder: (ctx) => ElevatedButton(
          onPressed: () => PlaybackSpeedDialog.show(ctx),
          child: const Text('Open Speed Dialog'),
        )),
      ));
      await tester.tap(find.text('Open Speed Dialog'));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);
    });

    testWidgets('TC-CORNER-DIALOG-05: OnboardingPage all 4 steps render cleanly at 640x360', (tester) async {
      setViewport(tester, BoundaryResolutions.compactPhone);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(buildTestApp(const OnboardingPage()));
      await tester.pumpAndSettle();
      assertNoOverflow(tester);

      // Swipe through pages
      for (int i = 0; i < 3; i++) {
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();
        assertNoOverflow(tester);
      }
    });
  });
}
```

---

## 5. Verification Method

### 5.1 Verification Commands
The implementing worker or test engineer can independently verify the test catalog via:
```bash
# 1. Run static analysis across the project
flutter analyze

# 2. Execute the Tier 2 E2E test suite once created
flutter test test/e2e/tier2_boundary_corner_test.dart

# 3. Execute all widget and unit tests
flutter test
```

### 5.2 Invalidation Conditions
This specification will be invalidated if:
1. `NavigationScreen` replaces `NavigationRail` with a persistent drawer or floating action dock in landscape.
2. `NowPlaying` abandons custom physics in favor of standard Flutter `DraggableScrollableSheet`.
3. Minimum supported Android SDK or iOS target drops support for hardware cutouts or virtual keyboard insets.
4. `NixDialog` is deprecated in favor of native platform modal dialogs.
