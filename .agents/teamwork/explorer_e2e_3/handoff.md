# E2E Explorer 3 Handoff Report: Test Infrastructure, Tier 3 Cross-Feature & Tier 4 Real-World Scenarios

**Working Directory**: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/`  
**Date**: 2026-11-03T19:20:00Z  
**Author**: E2E Explorer 3  
**Status**: Complete  

---

## 1. Observation

### 1.1 Existing Test Suite & Provider Architecture
Direct inspection of the Nix project at `/home/edwardbawiceu/development/flutter/projects/nix`:
- **Current Baseline Test Execution**:
  - Command: `flutter test`
  - Output: `24/24 tests passed in ~8s`.
  - Existing suites:
    - `test/widget_test.dart`: App smoke test.
    - `test/widgets/bouncing_skip_button_test.dart`: Skip button bounce physics and transform translations.
    - `test/widgets/miniplayer_fade_and_shadow_test.dart`: `MiniplayerPresenceTransition` and `ExpressiveMiniplayerShadow` opacity curves.
    - `test/widgets/miniplayer_swipe_cut_off_test.dart`: `MiniplayerContainerClipper` RRect calculations and coordinates.
- **Provider Infrastructure (`lib/providers/app_providers.dart:25-48`)**:
  Application state is managed by 8 key providers:
  1. `SettingsProvider` (`lib/providers/settings_provider.dart`)
  2. `CurrentMusicProvider` (`lib/providers/current_music_provider.dart`)
  3. `LyricsProvider` (`lib/providers/lyrics_provider.dart`)
  4. `MusicProvider` (`lib/providers/music_provider.dart`)
  5. `UserProvider` (`lib/providers/user_provider.dart`)
  6. `SleepTimerProvider` (`lib/providers/sleep_timer_provider.dart`)
  7. `ArtworkProvider` (`lib/providers/artwork_provider.dart`)
  8. `WillPopProvider` (`lib/providers/will_pop_provider.dart`)
- **Hive Initialization Architecture (`lib/core/app_initializer.dart:26-36`)**:
  `AppInitializer` requires exactly 9 Hive storage boxes:
  ```dart
  await Future.wait([
    Hive.openBox(HiveKeys.settingsBox),
    Hive.openBox<int>(HiveKeys.colorCacheBox),
    Hive.openBox(HiveKeys.lyricsBox),
    Hive.openBox<int>(HiveKeys.trackPositionsBox),
    Hive.openBox<int>(HiveKeys.favoritesBox),
    Hive.openBox<String>(HiveKeys.playlistsBox),
    Hive.openBox<int>(HiveKeys.playHistoryBox),
    Hive.openBox<int>(HiveKeys.playCountsBox),
    Hive.openBox<int>(HiveKeys.playDurationsBox),
  ]);
  ```
  In contrast, `test/widget_test.dart` opened only 3 boxes (`settingsBox`, `colorCacheBox`, `lyricsBox`), which is insufficient for tests touching playlists, favorites, or play history.

### 1.2 Miniplayer & NowPlaying Staged Physics & Coupling
- In `lib/ui/screens/navigation_screen.dart:95-103`:
  ```dart
  height: MediaQuery.of(context).size.height -
      (1 - (_controller.animation.value).clamp(0.0, 1.0)) *
          (80.0 + (bottom ?? 0)),
  ```
  Bottom navigation height reduction is hardcoded to 80px (portrait `NavigationBar`). In landscape, `NavigationBar` should be replaced with `NavigationRail`, reducing bottom height to 0.0px.
- In `lib/ui/miniplayer/controllers/now_playing_controller.dart:89-93`:
  ```dart
  final double bottomOffset =
      (-80 * inverseClampedProgressValue +
          progressValue.clamp(-1, 0) * -200) -
      (bottomInset * inverseClampedProgressValue);
  ```
  The -80 constant must be parameterized dynamically (`navBarHeight = isLandscape ? 0.0 : 80.0`) so the MiniPlayer sits flush against the bottom edge in landscape.
- In `lib/ui/miniplayer/controllers/now_playing_controller.dart:365-385`:
  `offset` and `prevOffset` are updated only on `firstLoad`. Rotating the device between portrait (`height = 844`) and landscape (`height = 390`) without recalculating `offset = _sheetAnimation.value * maxOffset` causes gesture desynchronization.

### 1.3 Key Screen Behaviors & Known Vulnerabilities
- **`OnboardingPage` (`lib/ui/screens/onboarding_page.dart:181-345`)**:
  Unscrollable `Column`s in `_buildPermissionsPage` total 488px height. On a 360px–400px landscape screen, this triggers a guaranteed `RenderFlex` overflow exception.
- **`NixDialog` (`lib/ui/widgets/dialogs/nix_dialog.dart:70-118`)**:
  Wraps children in `Center(child: Container(constraints: BoxConstraints(maxWidth: 400), child: Flexible(child: SingleChildScrollView(...))))`. Without `EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom)`, the virtual keyboard occludes input fields in `PlaylistActionDialog` and `lyrics_section.dart`.
- **`AlbumsPage` (`lib/ui/screens/music/albums_page.dart:111-117`)**:
  Fixed `crossAxisCount: 2` makes cards >400px wide in landscape. Needs `crossAxisCount: 4` or `SliverGridDelegateWithMaxCrossAxisExtent`.
- **`AlbumTracksPage` & `ArtistTracksPage`**:
  `NixPageHeader` has fixed 300x300 artwork in a vertical `Column`, occupying 100% of landscape height. Needs a 2-column split layout (Left: Artwork/Header, Right: Track list).

---

## 2. Logic Chain

### 2.1 Test Infrastructure Hermeticity (LC1)
- **Premise 1**: Tests that share disk state or write to global directories suffer from flakiness, race conditions, and corrupted state.
- **Premise 2**: Nix uses Hive for persistent preferences, playlist storage, color caches, play counts, and history (Observation 1.1).
- **Premise 3**: `AppInitializer` opens 9 distinct Hive boxes for normal application operation.
- **Deduction 1**: The shared E2E test harness (`test/e2e/e2e_test_harness.dart`) must initialize Hive inside a unique temporary directory (`Directory.systemTemp.createTempSync('nix_e2e_')`) and open all 9 boxes in `setUpE2ETest`, closing and deleting them in `tearDownE2ETest`.
- **Premise 4**: The app UI relies on `Provider.of` across 8 distinct providers and proxy relationships.
- **Deduction 2**: `wrapWithE2EProviders` must provide all 8 providers (`SettingsProvider`, `CurrentMusicProvider`, `MusicProvider`, `UserProvider`, `SleepTimerProvider`, `ArtworkProvider`, `LyricsProvider`, `WillPopProvider`) wrapped in `MaterialApp` to ensure any screen or component can be mounted and tested in complete isolation.

### 2.2 Tier 3 Cross-Feature Combination Logic (LC2)
- **Premise 1**: Isolated unit tests verify individual widgets, but landscape bugs predominantly emerge when multiple subsystems interact simultaneously.
- **Premise 2**: In `NavigationScreen`, tab switching via `NavigationRail` must occur without stopping background audio, unmounting the MiniPlayer, or resetting scroll state (Observation 1.2).
- **Deduction 1**: Test case `E2E-T3-01` verifies simultaneous audio playback in `CurrentMusicProvider` while cycling all 4 tabs via `NavigationRail` in landscape (`844x390`), asserting zero `RenderFlex` overflow and persistent Miniplayer docking.
- **Premise 3**: Screen rotation changes viewport dimensions (`height = 844 -> 390`) while the NowPlaying sheet may be collapsed, mid-drag, or expanded.
- **Deduction 2**: Test case `E2E-T3-02` verifies live device rotation during sheet expansion, testing that `NowPlayingController` resynchronizes `offset` and transforms between portrait single-column and landscape 2-column split layout without animation jumps.
- **Premise 4**: Modal dialogs (`NixDialog`, `SleepTimerDialog`, `TrackInfoDialog`) invoke `showGeneralDialog` with full-screen barriers over expanded NowPlaying.
- **Deduction 3**: Test case `E2E-T3-03` verifies that dialogs remain centered within 400px max width, scroll without overflow within 320px net landscape height, and dismiss cleanly back to NowPlaying.
- **Premise 5**: Reordering queue items in `QueueView` (`progress = 2.0`) updates `_currentPlaylist` while tracks may auto-advance via `playNext`.
- **Deduction 4**: Test case `E2E-T3-04` verifies drag-and-drop reordering concurrently with track advancement in landscape orientation.

### 2.3 Tier 4 Real-World Scenario Logic (LC3)
- **Premise 1**: Real-world user flows combine multiple user actions across many screens sequentially.
- **Deduction 1**: 5 comprehensive scenarios were architected to cover the critical end-to-end user journeys:
  1. **Scenario 1 (Onboarding to Playback)**: New user starts app in landscape -> completes 4 onboarding steps (verifying fix for the 488px overflow) -> lands on Home -> plays track -> verifies Miniplayer.
  2. **Scenario 2 (Search, Playlist Creation & Track Addition)**: Search in landscape with simulated keyboard insets -> open context menu -> add to playlist -> create new playlist dialog with keyboard insets -> verify snackbar feedback.
  3. **Scenario 3 (Album Exploration, Split View & Full Playback)**: Open Library -> Albums grid (adaptive columns) -> click album -> view 2-column split layout -> play album.
  4. **Scenario 4 (Full Playback Control in Landscape NowPlaying)**: Expand NowPlaying -> verify 2-column layout -> drag seekbar -> toggle shuffle/repeat -> toggle favorite -> open queue -> reorder -> pull down to collapse.
  5. **Scenario 5 (Settings Customization & Theme Propagation)**: Open Settings -> Appearance (switch theme, pick color, verify dropdown clamping) -> Gestures -> Library -> verify immediate app-wide reflection.

---

## 3. Caveats

1. **Native Audio Hardware in Headless Tests**: `just_audio` and `audio_service` communicate with native platform channels that are not fully available in a headless widget test environment. `CurrentMusicProvider` wraps low-level playback in unawaited try/catch blocks; tests should assert state properties (`currentTrack`, `isPlaying`, `currentPlaylist`) rather than expecting OS hardware audio stream output.
2. **Platform Soft Keyboard Variability**: Soft keyboard heights vary across devices and OS versions. The test harness uses `viewInsets.bottom = 220` as the standard mobile landscape keyboard baseline.
3. **Read-Only Explorer Scope**: In accordance with the Explorer archetype, no source files under `lib/` were modified. All test specifications, harness code blueprints, and test cases are delivered in this handoff and `TEST_INFRA.md`.

---

## 4. Conclusion

The testing infrastructure and test case catalogs for Tier 3 (Cross-Feature Combinations) and Tier 4 (Real-World Application Scenarios) are fully designed, documented, and ready for implementation.

### Key Deliverables Produced:
1. **`TEST_INFRA.md`** (`.agents/teamwork/explorer_e2e_3/TEST_INFRA.md`): Authoritative architectural blueprint defining directory structure, test harness implementation (`e2e_test_harness.dart`), provider wiring, Hive box initialization, mock fixtures, and viewport manipulation helpers.
2. **Tier 3 Test Catalog**: 5 detailed pairwise cross-feature tests (`E2E-T3-01` through `E2E-T3-05`) validating background audio + tab switching, live rotation + sheet expansion, NowPlaying + dialogs, queue reordering + track changes, and search + snackbars.
3. **Tier 4 Real-World Catalog**: 5 multi-step end-to-end workflows (`Scenario 1` through `Scenario 5`) validating complete user journeys across Onboarding, Search, Playlists, Albums split views, NowPlaying 2-column controls, and Settings customization.

---

## 5. Verification Method

### 5.1 Verification Commands
To independently verify the test infrastructure and project health:
```bash
# 1. Run static analysis (must report zero issues)
flutter analyze

# 2. Run current baseline test suite (all 24 existing tests must pass)
flutter test

# 3. Upon implementation of the E2E suite, execute Tier 3 and Tier 4 tests
flutter test test/e2e/tier3_cross_feature_test.dart
flutter test test/e2e/tier4_real_world_scenarios_test.dart
```

### 5.2 Files to Inspect
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/TEST_INFRA.md`: Full architectural specification and runnable test harness blueprint.
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/handoff.md`: This report.
- `/home/edwardbawiceu/development/flutter/projects/nix/lib/core/app_initializer.dart`: Verification of the 9 Hive boxes.
- `/home/edwardbawiceu/development/flutter/projects/nix/lib/providers/app_providers.dart`: Verification of the 8 application providers.

### 5.3 Invalidation Conditions
This report's design would be invalidated if:
1. The project replaces Hive with SQLite or SharedPreferences for persistent storage.
2. `NavigationScreen` replaces `IndexedStack` with an imperative router structure that alters tab state persistence.
3. `NowPlayingController` deprecates normalized animation progression (`_sheetAnimation.value`).
