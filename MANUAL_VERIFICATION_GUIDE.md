# Nix Music — Responsive Landscape Manual Verification Guide

**Document ID**: FEAT-13-MAN-VERIFY  
**Author**: Milestone 5 Quality & Verification Team  
**Target Version**: Production Release (Milestone 5)  
**Target Scope**: Comprehensive verification of responsive landscape layouts, gestures, spring physics, sheet mechanics, and modal overlays on physical devices and emulators.

---

## 1. Executive Summary & Purpose

This guide provides a standardized, repeatable, step-by-step verification protocol for QA engineers, developers, and release auditors to validate the responsive landscape orientation adaptation of the Nix music player.

The core quality objectives validated by this guide are:
1. **Zero Layout Regressions**: Complete elimination of `RenderFlex` overflow stripes (yellow/black warning bands), element clipping, or illegible text across all main screens, detail pages, and modal overlays in landscape mode.
2. **Gesture & Physics Preservation**: 100% preservation of all existing gestures (vertical sheet dragging, bouncing spring physics, horizontal track swiping, and velocity tracking) in the Miniplayer and NowPlaying sheets across both portrait and landscape orientations.
3. **Ergonomic Adaptive Layouts**: Seamless transition between a bottom `NavigationBar` (in portrait) and a leading `NavigationRail` (in landscape), alongside 2-column split layouts for NowPlaying and detail screens (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`).
4. **Resilient Boundary Handling**: Flawless visual and interactive stability under extreme aspect ratios (from 4:1 panoramic displays to square foldables), software virtual keyboard insets (220px to 280px), large accessibility font scaling (1.5x to 2.0x), and live dynamic rotation.

---

## 2. Target Hardware & Emulator Profiles Matrix

Testing must be conducted across the following representative device tiers:

| Tier | Device Form Factor | Representative Models | Resolution / Aspect Ratio | Orientation Modes |
|------|-------------------|----------------------|---------------------------|-------------------|
| **Tier A** | Compact Phone | Google Pixel 4a/5, iPhone SE, Galaxy A14 | 640x360, 1280x720 (16:9) | Portrait & Landscape |
| **Tier B** | Modern Flagship Phone | Google Pixel 8/9, iPhone 14/15/16 Pro, Galaxy S23/S24 | 844x390 (19.5:9), 915x412 (20:9) | Portrait & Landscape (Left/Right) |
| **Tier C** | Foldable Device | Galaxy Z Fold 5/6, Google Pixel Fold, OnePlus Open | Outer: 2316x904 (21:9)<br>Inner: 1840x1400 / 2156x1916 (1.3:1) | Folded Portrait / Unfolded Split |
| **Tier D** | Tablet / Desktop | Pixel Tablet (11"), iPad Pro (11"/12.9"), Galaxy Tab S9 | 1280x800 (16:10), 2560x1600, 2560x1080 (21:9) | Landscape Primary |
| **Tier E** | Automotive / Embedded | Android Automotive Head Unit, Panoramic Car Display | 1024x600, 800x480 (5:3), 1920x480 (4:1) | Landscape Fixed |

### 2.1 Emulator Creation Commands

To set up standard testing emulators using the Android SDK `avdmanager`:

```bash
# Modern Android Phone (Pixel 7 / Android 14)
avdmanager create avd -n Nix_Pixel_7 -k "system-images;android-34;google_apis;x86_64" -d "pixel_7"

# 10" Tablet (Landscape)
avdmanager create avd -n Nix_Tablet_10 -k "system-images;android-34;google_apis;x86_64" -d "Nexus 10"

# Automotive Head Unit (1024x600 Landscape)
avdmanager create avd -n Nix_Auto_1024x600 -k "system-images;android-34;google_apis;x86_64" -d "7in WSVGA (Tablet)"

# Launch emulator with GPU acceleration
emulator -avd Nix_Pixel_7 -gpu host -no-snapshot-load
```

---

## 3. Pre-Test Environment Setup

### 3.1 Build & Installation
```bash
# 1. Verify static analysis passes cleanly
flutter analyze

# 2. Build and launch debug or profile mode on target device
flutter run --profile
```

### 3.2 Developer Options on Physical Test Devices
1. Navigate to **Android Settings > Developer Options**:
   - Enable **Show layout bounds** (to visually verify margin/padding clearances and clipping boundaries).
   - Enable **Pointer location** (to verify exact touch coordinate tracking and deadspace elimination).
   - Enable **Profile HWUI rendering** (set to "On screen as bars" to inspect frame drops and jank during rotation).
2. Set **Auto-rotate** to **ON** in the quick settings shade.

### 3.3 Test Data Seeding
Before commencing tests, verify the test device contains:
- At least 20 music tracks across at least 4 distinct albums and 3 artists.
- At least 1 track with synced lyrics (.lrc or online match) and 1 without lyrics.
- At least 2 custom playlists (one with 10+ tracks for reordering verification).

---

## 4. Interactive Verification Test Suites

---

### Suite 1: NavigationRail & Navigation Shell

#### TC-MAN-NAV-01: Adaptive Navigation Docking
- **Initial State**: App is launched in Portrait mode. Bottom `NavigationBar` is visible.
- **Action**: Rotate device 90° clockwise into Landscape.
- **Expected Result**:
  - Bottom `NavigationBar` smoothly disappears.
  - Leading `NavigationRail` docks cleanly against the left edge with a width of 80px.
  - 4 destination tabs ("Home", "Search", "Library", "Settings") are vertically arranged with labels visible (`labelType: NavigationRailLabelType.all`).
  - Active tab indicator (pill) highlights the current selection with proper Material 3 contrast.
  - Zero `RenderFlex` overflow errors.

#### TC-MAN-NAV-02: Display Cutout & Notch Clearance
- **Initial State**: Landscape orientation with device notch/camera punch-hole on the left edge.
- **Action**: Inspect the `NavigationRail` docking position. Rotate device 180° so notch is on the right.
- **Expected Result**:
  - When notch is on the left, `NavigationRail` incorporates `viewPadding.left`, ensuring icons and touch targets are not obscured by the physical cutout.
  - When notch is on the right, content in the main pane clears the right-hand cutout via `SafeArea`.

#### TC-MAN-NAV-03: Tab State & Sub-Navigator Persistence
- **Initial State**: In Landscape mode, select **Library** tab.
- **Action**:
  1. Navigate to **Albums** > Tap "Album 1" to open `AlbumTracksPage`.
  2. Tap **Home** tab on `NavigationRail`.
  3. Tap **Library** tab again on `NavigationRail`.
- **Expected Result**:
  - The sub-navigator on the Library tab retains its deep stack: `AlbumTracksPage` is still visible.
  - The app did not reset to the root of the Library tab.

#### TC-MAN-NAV-04: System Back Gesture Arbitration
- **Initial State**: On `AlbumTracksPage` (nested in Library tab) in Landscape mode.
- **Action**: Perform system back gesture (swipe from edge or tap Android back button).
- **Expected Result**:
  - PopScope catches the back gesture and pops `AlbumTracksPage`, returning to `AlbumsPage`.
  - Back gesture does NOT exit the application or switch tabs unexpectedly.

---

### Suite 2: Miniplayer Docking & 2-Column Expanded NowPlaying

#### TC-MAN-PLAY-01: Miniplayer Flush Bottom Docking
- **Initial State**: Play a music track in Portrait. Rotate device to Landscape.
- **Action**: Observe the Miniplayer container position at the bottom of the screen.
- **Expected Result**:
  - Miniplayer sits completely flush against the bottom screen edge (`navBarHeight = 0.0`).
  - There is NO empty 80px black void or gap beneath the Miniplayer.
  - Left edge of the Miniplayer clears the `NavigationRail` cleanly (`navRailWidth = 80.0`).

#### TC-MAN-PLAY-02: Miniplayer Horizontal Track Swiping
- **Initial State**: Miniplayer collapsed in Landscape with a multi-track queue playing.
- **Action**:
  1. Swipe horizontally from right to left across the Miniplayer.
  2. Swipe horizontally from left to right across the Miniplayer.
- **Expected Result**:
  - Right-to-left swipe triggers next track with smooth edge fade and parallax.
  - Left-to-right swipe triggers previous track.
  - The Miniplayer does NOT accidentally expand vertically into NowPlaying.

#### TC-MAN-PLAY-03: Miniplayer Touch Deadspace Verification
- **Initial State**: Collapsed Miniplayer in Landscape mode.
- **Action**: Tap directly along the bottom 20 pixels of the Miniplayer container (or tap the Play/Pause button).
- **Expected Result**:
  - Touch immediately registers without delay or deadzones.
  - Play/Pause state toggles instantly, confirming `NowPlayingPhysics.getDeadSpace` reserved 0px deadzone.

#### TC-MAN-PLAY-04: Expanded NowPlaying 2-Column Responsive Split
- **Initial State**: Miniplayer collapsed in Landscape mode.
- **Action**: Tap the Miniplayer container or drag it upward to expand.
- **Expected Result**:
  - NowPlaying expands smoothly with `NixCurves.bouncing` spring physics.
  - The expanded layout renders in an adaptive 2-column split:
    - **Left Column (44% width)**: Album artwork centered (proportional bounding), CD disc rotation effect (if enabled in settings), sleep timer chip.
    - **Right Column (56% width)**:
      - TopBar: Downward collapse arrow, "Playing from" header, and playlist title.
      - TrackInfo: Track title (single line with ellipsis) and artist name. Long-pressing title copies to clipboard with haptic feedback.
      - M3E Wavy Seekbar: Scrubbing thumb, current timestamp, total duration.
      - PlayerControls: Previous button, bouncing animated Play/Pause button (56x56 FAB), Next button.
      - Action Row: M3EToggleButtonGroup (Shuffle toggle, Favorite heart, Repeat toggle).
  - All controls are fully legible, non-overlapping, and completely free of `RenderFlex` overflows.

#### TC-MAN-PLAY-05: Queue View Slide-Up in Landscape
- **Initial State**: NowPlaying expanded in Landscape mode.
- **Action**:
  1. Tap the Queue icon (playlist lines icon) in the bottom-right or drag upward from the bottom.
  2. Scroll through the queue.
  3. Drag a track handle to reorder.
  4. Tap the close button or swipe downward to dismiss the Queue.
- **Expected Result**:
  - Queue view slides up smoothly over the expanded player.
  - Track reordering provides immediate visual feedback.
  - Dismissing the queue returns to the 2-column NowPlaying view without glitching.

---

### Suite 3: Detail Screen 2-Column Split Views (Albums, Artists, Playlists)

#### TC-MAN-DET-01: Breakpoint Layout Transition
- **Initial State**: Open `AlbumTracksPage` in Portrait (<600px width). Standard single-column layout is active.
- **Action**: Rotate device into Landscape (>=600px width).
- **Expected Result**:
  - Layout transitions instantly into an adaptive 2-column split:
    - **Left Pane (fixed 260px–320px)**: Back button, album title, artist, track count, CD cover artwork, and Play/Shuffle action buttons.
    - **Right Pane (Expanded)**: Vertical list of `M3ETrackTile`s with index numbers, track titles, and durations.
  - Vertical divider cleanly separates the two panes.

#### TC-MAN-DET-02: Independent Column Scrolling
- **Initial State**: `AlbumTracksPage` or `ArtistTracksPage` with 25+ tracks open in Landscape.
- **Action**: Scroll the right-hand track list vigorously up and down.
- **Expected Result**:
  - The right column scrolls smoothly and independently with `BouncingScrollPhysics`.
  - The left column remains anchored in place; header and album cover do not scroll offscreen.
  - When the bottom of the list is reached, `NixBottomSpacer` ensures the final track tile is completely clear of the docked Miniplayer.

#### TC-MAN-DET-03: Interactive CD Cover Toggle
- **Initial State**: On `AlbumTracksPage` in Landscape with "CD Artwork Style" enabled in Settings.
- **Action**:
  1. Observe the CD cover initial state.
  2. Tap the CD cover widget.
  3. Tap the CD cover widget again.
- **Expected Result**:
  - Tap toggles the CD sleeve between half-open and closed states with smooth transition.
  - No ticker memory leaks or crash occurs when navigating back while the CD is mid-animation.

#### TC-MAN-DET-04: Playlist Track Reordering & Deletion
- **Initial State**: Open `PlaylistViewPage` in Landscape mode.
- **Action**:
  1. Long-press the drag handle of track #5 and drag it to position #1.
  2. Swipe track #2 horizontally from right to left.
- **Expected Result**:
  - Track #5 moves to position #1 with smooth reordering physics and persists to Hive storage.
  - Swiping reveals red delete background with trash icon; releasing removes the track cleanly from the playlist.
  - Zero layout jumping or overflow during reordering.

---

### Suite 4: Responsive Grids & Sorting Menus

#### TC-MAN-GRID-01: Responsive Grid Column Scaling
- **Initial State**: Open **Library > Albums** in Portrait (displays 2 columns).
- **Action**: Rotate device to Landscape on a phone, then inspect on a tablet (or resize window).
- **Expected Result**:
  - Phone Landscape (844px–915px width): Grid automatically scales to 4 columns.
  - Tablet Landscape (1280px–2560px width): Grid scales smoothly to 6–10 columns via `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200)`.
  - Album cards preserve 1:1 square aspect ratio; text titles truncate neatly without overflowing card bounds.

#### TC-MAN-GRID-02: Sorting Menu Placement
- **Initial State**: On `AlbumsPage` or `ArtistsPage` in Landscape.
- **Action**: Tap the Sort icon button in the header.
- **Expected Result**:
  - The sorting menu opens cleanly below the anchor button without clipping off the top or bottom of the landscape screen.
  - Selecting "Sort by Date Added", "Sort by Title", or "Sort by Artist" immediately reorders the grid with fluid animation.

---

### Suite 5: Centralized Dialogs, Virtual Keyboards & Lyrics

#### TC-MAN-DLG-01: Dialog Height Clamping & Keyboard Insets
- **Initial State**: In Landscape mode, navigate to **Playlists** tab.
- **Action**:
  1. Tap "Create Playlist" (+ icon).
  2. Observe `NixDialog` appearance.
  3. Tap the "Playlist Name" text field to summon the software keyboard.
- **Expected Result**:
  - The software keyboard appears, consuming 200px–260px of vertical space.
  - `NixDialog` smoothly animates upward via `AnimatedPadding(padding: mediaQuery.viewInsets)`.
  - Artwork scales down responsively (from 68px to 36px–48px).
  - The dialog's `SingleChildScrollView` allows the user to scroll through the dialog body even with only 100px of remaining viewport height.
  - "Cancel" and "Create" buttons remain completely accessible and clickable.

#### TC-MAN-DLG-02: Dropdown Menu Clamping Under Constrained Heights
- **Initial State**: In Landscape mode, navigate to **Settings > Appearance**.
- **Action**: Tap the "Miniplayer Shadow Style" dropdown menu (`M3EDropdownMenu`).
- **Expected Result**:
  - The dropdown opens with its height clamped to `(screenHeight * 0.42).clamp(160.0, 350.0)`.
  - The dropdown list does not extend past the bottom edge of the screen and scrolls smoothly.

#### TC-MAN-DLG-03: NixSnackBar Positioning & Dismissal
- **Initial State**: Landscape mode with Miniplayer docked.
- **Action**:
  1. Long-press a track title to trigger "Title copied to clipboard" SnackBar.
  2. Observe floating SnackBar position.
  3. Swipe down on the SnackBar to dismiss.
- **Expected Result**:
  - SnackBar floats neatly above the Miniplayer (`bottom: padding.bottom + 84`).
  - SnackBar clears the `NavigationRail` on the left.
  - Swipe down dismisses the SnackBar immediately.

#### TC-MAN-DLG-04: Real-Time Synced Lyrics in Landscape
- **Initial State**: NowPlaying expanded in Landscape mode playing a track with synced lyrics.
- **Action**:
  1. Tap the Lyrics icon button or toggle lyrics.
  2. Let the track play through several vocal lines.
  3. Manually scroll the lyrics list up and down.
  4. Wait 5 seconds without touching the screen.
- **Expected Result**:
  - Current lyrics line is highlighted in primary color and bold text.
  - Active line auto-scrolls smoothly to keep the vocal position centered.
  - Manual scrolling pauses auto-scroll; after 5 seconds of inactivity, auto-scroll gracefully resumes.

---

### Suite 6: Live Dynamic Rotation & Physics Continuity

#### TC-MAN-ROT-01: 90° Live Rotation During Active Playback
- **Initial State**: Portrait mode, music actively playing, Miniplayer docked.
- **Action**:
  1. Continuously rotate phone 90° clockwise to Landscape.
  2. Rotate 90° counter-clockwise back to Portrait.
  3. Perform 5 consecutive rotation cycles in rapid succession.
- **Expected Result**:
  - Audio playback continues without stutter, buffer dropouts, or audio glitches.
  - UI smoothly shifts between `NavigationBar` and `NavigationRail` without layout jank.
  - Zero crashes, zero unhandled exceptions.

#### TC-MAN-ROT-02: Rotation Mid-Sheet-Drag (Gesture Resynchronization)
- **Initial State**: Portrait mode.
- **Action**:
  1. Touch the Miniplayer and drag upward until the sheet is halfway expanded (50% progress).
  2. **Hold finger firmly on the glass** without releasing.
  3. Rotate the device 90° into Landscape.
  4. Release finger.
- **Expected Result**:
  - `NowPlayingController.updateDimensions` resynchronizes sheet offset proportionally to the new screen height.
  - The sheet does NOT violently jerk, flash, or jump offscreen.
  - Upon release, the sheet snaps cleanly to either Miniplayer or 2-column NowPlaying based on standard distance thresholds.

#### TC-MAN-ROT-03: Velocity Tracker Flush Across Orientations
- **Initial State**: Portrait mode.
- **Action**:
  1. Fling the Miniplayer upward with high speed and immediately rotate the phone to Landscape within 100ms.
- **Expected Result**:
  - Cross-orientation pointer delta is discarded; the sheet smoothly settles into 2-column Expanded mode without overshooting.

---

## 5. Accessibility & Extreme Boundary Testing

### 5.1 Dynamic Accessibility Text Scaling (1.5x and 2.0x)
1. Go to **Device Settings > Accessibility > Display size and text > Font size**:
   - Set Font Size to **Largest (1.5x to 2.0x)**.
2. Open Nix in Landscape mode and verify:
   - `NavigationRail` labels ("Home", "Search", "Library", "Settings") remain legible without vertical overflow.
   - NowPlaying 2-column layout: track title and artist truncate with ellipsis and do not push playback controls offscreen.
   - All buttons maintain minimum touch targets of 48x48dp.

### 5.2 Multi-Window / Split-Screen Mode
1. On an Android phone or tablet, open Nix in split-screen mode alongside another application (e.g. Chrome or Notes).
2. Drag the multi-window divider to test:
   - **50/50 Split**: Verify breakpoint handling (switches to compact layout if width < 600px).
   - **30/70 Split**: Verify layout adjusts dynamically without clipping.

---

## 6. QA Sign-Off & Acceptance Checklist

Every release build must achieve 100% checkmarks prior to production milestone signing:

| Requirement Area | Verification Criterion | Status | Sign-off / Notes |
|------------------|------------------------|:------:|------------------|
| **Navigation Shell** | `NavigationRail` docks cleanly (width 80px) on landscape with 4 destinations | [ ] | PASS / FAIL |
| **Inset Propagation** | Insets propagate: `navBarHeight = 0.0` in landscape, `80.0` in portrait | [ ] | PASS / FAIL |
| **Miniplayer Docking** | Miniplayer sits flush at bottom edge in landscape with 0px void | [ ] | PASS / FAIL |
| **Touch Deadspace** | Bottom 20px of Miniplayer in landscape responds immediately to touch | [ ] | PASS / FAIL |
| **Miniplayer Gestures** | Horizontal swipe skips tracks; vertical drag expands sheet | [ ] | PASS / FAIL |
| **NowPlaying Split** | 2-column split (Artwork left, Controls right) renders with zero overflow | [ ] | PASS / FAIL |
| **Detail Split Views** | `AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage` adapt at >=600px | [ ] | PASS / FAIL |
| **Independent Scrolling** | Detail page tracklists scroll independently while headers stay anchored | [ ] | PASS / FAIL |
| **Playlist Reordering** | Drag-to-reorder in landscape operates smoothly and persists to Hive | [ ] | PASS / FAIL |
| **Responsive Grids** | `AlbumsPage` and `ArtistsPage` scale from 2 to 4–8 columns | [ ] | PASS / FAIL |
| **Dialogs & Keyboard** | `NixDialog` shifts up and scrolls under 220px–260px virtual keyboard in landscape | [ ] | PASS / FAIL |
| **Dropdown Menus** | `M3EDropdownMenu` maxHeight is clamped and never exceeds viewport | [ ] | PASS / FAIL |
| **NixSnackBar** | Floating SnackBar clears NavigationRail and Miniplayer | [ ] | PASS / FAIL |
| **Rotation Physics** | Rotation mid-drag resynchronizes offset without visual stutter or jumping | [ ] | PASS / FAIL |
| **Text Scaling** | Zero `RenderFlex` overflow errors under accessibility fontScale 1.5x / 2.0x | [ ] | PASS / FAIL |
| **Static Analysis** | `flutter analyze` reports 0 issues, 0 warnings across the entire repository | [ ] | PASS / FAIL |

---

## 7. Static Analysis & Diagnostics Protocol

### 7.1 Static Code Analysis Verification
```bash
# Execute repo-wide static analysis
flutter analyze

# Expected output:
# Analyzing nix...
# No issues found!
```

### 7.2 Inspecting Flutter DevTools Layout Tree
1. Start application with `flutter run --profile` or `flutter run`.
2. Open Flutter DevTools in your browser.
3. Select the **Flutter Inspector** tab:
   - Check **Highlight Repaints** to observe smooth repaint boundaries during rotation.
   - Check **Show Guidelines** to verify padding, margins, and constraints of the `NavigationRail` and 2-column split views.

### 7.3 Android Logcat Filtering
To capture any runtime assertions or Flutter framework layout warnings on connected devices:
```bash
adb logcat -s flutter:V AndroidRuntime:E | grep -E "(RenderFlex|overflow|Exception|Error)"
```
Verify that **zero** log entries contain `A RenderFlex overflowed by ... pixels`.

---
*End of Manual Verification Guide.*
