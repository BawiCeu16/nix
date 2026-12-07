# TEST_INFRA.md: Nix Music Automated E2E Testing Infrastructure

**Author**: E2E Explorer 3  
**Status**: Specification & Architectural Blueprint  
**Target Directory**: `test/e2e/`  

---

## 1. Executive Summary & Purpose

This document defines the comprehensive architecture, test harness (`test/e2e/e2e_test_harness.dart`), and multi-tier test specifications for the Nix music application in landscape orientation.

The primary objective is to guarantee that the Nix application transitions to landscape orientation smoothly and responsively across all screens, dialogs, and components without `RenderFlex` overflow errors, while preserving 100% of the gestures, spring physics, velocity tracking, and playback functionality of the Miniplayer and NowPlaying sheet.

---

## 2. Directory & File Organization

The E2E test suite resides exclusively in `test/e2e/`:

```
test/
├── e2e/
│   ├── e2e_test_harness.dart             # Central shared test harness, provider injector, Hive setup, mocks
│   ├── tier1_feature_coverage_test.dart  # Tier 1: Per-screen landscape rendering & happy-path smoke tests
│   ├── tier2_boundary_corner_test.dart   # Tier 2: Screen resolutions, aspect ratios, keyboard insets
│   ├── tier3_cross_feature_test.dart     # Tier 3: Pairwise combinations of concurrent features
│   └── tier4_real_world_scenarios_test.dart # Tier 4: Multi-step real-world end-to-end user workflows
├── widget_test.dart                      # Existing baseline smoke test
└── widgets/                              # Unit/widget component tests
```

---

## 3. Shared Test Harness Architecture (`test/e2e/e2e_test_harness.dart`)

### 3.1 Design Principles
1. **Hermetic & Isolated**: Every test runs in its own isolated temporary directory for Hive storage. No shared mutable disk state between tests.
2. **Deterministic State**: Explicit test fixtures for tracks, albums, artists, and playlists without depending on native device MediaStore permissions or network services.
3. **Complete Provider Coverage**: All 8 application providers (`SettingsProvider`, `CurrentMusicProvider`, `MusicProvider`, `UserProvider`, `SleepTimerProvider`, `ArtworkProvider`, `LyricsProvider`, `WillPopProvider`) are instantiated and connected via proper ChangeNotifier / ProxyProvider bindings.
4. **All 9 Hive Boxes Initialized**: Prevents unhandled Hive box access exceptions across settings, color caches, lyrics, track positions, favorites, playlists, play history, play counts, and play durations.
5. **Ergonomic Viewport Switching**: Reusable utilities for setting landscape/portrait sizes, simulating device rotation with ticker pumping, injecting virtual keyboard insets, and asserting zero layout overflows.

### 3.2 Reference Implementation Blueprint

```dart
// test/e2e/e2e_test_harness.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/artwork_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/user_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

/// Standard viewport resolutions for responsive landscape testing.
class E2EResolutions {
  const E2EResolutions._();

  static const Size phoneLandscapeCompact = Size(640, 360);   // Compact 16:9 phone
  static const Size phoneLandscapeStandard = Size(844, 390);  // Modern iPhone (390x844)
  static const Size phoneLandscapeLarge = Size(915, 412);     // Modern Pixel/Galaxy (412x915)
  static const Size tabletLandscape = Size(1280, 800);        // 10" Tablet
  static const Size phoneLandscapeUltraWide = Size(960, 320); // Extreme short/wide aspect ratio

  static const Size phonePortrait = Size(390, 844);           // Standard portrait baseline
}

/// Encapsulates the initialized test environment and mock providers.
class E2ETestContext {
  final Directory tempDir;
  final SettingsProvider settingsProvider;
  final CurrentMusicProvider currentMusicProvider;
  final MusicProvider musicProvider;
  final UserProvider userProvider;
  final SleepTimerProvider sleepTimerProvider;
  final ArtworkProvider artworkProvider;
  final LyricsProvider lyricsProvider;
  final WillPopProvider willPopProvider;

  const E2ETestContext({
    required this.tempDir,
    required this.settingsProvider,
    required this.currentMusicProvider,
    required this.musicProvider,
    required this.userProvider,
    required this.sleepTimerProvider,
    required this.artworkProvider,
    required this.lyricsProvider,
    required this.willPopProvider,
  });
}

/// Sets up hermetic Hive storage with all 9 boxes and initializes all 8 application providers.
Future<E2ETestContext> setUpE2ETest({
  bool completedOnboarding = true,
  List<Track>? initialTracks,
  List<Album>? initialAlbums,
  List<Playlist>? initialPlaylists,
}) async {
  final tempDir = Directory.systemTemp.createTempSync('nix_e2e_');
  Hive.init(tempDir.path);

  // Open all 9 boxes required by the application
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

  // Seed onboarding status
  await Hive.box(HiveKeys.settingsBox).put(HiveKeys.onboarding, completedOnboarding);

  final settings = SettingsProvider();
  final currentMusic = CurrentMusicProvider();
  currentMusic.updateSettings(settings);

  final lyrics = LyricsProvider()..update(settings, currentMusic);
  final music = MusicProvider()..init(currentMusic: currentMusic);
  final user = UserProvider();
  final sleepTimer = SleepTimerProvider();
  final artwork = ArtworkProvider();
  final willPop = WillPopProvider();

  return E2ETestContext(
    tempDir: tempDir,
    settingsProvider: settings,
    currentMusicProvider: currentMusic,
    musicProvider: music,
    userProvider: user,
    sleepTimerProvider: sleepTimer,
    artworkProvider: artwork,
    lyricsProvider: lyrics,
    willPopProvider: willPop,
  );
}

/// Closes all open Hive boxes and deletes the temporary directory.
Future<void> tearDownE2ETest(E2ETestContext context) async {
  await Hive.close();
  if (context.tempDir.existsSync()) {
    context.tempDir.deleteSync(recursive: true);
  }
}

/// Wraps a test target widget with all 8 application providers and MaterialApp.
Widget wrapWithE2EProviders(
  Widget child,
  E2ETestContext ctx, {
  ThemeMode themeMode = ThemeMode.system,
}) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: ctx.settingsProvider),
      ChangeNotifierProvider.value(value: ctx.currentMusicProvider),
      ChangeNotifierProvider.value(value: ctx.musicProvider),
      ChangeNotifierProvider.value(value: ctx.lyricsProvider),
      ChangeNotifierProvider.value(value: ctx.userProvider),
      ChangeNotifierProvider.value(value: ctx.sleepTimerProvider),
      ChangeNotifierProvider.value(value: ctx.artworkProvider),
      ChangeNotifierProvider.value(value: ctx.willPopProvider),
    ],
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData.light(useMaterial3: true),
      darkTheme: ThemeData.dark(useMaterial3: true),
      home: child,
    ),
  );
}

/// Test data factory helpers for deterministic, reproducible test fixtures.
class E2EFixtures {
  static Track createTrack({
    int id = 1,
    String title = 'Test Track',
    String artist = 'Test Artist',
    String album = 'Test Album',
    String uri = '/mock/music/track1.mp3',
    int duration = 215000,
    int size = 5242880,
    int dateAdded = 1600000000,
  }) {
    return Track(
      id: id,
      title: title,
      artist: artist,
      album: album,
      uri: uri,
      duration: duration,
      size: size,
      dateAdded: dateAdded,
    );
  }

  static List<Track> createTrackList(int count, {String prefix = 'Track'}) {
    return List.generate(
      count,
      (i) => createTrack(
        id: i + 1,
        title: '$prefix ${i + 1}',
        artist: 'Artist ${(i % 3) + 1}',
        album: 'Album ${(i % 2) + 1}',
        duration: 180000 + (i * 15000),
      ),
    );
  }

  static Album createAlbum({
    int id = 1,
    String title = 'Test Album',
    String artist = 'Test Artist',
    int trackCount = 8,
    int firstTrackId = 1,
  }) {
    return Album(
      id: id,
      title: title,
      artist: artist,
      trackCount: trackCount,
      firstTrackId: firstTrackId,
    );
  }

  static Playlist createPlaylist({
    String id = 'playlist_test_1',
    String name = 'Test Playlist',
    List<Track>? tracks,
  }) {
    return Playlist(
      id: id,
      name: name,
      tracks: tracks ?? createTrackList(4),
      createdAt: DateTime.now(),
    );
  }
}

/// Viewport and Orientation assertion & manipulation helpers.
extension E2ETesterExtensions on WidgetTester {
  /// Sets landscape dimensions and registers automatic reset tearDown.
  void setLandscape([Size size = E2EResolutions.phoneLandscapeStandard]) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
      view.resetViewInsets();
    });
  }

  /// Sets portrait dimensions and registers automatic reset tearDown.
  void setPortrait([Size size = E2EResolutions.phonePortrait]) {
    view.physicalSize = size;
    view.devicePixelRatio = 1.0;
    addTearDown(() {
      view.resetPhysicalSize();
      view.resetDevicePixelRatio();
      view.resetViewInsets();
    });
  }

  /// Rotates the device to landscape and settles all layout animation frames.
  Future<void> rotateToLandscape([Size size = E2EResolutions.phoneLandscapeStandard]) async {
    view.physicalSize = size;
    await pump();
    await pumpAndSettle();
  }

  /// Rotates the device to portrait and settles all layout animation frames.
  Future<void> rotateToPortrait([Size size = E2EResolutions.phonePortrait]) async {
    view.physicalSize = size;
    await pump();
    await pumpAndSettle();
  }

  /// Simulates virtual software keyboard popping up with bottom view insets.
  Future<void> setKeyboardInset(double bottomInset) async {
    view.viewInsets = FakeViewPadding(bottom: bottomInset);
    await pump();
    await pumpAndSettle();
  }

  /// Asserts that no RenderFlex overflow exception or unhandled error occurred.
  void expectNoOverflow() {
    final exception = takeException();
    expect(exception, isNull, reason: 'Expected no layout exception, but encountered: $exception');
  }
}
```

---

## 4. Tier 3: Cross-Feature Interactions & Combinations Specification

Tier 3 validates pairwise combinations of features operating concurrently in landscape orientation. Each test exercises mutual state transitions, shared screen real estate, and concurrent animations.

### 4.1 Test Case Matrix

| Test ID | Cross-Feature Interaction | Subsystems Involved | Key Landscape Behavior Verified |
|---|---|---|---|
| **E2E-T3-01** | **Background Audio + Tab Switching via NavigationRail** | `CurrentMusicProvider` + `NavigationScreen` + `NavigationRail` | Audio stays playing; miniplayer stays docked at bottom with `navBarHeight=0.0`; all 4 tabs switch without overflow. |
| **E2E-T3-02** | **NowPlaying Sheet Expansion + Live Device Rotation** | `NowPlayingController` + `NavigationScreen` + `NowPlayingPhysics` | Sheet rotates between portrait single-column and landscape 2-column split layout without animation jump or overflow. |
| **E2E-T3-03** | **Landscape NowPlaying + Modal Dialogs & Menus** | `NowPlaying` + `NixDialog` (`SleepTimerDialog`, `TrackInfoDialog`) | Modals center properly over 2-column player; dialogs scroll without overflow; dismissal returns focus safely. |
| **E2E-T3-04** | **Landscape Queue Reordering + Real-Time Track Change** | `QueueView` (`M3EReorderableSegmentedList`) + `CurrentMusicProvider` | Drag-and-drop reordering functions in landscape while track advancement occurs; scroll and dismiss gestures work. |
| **E2E-T3-05** | **Landscape Search Input + SnackBar Notification Feedback** | `SearchPage` + `NixSnackBar` + `CurrentMusicProvider` | Virtual keyboard insets handled without clipping; snackbar aligns with landscape margins (`maxWidth: 420`). |

### 4.2 Detailed Test Case Designs

#### Test Case E2E-T3-01: Background Audio + NavigationRail Tab Switching
- **Goal**: Verify that switching between all 4 tabs (`HomePage`, `SearchPage`, `LibraryPage`, `SettingsPage`) via `NavigationRail` in landscape does not disrupt active audio playback or misalign the MiniPlayer.
- **Preconditions**: Landscape orientation (`844x390`), `CurrentMusicProvider` initialized with an active track playing.
- **Action Steps**:
  1. Pump `NavigationScreen` inside `wrapWithE2EProviders`.
  2. Assert `NavigationRail` is present with 4 destination items and `NavigationBar` is absent.
  3. Verify `MiniPlayer` is visible, docked at the bottom edge (`navBarHeight = 0.0`), displaying track title and play/pause button.
  4. Tap NavigationRail index 1 (Search) -> `pumpAndSettle()`. Assert `SearchPage` is visible, audio state `isPlaying == true`, miniplayer remains docked.
  5. Tap NavigationRail index 2 (Library) -> `pumpAndSettle()`. Assert `LibraryPage` is visible, audio state intact.
  6. Tap NavigationRail index 3 (Settings) -> `pumpAndSettle()`. Assert `SettingsPage` is visible, audio state intact.
  7. Tap NavigationRail index 0 (Home) -> `pumpAndSettle()`. Assert `HomePage` restored without overflow.
- **Assertions**: `tester.expectNoOverflow()`, `currentMusic.currentTrack != null`, `find.byType(NavigationRail)` findsOneWidget.

#### Test Case E2E-T3-02: NowPlaying Sheet Expansion + Live Device Rotation
- **Goal**: Verify that rotating the device while the NowPlaying sheet is expanded or mid-expansion smoothly transforms the layout between portrait and landscape without broken offsets or crashes.
- **Preconditions**: Start in Portrait (`390x844`), track playing.
- **Action Steps**:
  1. Pump `NavigationScreen` in portrait. Tap MiniPlayer to animate sheet to fully expanded (`offset = maxOffset`).
  2. Assert single-column portrait layout (artwork centered, seekbar and controls below).
  3. Rotate device to landscape (`844x390`) via `tester.rotateToLandscape()`.
  4. Assert `NowPlayingController.updateDimensions` synchronizes offsets: `maxOffset` updates to 390.0, `offset` remains normalized at 1.0 * 390.0.
  5. Assert layout switches to 2-column split view (Left: 200x200 artwork + chips; Right: TopBar, track info, seekbar, controls).
  6. Tap collapse chevron -> sheet animates down to Miniplayer flush at bottom (`navBarHeight = 0.0`).
  7. Rotate device back to portrait (`390x844`) -> MiniPlayer smoothly docks 80px above bottom bar.
- **Assertions**: Zero exceptions via `tester.expectNoOverflow()`, gesture recognizers remain active.

#### Test Case E2E-T3-03: Landscape NowPlaying + Modal Dialogs & Menus
- **Goal**: Verify that invoking `NixDialog` presentations from the expanded landscape NowPlaying screen displays properly constrained, scrollable modals without occluding critical controls.
- **Preconditions**: Landscape orientation (`844x390`), NowPlaying sheet fully expanded.
- **Action Steps**:
  1. In expanded NowPlaying, tap TopBar menu button (`FlutterRemix.more_2_fill`).
  2. Verify options menu dialog appears with `maxWidth: 400` centered on screen.
  3. Tap "Sleep Timer" tile -> `SleepTimerDialog` opens.
  4. Select 15-minute preset chip and tap "SET TIMER" button.
  5. Verify dialog dismisses, `SleepTimerProvider.isActive` is true, and sleep timer badge appears in left artwork column.
  6. Open options menu again, tap "Track Info" -> `TrackInfoDialog` opens with artwork header.
  7. Scroll the metadata tile list inside the dialog -> verify smooth scrolling and tap "CLOSE".
- **Assertions**: All dialogs fit within the 390px landscape viewport height minus 40px margins; `tester.expectNoOverflow()`.

#### Test Case E2E-T3-04: Landscape Queue Reordering + Real-Time Track Change
- **Goal**: Verify that reordering items in `QueueView` while in landscape mode does not crash or corrupt playlist order during track transitions.
- **Preconditions**: Landscape orientation (`844x390`), NowPlaying sheet expanded, Queue view mounted (`progress = 2.0`) with 5 tracks.
- **Action Steps**:
  1. Open `QueueView` in landscape. Assert `M3EReorderableSegmentedList` is visible.
  2. Long press and drag track at index 3 to index 1.
  3. Verify playlist order updates in `CurrentMusicProvider.currentPlaylist`.
  4. Trigger `currentMusic.playNext()`.
  5. Assert `QueueView` auto-scrolls to the newly active playing track.
  6. Perform overscroll pull-down gesture to collapse `QueueView` back to expanded NowPlaying.
- **Assertions**: `tester.expectNoOverflow()`, playlist ordering matches expected sequence, sheet returns smoothly.

---

## 5. Tier 4: Real-World Application Scenarios Specification

Tier 4 tests model end-to-end user journeys encompassing complete tasks from start to finish in landscape orientation.

### 5.1 Scenario Catalog Overview

1. **Scenario 1: Fresh Install Onboarding to Home & First Playback in Landscape**
2. **Scenario 2: Landscape Search, Playlist Creation & Track Addition**
3. **Scenario 3: Landscape Album Exploration, Split View & Full Playback**
4. **Scenario 4: Complete Landscape NowPlaying & Queue Orchestration**
5. **Scenario 5: Landscape Settings Customization, Theme Switching & System Gestures**

---

### 5.2 Scenario Step-by-Step Specifications

#### Scenario 1: Fresh Install Onboarding to Home & First Playback
- **Workflow Steps**:
  1. Initialize test environment with `completedOnboarding = false`.
  2. Set landscape mode (`844x390`). Pump `NixApp(hasCompletedOnboarding: false)`.
  3. **Page 1 (Welcome)**: Verify welcome graphic and title render without overflow. Tap "Get Started" button.
  4. **Page 2 (Privacy)**: Verify privacy policy page renders. Swipe or tap Next.
  5. **Page 3 (Permissions)**: Verify permissions segmented list renders with `SingleChildScrollView`. Tap "Continue" without any `RenderFlex` overflow (verifying fix for the 488px unconstrained overflow bug).
  6. **Page 4 (Username)**: Verify username input page renders. Enter "NixUser" in TextField while virtual keyboard is simulated (`setKeyboardInset(200)`). Tap "Done".
  7. Onboarding completes: Hive `settingsBox` updates `onboarding = true`.
  8. Navigation transitions into `NavigationScreen` landing on `HomePage`.
  9. Tap first suggested track -> audio starts playing.
  10. `MiniplayerPresenceTransition` fades in Miniplayer docked flush against bottom edge.
- **Acceptance Criteria**: Entire 4-step onboarding finishes with zero `RenderFlex` overflows, Home loads with `NavigationRail`, Miniplayer displays track.

#### Scenario 2: Landscape Search, Playlist Creation & Track Addition
- **Workflow Steps**:
  1. Initialize environment with pre-populated tracks. Set landscape (`844x390`).
  2. Tap "Search" on `NavigationRail`.
  3. `SearchPage` renders. Type "Acoustic" into search input field with `viewInsets.bottom = 220` (keyboard active).
  4. Tap 3-dots context menu on first search result (`M3ETrackTile.showTrackMenu`).
  5. Context menu `NixDialog` appears. Tap "Add to Playlist".
  6. `PlaylistPicker` dialog opens. Tap "CREATE NEW PLAYLIST".
  7. `PlaylistActionDialog` opens with autofocus `TextField`.
  8. Verify `NixDialog` incorporates `viewInsets` so the input field and "CREATE" button are fully visible above keyboard.
  9. Enter "Roadtrip Vibes" and tap "CREATE".
  10. Assert playlist is created in Hive `playlistsBox` with the selected track.
  11. `NixSnackBar` appears with confirmation message, properly constrained in landscape.
- **Acceptance Criteria**: Seamless modal transitions with keyboard up, zero dialog occlusion, playlist saved in Hive.

#### Scenario 3: Landscape Album Exploration, Split View & Full Playback
- **Workflow Steps**:
  1. Set landscape (`844x390`). Tap "Library" on `NavigationRail`.
  2. Tap "Albums" category in `LibraryPage`.
  3. `AlbumsPage` opens: assert responsive grid delegates (`crossAxisCount >= 4` or `maxCrossAxisExtent: 180..200`). Album tiles maintain ergonomic proportions (~180px width) rather than stretching to 400px.
  4. Tap album "Midnight Echoes".
  5. `AlbumTracksPage` opens in adaptive 2-column split view:
     - Left pane (~320px width): 140x140 artwork, album title, artist name, "Play Album" and "Shuffle" buttons.
     - Right pane (`Expanded`): Scrollable track list of album songs.
  6. Tap "Play Album" button in left pane.
  7. Verify all album tracks are queued into `CurrentMusicProvider`, Track 1 begins playing.
  8. Miniplayer docks at bottom, reflecting Track 1.
- **Acceptance Criteria**: Grid adapts horizontally, 2-column detail screen shows both artwork pane and track list simultaneously without vertical dead space.

#### Scenario 4: Complete Landscape NowPlaying & Queue Orchestration
- **Workflow Steps**:
  1. Set landscape (`844x390`) with track playing.
  2. Tap MiniPlayer to expand into full `NowPlaying`.
  3. Verify 2-column split layout: Left side contains artwork (200x200), timer/upnext chips; Right side contains TopBar, track title/artist, wavy seekbar, Play/Pause FAB, next/prev skip buttons, action row.
  4. Drag seekbar slider to 50% position: assert position updates smoothly.
  5. Tap "Shuffle" button: toggle shuffle mode on `CurrentMusicProvider`.
  6. Tap "Repeat" button: cycle repeat mode (`all` -> `one` -> `off`).
  7. Tap "Favorite" heart: track is saved to Hive `favoritesBox`.
  8. Tap Queue button: sheet smoothly morphs into `QueueView` (`progress = 2.0`).
  9. In `QueueView`, drag to reorder queue items, then pull down overscroll to collapse back to expanded NowPlaying.
  10. Tap collapse chevron on TopBar: sheet settles back down to Miniplayer docked at bottom edge.
- **Acceptance Criteria**: All playback controls, seekbar, and action buttons work without layout collision; spring and sheet animations preserve existing physics.

#### Scenario 5: Landscape Settings Customization, Theme Switching & System Gestures
- **Workflow Steps**:
  1. Set landscape (`844x390`). Tap "Settings" on `NavigationRail`.
  2. `SettingsPage` renders: verify scrollable category tiles.
  3. Tap "Appearance" tile:
     - Switch theme to Dark mode via `M3EToggleButtonGroup`.
     - Tap a new accent color in the horizontal `_CustomColorPicker`.
     - Open Miniplayer Shadow Style `M3EDropdownMenu`: verify dropdown height clamps to viewport (`math.min(350, screenHeight * 0.5)`), preventing offscreen overflow.
  4. Tap back button to return to Settings, then tap "Gestures":
     - Toggle Haptic Force (Light -> Medium -> Heavy) in horizontal row.
     - Select Miniplayer swipe action.
  5. Tap back to Settings, tap "Library":
     - Verify filter short audio dropdown and artist grid column settings.
  6. Tap "Home" on `NavigationRail`: verify new theme colors, appearance settings, and gesture configurations apply immediately across the app shell.
- **Acceptance Criteria**: Settings sub-pages scroll smoothly without overflow, dropdown menus clamp cleanly, settings persist in Hive `settingsBox`.

---

## 6. Execution & Verification Commands

### 6.1 Running the Automated E2E Suite
```bash
# Run all E2E tests across Tiers 1-4
flutter test test/e2e/

# Run Tier 3 Cross-Feature tests specifically
flutter test test/e2e/tier3_cross_feature_test.dart

# Run Tier 4 Real-World Scenario tests specifically
flutter test test/e2e/tier4_real_world_scenarios_test.dart
```

### 6.2 Verifying Code Quality & Static Analysis
```bash
# Ensure zero static analysis errors or warnings
flutter analyze
```

---

## 7. Flakiness Prevention & Invalidation Conditions

1. **Avoid Unsettled Timers**: Always invoke `await tester.pumpAndSettle()` after orientation changes, sheet snaps, and navigation transitions to ensure all physics spring tickers have settled.
2. **AudioService & Hardware Mocking**: `CurrentMusicProvider` uses unawaited audio player calls; avoid asserting native platform audio playback in widget tests by relying on provider state observables (`isPlaying`, `currentTrack`, `currentPlaylist`).
3. **Invalidation Conditions**:
   - Migration from `Hive` to `SharedPreferences` or `Sqlite` would require updating `setUpE2ETest`.
   - Complete rewrite of `NavigationScreen` away from `IndexedStack` / `GlobalKey<NavigatorState>` would alter tab routing assertions.
   - Refactoring `NowPlayingController` away from normalized `_sheetAnimation.value` would require updating sheet gesture simulation.
