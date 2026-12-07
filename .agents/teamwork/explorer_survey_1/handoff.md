# Landscape Orientation Architecture Survey: Navigation & Main Screens

## 1. Observation

### 1.1 Orientation Configuration and Platform Manifests
Direct search across Flutter source code and native manifests revealed no orientation locks:
- `grep_search(Query: "setPreferredOrientations", SearchPath: "lib")`: No results found.
- `android/app/src/main/AndroidManifest.xml:22`:
  ```xml
  android:configChanges="orientation|keyboardHidden|keyboard|screenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
  ```
  No `android:screenOrientation="portrait"` is specified.
- `ios/Runner/Info.plist:56-68`:
  ```xml
  <key>UISupportedInterfaceOrientations</key>
  <array>
      <string>UIInterfaceOrientationPortrait</string>
      <string>UIInterfaceOrientationLandscapeLeft</string>
      <string>UIInterfaceOrientationLandscapeRight</string>
  </array>
  ```
Orientation switching is permitted by both native platforms and the Flutter framework; however, current widget layouts assume portrait geometry.

### 1.2 Navigation Structure and Host Screen Architecture
In `lib/ui/screens/navigation_screen.dart` and `lib/ui/screens/controllers/navigation_controller.dart`:
- `NavigationScreen` hosts four main destinations via `IndexedStack` (lines 125–149):
  1. `HomePage` (`lib/ui/screens/main/home_page.dart`)
  2. `SearchPage` (`lib/ui/screens/main/search_page.dart`)
  3. `LibraryPage` (`lib/ui/screens/main/library_page.dart`)
  4. `SettingsPage` (`lib/ui/screens/settings/settings_page.dart`)
- Each destination tab has its own independent `Navigator` managed by `GlobalKey<NavigatorState>` in `_controller.buildTabNavigator` (controller lines 16–21, 113–134).
- Navigation is rendered via a bottom `NavigationBar` aligned `Alignment.bottomCenter` (lines 153–203):
  ```dart
  NavigationBar(
    backgroundColor: Theme.of(context).colorScheme.surface,
    selectedIndex: _controller.selectedIndex,
    onDestinationSelected: _controller.setSelectedIndex,
    destinations: _navDestinations,
  )
  ```
- Content height reduction is hardcoded to portrait bottom bar dimensions (lines 95–103):
  ```dart
  height: MediaQuery.of(context).size.height -
      (1 - (_controller.animation.value).clamp(0.0, 1.0)) *
          (80.0 + (bottom ?? 0)),
  ```
- Sub-screens pushed by tabs:
  - From `HomePage`: `TracksPage` (All Tracks, Recently Listened), `AlbumsPage`, `AlbumTracksPage`.
  - From `SearchPage`: `ArtistTracksPage`, `PlaylistViewPage`, `AlbumTracksPage`.
  - From `LibraryPage`: `PlaylistsPage`, `ArtistsPage`, `AlbumsPage`, `TracksPage` (All Tracks, Favorites, Recently Played, Top Listened), `StatsPage`, `SettingsPage`.
  - From `SettingsPage`: `AppearanceSettingsPage`, `PlaybackSettingsPage`, `GesturesSettingsPage`, `LibrarySettingsPage`, `AboutPage`.
  - From `AlbumsPage`: `AlbumTracksPage`.
  - From `ArtistsPage`: `ArtistTracksPage`.
  - From `PlaylistsPage`: `PlaylistViewPage`.

### 1.3 Miniplayer and NowPlaying Coupling with Bottom Bar
- In `lib/ui/miniplayer/now_playing.dart:240-252`, `NowPlaying` is stacked on top of the tab content and bottom navigation bar:
  ```dart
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
  )
  ```
- In `lib/ui/miniplayer/controllers/now_playing_controller.dart:89–93`, `NowPlayingPhysics.calculateAnimationData` has a hardcoded `-80` constant representing the portrait bottom `NavigationBar` height:
  ```dart
  final double bottomOffset =
      (-80 * inverseClampedProgressValue +
          progressValue.clamp(-1, 0) * -200) -
      (bottomInset * inverseClampedProgressValue);
  ```
- In `lib/ui/miniplayer/controllers/now_playing_controller.dart:365–385` (`updateDimensions`), `offset` and `prevOffset` are initialized only on `firstLoad`:
  ```dart
  if (firstLoad) {
    if (_sheetAnimation.value < 0.0) {
      _sheetAnimation.value = 0.0;
    }
    offset = _sheetAnimation.value * maxOffset;
    prevOffset = offset;
  }
  ```
  When screen height rotates between portrait and landscape, `offset` is not recalibrated proportional to the new `maxOffset`, causing gesture jumps if orientation changes while expanded or mid-drag.

### 1.4 Main Screen Layouts and Overflow Vulnerabilities
- **`AlbumsPage` (`lib/ui/screens/music/albums_page.dart:111–117`)**:
  ```dart
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: 2,
    childAspectRatio: 0.75,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
  ),
  ```
  `crossAxisCount: 2` is hardcoded. On widescreen/landscape (width 800–900+), tiles stretch to >400px wide, creating massive cards with poor space utilization.
- **`NixPageHeader` (`lib/ui/widgets/common/nix_page_header.dart:38–41`)**:
  Artwork container has fixed `width: 300, height: 300` within a vertical `Column`. In `AlbumTracksPage`, `ArtistTracksPage`, and `PlaylistViewPage`, this 300px header occupies almost the entire vertical height of a landscape device (standard phone landscape height is 360–400px), requiring the user to scroll past a full screen of header to see any tracks.
- **`OnboardingPage` (`lib/ui/screens/onboarding_page.dart`)**:
  `_buildPermissionsPage` (lines 181–345) and `_buildUsernamePage` (lines 347–401) place fixed icons (size 80), `M3ESegmentedColumn`, and action buttons in a vertical `Column` without a `SingleChildScrollView`.
  In landscape orientation (available height 360–390px), total vertical content in `_buildPermissionsPage` exceeds 400px, causing a guaranteed RenderFlex overflow. When the software keyboard activates on `_buildUsernamePage`, available height drops under 200px, triggering acute overflow.
- **`NixDialog` (`lib/ui/widgets/dialogs/nix_dialog.dart:77–155`)**:
  Already implements `constraints: const BoxConstraints(maxWidth: 400)` and wraps content in `Flexible(child: SingleChildScrollView(child: Column(...)))`. All dialogs (`PlaybackSpeedDialog`, `SkipSilenceDialog`, `SleepTimerDialog`, `TrackInfoDialog`, `PlaylistDialogs`) safely adapt to short landscape viewports without overflowing.
- **`NixBottomSpacer` (`lib/ui/widgets/common/nix_bottom_spacer.dart:83–88`)**:
  Calculates bottom spacing as `(showMiniPlayer ? 82.0 + 25.0 : 10.0) + viewInsets + 12.0 + extraPadding`. In portrait, this clears the MiniPlayer floating above the bottom bar. In landscape with a side rail, this remains valid to ensure content clears the MiniPlayer if docked at the bottom of the content area.

---

## 2. Logic Chain

1. **Orientation Freedom**: Native manifests (`AndroidManifest.xml` and `Info.plist`) allow portrait and landscape rotations, and no Dart code restricts orientation. The app can freely rotate on device, so all layout breakage observed is purely due to UI code assuming portrait constraints.
2. **Vertical Space Scarcity in Landscape**: A typical phone in landscape has dimensions ~800–900px wide by 360–412px tall. A 80px bottom `NavigationBar` plus a 82px `MiniPlayer` consumes ~200px (over 50%) of the vertical screen height, leaving under 160px for content.
3. **Adaptive Navigation Rail Rationale**: Moving navigation destinations to a side `NavigationRail` in landscape reclaims the 80px vertical space and utilizes the abundant horizontal screen width (width > 600px).
4. **MiniPlayer Offset Decoupling**: Because `NowPlayingPhysics.calculateAnimationData` hardcodes `-80` for bottom navigation bar height, removing the bottom navigation bar in landscape would leave an 80px empty gap under the collapsed miniplayer. Therefore, the bottom navigation bar height must become a dynamic parameter (`navBarHeight = isLandscape ? 0.0 : 80.0`).
5. **Two-Column / Split Detail Layouts**: Detail pages (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) feature a 300px header. In a 360–400px landscape viewport, vertical stacking forces the track list completely off-screen. Placing the header / artwork / action row in a left column (~320px) and the track list in an expanded right column creates an optimal, ergonomic landscape experience.
6. **Responsive Grids**: In `AlbumsPage`, replacing fixed `crossAxisCount: 2` with `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 180..200)` automatically scales column count from 2 in portrait to 4–5 in landscape without manual orientation checking.
7. **Overflow Elimination**: In `OnboardingPage`, wrapping page bodies in `SingleChildScrollView` ensures that when landscape mode or on-screen keyboards reduce vertical height, content scrolls rather than throwing RenderFlex overflow exceptions.

---

## 3. Feature Inventory

| ID | Feature Name | Description | Files Involved | Dependencies |
|:---|:---|:---|:---|:---|
| **FEAT-01** | **Adaptive Navigation Shell** | Replaces bottom `NavigationBar` with side `NavigationRail` when in landscape mode (`width > height` or `width >= 600`). Preserves tab navigators, back navigation, and state. | `lib/ui/screens/navigation_screen.dart`<br>`lib/ui/screens/controllers/navigation_controller.dart` | Flutter M3 NavigationRail, `WillPopProvider` |
| **FEAT-02** | **MiniPlayer Landscape Inset Adaptation** | Dynamically supplies navigation bar height (`80.0` portrait, `0.0` landscape) to `NowPlaying` and `NowPlayingPhysics` so MiniPlayer docks flush with bottom in landscape. Proportionally recalibrates sheet offsets on rotation. | `lib/ui/miniplayer/now_playing.dart`<br>`lib/ui/miniplayer/controllers/now_playing_controller.dart` | `CurrentMusicProvider`, `SettingsProvider` |
| **FEAT-03** | **Split View for Album & Playlist Details** | Adapts `AlbumTracksPage`, `ArtistTracksPage`, and `PlaylistViewPage` to render a 2-column split layout in landscape (Header/Artwork left, Track List right). | `lib/ui/screens/music/albums_page.dart`<br>`lib/ui/screens/music/artists_page.dart`<br>`lib/ui/screens/music/playlist_view_page.dart`<br>`lib/ui/widgets/common/nix_page_header.dart` | `MusicProvider`, `M3ETrackTile`, `NixArtwork` |
| **FEAT-04** | **Adaptive Grids & Content Max Widths** | Updates `AlbumsPage` and `ArtistsPage` grids to use max cross-axis extents or dynamic column counts. Wraps wide single-column lists (`LibraryPage`, `SettingsPage`, `SearchPage`) in `ConstrainedBox(maxWidth: ...)` with centering. | `lib/ui/screens/music/albums_page.dart`<br>`lib/ui/screens/music/artists_page.dart`<br>`lib/ui/screens/main/library_page.dart`<br>`lib/ui/screens/settings/settings_page.dart`<br>`lib/ui/screens/main/search_page.dart` | Flutter LayoutBuilder, M3 design guidelines |
| **FEAT-05** | **Onboarding & Screen Overflow Hardening** | Wraps `OnboardingPage` step columns in `SingleChildScrollView` and audits nested columns across all screens to guarantee zero `RenderFlex` overflows in landscape or keyboard focus. | `lib/ui/screens/onboarding_page.dart`<br>`lib/ui/screens/stats_page.dart` | Flutter widgets |

---

## 4. Architecture & Recommended Decomposition

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                            Root MaterialApp (nix_app.dart)                  │
│                      (Unconstrained system orientation enabled)             │
└──────────────────────────────────────┬──────────────────────────────────────┘
                                       │
            ┌──────────────────────────┴──────────────────────────┐
            ▼                                                     ▼
┌───────────────────────┐                             ┌───────────────────────┐
│     OnboardingPage    │                             │    NavigationScreen   │
│ (SingleChildScrollView│                             │ (LayoutBuilder / Size)│
│  scrollable in land.) │                             └───────────┬───────────┘
└───────────────────────┘                                         │
                                   ┌──────────────────────────────┴──────────────────────────────┐
                                   ▼                                                             ▼
                     ┌───────────────────────────┐                                 ┌───────────────────────────┐
                     │     PORTRAIT (< 600w)     │                                 │    LANDSCAPE (>= 600w)    │
                     ├───────────────────────────┤                                 ├───────────────────────────┤
                     │ • Stack                   │                                 │ • Row                     │
                     │   - IndexedStack Content  │                                 │   - NavigationRail (left) │
                     │   - MiniPlayer (-80 gap)  │                                 │   - VerticalDivider       │
                     │   - Bottom NavigationBar  │                                 │   - Expanded Stack        │
                     │     (height: 80 + bottom) │                                 │     • IndexedStack Content│
                     └───────────────────────────┘                                 │     • MiniPlayer (0 gap)  │
                                                                                   └───────────────────────────┘
```

### Detailed Component Boundaries

#### 1. Adaptive Navigation Host (`lib/ui/screens/navigation_screen.dart`)
- **Interface**:
  - `LayoutBuilder` evaluates available constraints or `MediaQuery.sizeOf(context)`:
    `final bool isLandscape = constraints.maxWidth >= 600 || constraints.maxWidth > constraints.maxHeight;`
  - In portrait: Render existing bottom `NavigationBar`.
  - In landscape: Render `NavigationRail(selectedIndex: ..., onDestinationSelected: ..., destinations: _railDestinations, labelType: NavigationRailLabelType.all)`.
  - Compute `navBarHeight`: `isLandscape ? 0.0 : 80.0`.
  - Pass `navBarHeight` to `NowPlaying`.

#### 2. MiniPlayer & Sheet Physics Inset Adaptation (`lib/ui/miniplayer/`)
- **Interface**:
  - `NowPlaying` accepts `navBarHeight`:
    ```dart
    class NowPlaying extends StatefulWidget {
      final AnimationController animation;
      final double bottomInset;
      final double navBarHeight; // Defaults to 80.0 in portrait, 0.0 in landscape
      ...
    ```
  - `NowPlayingPhysics.calculateAnimationData`:
    ```dart
    final double bottomOffset =
        (-navBarHeight * inverseClampedProgressValue +
            progressValue.clamp(-1, 0) * -200) -
        (bottomInset * inverseClampedProgressValue);
    ```
  - `NowPlayingController.updateDimensions`:
    Add proportional recalibration when `maxOffset` changes:
    ```dart
    if (!firstLoad && maxOffset > 0 && this.maxOffset != maxOffset) {
      final double ratio = _sheetAnimation.value;
      offset = ratio * maxOffset;
      prevOffset = offset;
    }
    ```
    This completely preserves existing spring physics, sheet expansion, and swipe-to-skip gestures while ensuring clean orientation transitions.

#### 3. Detail Screens Split Layout (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`)
- **Interface**:
  - In `LayoutBuilder`:
    - If `constraints.maxWidth >= 600`:
      Render `Row(children: [SizedBox(width: 320, child: LeftHeaderPane(...)), Expanded(child: TrackListView(...))])`.
    - If `constraints.maxWidth < 600`:
      Render existing single-column `ListView` with header at index 0.

#### 4. Responsive Grid Delegates
- In `lib/ui/screens/music/albums_page.dart`:
  Replace `crossAxisCount: 2` with:
  ```dart
  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 200,
    childAspectRatio: 0.75,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
  )
  ```
- In `lib/ui/screens/music/artists_page.dart`:
  Scale `crossAxisCount` dynamically based on `constraints.maxWidth` or orientation while respecting the user's dense/compact settings.

---

## 5. Identified Risks, Edge Cases, and Transition Concerns

1. **NowPlaying Gesture Recognizers in Split/Rail Layouts**:
   - `isInsideMiniplayer` hit testing in `NowPlayingController` calculates container bounds using `screenSize` and `bottomOffset`. If MiniPlayer is constrained horizontally next to `NavigationRail`, `isInsideMiniplayer` must account for horizontal offset (or content width) to ensure tapping and horizontal dragging register accurately.
2. **Keyboard Insets in Landscape**:
   - When editing text in landscape (e.g. search bar in `SearchPage`, playlist name dialog in `PlaylistDialogs`, username in `OnboardingPage`), the software keyboard covers 50–70% of screen height. All input fields must be within scrollable viewports (`SingleChildScrollView` or `CustomScrollView`).
3. **State Preservation Across Orientation Rotations**:
   - Rotating the device re-executes `build()`. Using `IndexedStack` inside `NavigationScreen` naturally preserves tab states. Sub-navigators (`navigatorKeys`) must remain mounted so sub-routes (e.g. navigating inside `LibraryPage` to `AlbumsPage`) do not reset to the tab root upon rotating.
4. **Hero Animations During Orientation Change**:
   - `Hero` tags exist on album art and artist artwork (`artist_artwork_${artist.name}`, `album_cd_${album.title}`). During orientation switches, hero controllers must not attempt invalid transitions between differing layout trees.

---

## 6. Caveats

- **Tablet/Foldable Testing**: The investigation was performed via static analysis and code tracing against standard Android/iOS phone and tablet dimensions. Physical dual-screen hinge APIs (e.g. `TwoPane` from `dual_screen`) were not evaluated as the scope focuses on responsive orientation across standard window dimensions.
- **Audio Service Lifecycle**: Audio playback and background notification handlers are handled by `AudioServiceActivity` with `configChanges` including `orientation|screenSize`. Native playback is completely decoupled from UI layout and will not be interrupted by orientation changes.

---

## 7. Conclusion

The Nix codebase is well-architected with clean separation between controllers, providers, and UI pages. Orientation is not locked at the platform or framework level, meaning the app is ready for landscape support. The primary architectural changes required are:
1. Transitioning `NavigationScreen` from a hardcoded bottom `NavigationBar` to an adaptive `NavigationRail` in landscape.
2. Parameterizing the hardcoded `-80` bottom bar height in `NowPlayingPhysics` and recalibrating sheet animation offsets on resize.
3. Introducing two-column split layouts for the three album/artist/playlist detail screens.
4. Replacing fixed 2-column grid delegates with `SliverGridDelegateWithMaxCrossAxisExtent`.
5. Hardening `OnboardingPage` with `SingleChildScrollView` to prevent keyboard and landscape overflows.

These changes can be implemented modularly across clean interface boundaries without risking regressions in core MiniPlayer physics or playback capabilities.

---

## 8. Verification Method

To verify these findings and ensure zero regressions across the codebase:
1. **Static Analysis**:
   ```bash
   flutter analyze
   ```
   Must pass with zero errors and zero warnings. (Verified clean: `No issues found! (ran in 3.7s)`).
2. **Existing Unit & Widget Tests**:
   ```bash
   flutter test
   ```
   All existing tests in `test/` must pass. (Verified clean: 24 tests passed).
3. **Landscape Orientation Automated Testing**:
   Create automated widget tests (e.g. in `test/widgets/landscape_navigation_test.dart`) using `tester.binding.setSurfaceSize(const Size(800, 400))` and `tester.view.physicalSize = const Size(800, 400)` to pump `NavigationScreen`, `OnboardingPage`, `AlbumsPage`, and `AlbumTracksPage` in landscape mode, asserting:
   - No `FlutterError` or `RenderFlex overflow` exceptions are thrown.
   - `NavigationRail` is found when width > height; `NavigationBar` is found when height > width.
4. **Manual Verification**:
   - Rotate an Android or iOS emulator / device 90 degrees while playing music.
   - Confirm MiniPlayer remains seated cleanly at the bottom without floating 80px above or clipping.
   - Expand NowPlaying in landscape; verify play, pause, seek, and skip buttons remain fully accessible.
