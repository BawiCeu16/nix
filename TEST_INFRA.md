# TEST_INFRA.md: Nix Music Automated E2E Testing Infrastructure

**Author**: E2E Test Suite Author  
**Status**: Authoritative Test Infrastructure Specification  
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
│   ├── e2e_test_harness.dart                # Central shared test harness, provider injector, Hive setup, mocks
│   ├── tier1_feature_coverage_test.dart     # Tier 1: Per-screen landscape rendering & happy-path smoke tests (60 test cases)
│   ├── tier2_boundary_corner_test.dart      # Tier 2: Screen resolutions, aspect ratios, keyboard insets (31 test cases)
│   ├── tier3_cross_feature_test.dart        # Tier 3: Pairwise combinations of concurrent features (5 test cases)
│   └── tier4_real_world_scenarios_test.dart # Tier 4: Multi-step real-world end-to-end user workflows (5 scenarios)
├── widget_test.dart                         # Existing baseline smoke test
└── widgets/                                 # Unit/widget component tests
```

---

## 3. Shared Test Harness Architecture (`test/e2e/e2e_test_harness.dart`)

### 3.1 Design Principles
1. **Hermetic & Isolated**: Every test runs in its own isolated temporary directory for Hive storage. No shared mutable disk state between tests.
2. **Deterministic State**: Explicit test fixtures for tracks, albums, artists, and playlists without depending on native device MediaStore permissions or network services.
3. **Complete Provider Coverage**: All 8 application providers (`SettingsProvider`, `CurrentMusicProvider`, `MusicProvider`, `UserProvider`, `SleepTimerProvider`, `ArtworkProvider`, `LyricsProvider`, `WillPopProvider`) are instantiated and connected via proper ChangeNotifier bindings.
4. **All 9 Hive Boxes Initialized**: Prevents unhandled Hive box access exceptions across settings, color caches, lyrics, track positions, favorites, playlists, play history, play counts, and play durations.
5. **Ergonomic Viewport Switching**: Reusable utilities for setting landscape/portrait sizes, simulating device rotation with ticker pumping, injecting virtual keyboard insets, and asserting zero layout overflows.

### 3.2 Viewport Resolutions & Profiles
- **Compact Phone (16:9)**: `Size(640, 360)`
- **Modern iPhone (19.5:9)**: `Size(844, 390)`
- **Standard Android (20:9)**: `Size(915, 412)`
- **Tablet (16:10)**: `Size(1280, 800)`
- **Ultra-Short / Wide (3:1)**: `Size(960, 320)`
- **Split-Screen / Multi-Window (2.67:1)**: `Size(800, 300)`
- **Breakpoint Lower Edge**: `Size(599, 400)`
- **Breakpoint Upper Edge**: `Size(600, 400)`
- **Square Aspect Ratio**: `Size(600, 600)`
- **Portrait Baseline**: `Size(390, 844)`

---

## 4. Multi-Tier Test Suite Specification

### 4.1 Tier 1: Feature Coverage (60 Tests across 12 Feature Areas)
- **Feature 1: NavigationScreen** (T1-NAV-01 to T1-NAV-05) - NavigationRail rendering, tab switching, sub-navigator state persistence, rail clearance, back navigation.
- **Feature 2: Home Page** (T1-HOME-01 to T1-HOME-05) - Header layout, recents carousel, albums carousel, songs sliver list, section headers show-all navigation.
- **Feature 3: Search Page** (T1-SRCH-01 to T1-SRCH-05) - Search bar presence, category filter chips, live results, clear button, history & clear dialog.
- **Feature 4: Library Page** (T1-LIB-01 to T1-LIB-05) - Category and activity tiles, navigation to Playlists, Artists, Albums, Songs, and Stats.
- **Feature 5: Settings Screen** (T1-SET-01 to T1-SET-05) - Main settings layout, Appearance controls, Playback sliders, Gestures options, Library settings & About page.
- **Feature 6: Albums Page & Detail** (T1-ALB-01 to T1-ALB-05) - Responsive albums grid, sorting popup, 2-column split view, CD cover interactive toggle, play/shuffle actions.
- **Feature 7: Artists Page & Detail** (T1-ART-01 to T1-ART-05) - Responsive artists grid, sorting, 2-column split view, track list scrolling, discography play/shuffle.
- **Feature 8: Playlists Page & Detail** (T1-PL-01 to T1-PL-05) - Playlists list view, create new playlist, 2-column split view, reorderable tracks, play/shuffle actions.
- **Feature 9: Miniplayer** (T1-MINI-01 to T1-MINI-05) - Docking flush at bottom edge, rail clearance, artwork & controls layout, play/pause toggle, horizontal swipe-to-skip.
- **Feature 10: NowPlaying Expanded & Queue** (T1-EXP-01 to T1-EXP-05) - 2-column responsive split layout, playback controls, wavy seekbar, action row, queue view slide-up & reordering.
- **Feature 11: Dialogs & Menus** (T1-DLG-01 to T1-DLG-05) - Playback speed dialog, sleep timer dialog, skip silence dialog, track info dialog, top bar more menu.
- **Feature 12: Onboarding Page** (T1-ONB-01 to T1-ONB-05) - Welcome step, Privacy step, Permissions step (scrollable), Username input, completion into NavigationScreen.

### 4.2 Tier 2: Boundary Dimensions, Insets & Corner Conditions (31 Tests)
- **Area 1: Boundary Dimensions Matrix** - 640x360, 844x390, 915x412, 1280x800, 960x320, 800x300, and 599x400 vs 600x400 breakpoint behavior.
- **Area 2: Software Keyboard Insets in Landscape** - Playlist action dialog under 220px/260px insets, lyrics search dialogs, search page keyboard active, onboarding username step with keyboard, extreme 280px keyboard constraint.
- **Area 3: Display Cutouts & Notches** - Asymmetrical leading notch (`left: 59`), asymmetrical trailing notch (`right: 59`), symmetrical cutouts (`left: 48, right: 48`), zero cutouts on tablet, miniplayer clearance with cutout, SnackBar width and positioning.
- **Area 4: Dynamic Rotation & Sheet States** - Rotation with sheet collapsed (navBarHeight 80 -> 0), rotation with sheet fully expanded, rotation mid-drag at progress = 0.5, rotation during overscroll bounce, rotation during horizontal track swipe, touch deadspace verification post-rotation.
- **Area 5: Content Cardinality Extremes** - Empty library state, massive 150-track list scrolling, extreme string lengths (200-char title, 150-char artist), missing/null metadata, extreme duration bounds (0s vs 24h), tablet grid card scaling.
- **Area 6: Secondary UI & Dialog Boundary Conditions** - Dialog height clamping at 960x320, sleep timer active vs inactive, dropdown menu height clamping, snackbar overlay behavior, onboarding 4-step wizard, detail split screens at 960x320.

### 4.3 Tier 3: Cross-Feature Interactions & Combinations (5 Tests)
- **E2E-T3-01**: Background audio playback + tab switching via NavigationRail in landscape.
- **E2E-T3-02**: NowPlaying sheet expansion + live device rotation between portrait and landscape.
- **E2E-T3-03**: Landscape NowPlaying + modal dialogs & menus (SleepTimerDialog, TrackInfoDialog).
- **E2E-T3-04**: Landscape queue reordering + real-time track change & auto-scroll.
- **E2E-T3-05**: Landscape search input + snackbar notification feedback.

### 4.4 Tier 4: Real-World Application Scenarios (5 Scenarios)
- **Scenario 1**: Fresh install onboarding to Home and first track playback in landscape.
- **Scenario 2**: Landscape search, playlist creation, and adding track to new playlist.
- **Scenario 3**: Landscape album exploration, responsive grid, 2-column split view, and album playback.
- **Scenario 4**: Complete landscape NowPlaying playback control, seekbar scrub, actions, and queue reordering.
- **Scenario 5**: Landscape settings customization, theme switching, dropdown clamping, and gesture settings.

---

## 5. Execution Commands

```bash
# Run all E2E test suites
flutter test test/e2e/

# Run individual tiers
flutter test test/e2e/tier1_feature_coverage_test.dart
flutter test test/e2e/tier2_boundary_corner_test.dart
flutter test test/e2e/tier3_cross_feature_test.dart
flutter test test/e2e/tier4_real_world_scenarios_test.dart

# Run static analysis
flutter analyze
```
