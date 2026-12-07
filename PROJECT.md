# Project: Nix Music — Responsive Landscape Orientation

## Architecture
The Nix music player is a Flutter application for Android and iOS using Material 3 Expressive motion and components.
- Root UI shell: `NavigationScreen` managing tab navigation (`IndexedStack` with independent sub-navigators for Home, Search, Library, Settings) and persistent `NowPlaying` sheet overlay.
- Motion & Sheet System: `NowPlaying` morphs continuously between a collapsed MiniPlayer (docked above bottom navigation) and an expanded NowPlaying screen using staged physics, velocity-tracked flings, and `NixCurves.bouncing` spring transitions.
- Responsive Landscape Strategy:
  1. In landscape orientation (`width > height` or `width >= 600`), `NavigationScreen` transitions from a bottom `NavigationBar` (80px) to a leading `NavigationRail` (~72-80px), reclaiming vertical space.
  2. The bottom bar height (`navBarHeight = isLandscape ? 0.0 : 80.0`) is passed dynamically to `NowPlaying` and `NowPlayingPhysics` so the MiniPlayer sits flush against the bottom edge in landscape.
  3. `NowPlayingController` synchronizes `offset = _sheetAnimation.value * maxOffset` upon screen rotation to prevent gesture desynchronization and violent jumps.
  4. Expanded `NowPlaying` adapts to a 2-column split layout in landscape (Left: Album Artwork 200x200 + Timer/UpNext chips; Right: TopBar, Track Info, Wavy seekbar, Controls, Action row), completely eliminating vertical crowding and overlap while keeping all gesture handlers, velocity tracking, and physics intact.
  5. Detail screens (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) render in an adaptive 2-column split view (Header/Artwork left, Track list right).
  6. Dialogs (`NixDialog`) account for software keyboard insets via `viewInsets` and clamp dynamic heights, preventing occlusion.
  7. Secondary screens (`OnboardingPage`) wrap unconstrained columns in `SingleChildScrollView` to prevent `RenderFlex` overflows.

## Feature Inventory
| # | Feature | Description | Milestone | Source |
|---|---------|-------------|-----------|--------|
| 1 | FEAT-01: Adaptive Navigation Shell | Adaptive `NavigationRail` in landscape with tab persistence, smooth transition, and back-button routing | M1 | Survey 1 |
| 2 | FEAT-02: Navigation Inset Propagation | Dynamic calculation and propagation of `navBarHeight` (80.0 portrait, 0.0 landscape) and `navRailWidth` (0.0 portrait, ~72-80px landscape) | M1 | Survey 1, Survey 2 |
| 3 | FEAT-03: Miniplayer Inset & DeadSpace Fix | Parameterized `navBarHeight` in `NowPlayingPhysics`, dynamic `getDeadSpace` avoiding touch deadzone in landscape, and rail offset | M2 | Survey 2 |
| 4 | FEAT-04: Sheet Rotation Resynchronization | Proportional recalculation of `offset` and `prevOffset` based on normalized animation progress during rotation | M2 | Survey 2, Survey 1 |
| 5 | FEAT-05: 2-Column Expanded NowPlaying | Adaptive 2-column layout for expanded NowPlaying in landscape, preserving all gestures, physics, and controllers verbatim | M2 | Survey 2 |
| 6 | FEAT-06: Detail Screens Split Views | 2-column split layouts for `AlbumTracksPage`, `ArtistTracksPage`, and `PlaylistViewPage` (Left: Header/Artwork, Right: Track list) | M3 | Survey 1, Survey 3 |
| 7 | FEAT-07: Adaptive Grids & Content Centering | Responsive grid delegates for `AlbumsPage` and `ArtistsPage` (`SliverGridDelegateWithMaxCrossAxisExtent`), and max-width list constraining | M3 | Survey 1, Survey 3 |
| 8 | FEAT-08: NixDialog Keyboard & Height Clamping | Keyboard `viewInsets` padding, `SafeArea` wrapping, and removal of rigid heights in `NixDialog` & lyrics search dialog | M4 | Survey 3 |
| 9 | FEAT-09: Onboarding & Secondary Overflow Hardening | `SingleChildScrollView` scroll wrapping in `OnboardingPage` and secondary dialog menu artwork sizing | M4 | Survey 1, Survey 3 |
| 10 | FEAT-10: SnackBar & Dropdown Clamping | Responsive width/positioning for `NixSnackBar` and dynamic `maxHeight` clamping for `M3EDropdownMenu` | M4 | Survey 3 |
| 11 | FEAT-11: Multi-Tier E2E Automated Test Suite | Comprehensive opaque-box test suite across Tiers 1-4 verifying landscape rendering and overflow prevention | E2E_Track | Survey 3, User Request |
| 12 | FEAT-12: Adversarial Coverage Hardening (Tier 5) | White-box adversarial testing for edge-case screen sizes, rapid rotation, and gesture bounds | M5 | Prompt Architecture |
| 13 | FEAT-13: Verification Guide & Static Analysis | Zero `flutter analyze` warnings, manual test walkthrough documentation for device/emulator | M5 | User Request |

## Milestones
| # | Name | Scope | Dependencies | Status |
|---|------|-------|-------------|--------|
| E2E | E2E Testing Track | Design test runner, test harness, and Tiers 1-4 tests derived from user requirements; publish `TEST_READY.md` | none | DONE |
| M1 | Navigation Shell & Inset Propagation | Adaptive `NavigationRail`, `navBarHeight`/`navRailWidth` propagation in `NavigationScreen` | none | DONE |
| M2 | Miniplayer & NowPlaying Integrity | Dynamic insets, deadSpace fix, rotation resync, and 2-column landscape NowPlaying | M1 | DONE |
| M3 | Detail Screens & Adaptive Grids | Split views for Album/Artist/Playlist detail pages, responsive `AlbumsPage`/`ArtistsPage` grids | none | DONE |
| M4 | Dialogs, Onboarding & Secondary UI | Keyboard handling in `NixDialog`, `OnboardingPage` scroll hardening, dropdown/snackbar fixes | none | IN_PROGRESS |
| M5 | Final Milestone & Verification | Pass 100% of E2E tests (Tiers 1-4), Tier 5 adversarial testing, `flutter analyze`, and manual verification guide | M1, M2, M3, M4, E2E | PLANNED |

## Interface Contracts

### NavigationScreen ↔ NowPlaying
- `NavigationScreen` determines orientation mode:
  ```dart
  final bool isLandscape = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
  final double navBarHeight = isLandscape ? 0.0 : 80.0;
  final double navRailWidth = isLandscape ? 80.0 : 0.0;
  ```
- Passes `navBarHeight` and `navRailWidth` (or `isLandscape`) to `NowPlaying`:
  ```dart
  NowPlaying({
    required AnimationController animation,
    required double bottomInset,
    double navBarHeight = 80.0,
    double navRailWidth = 0.0,
    Key? key,
  })
  ```
- `NowPlaying` passes these insets to `NowPlayingController.updateDimensions(...)`:
  ```dart
  void updateDimensions({
    required Size screenSize,
    required double topInset,
    required double bottomInset,
    double navBarHeight = 80.0,
    double navRailWidth = 0.0,
  })
  ```

### NowPlayingPhysics ↔ Calculation
- In `NowPlayingPhysics.calculateAnimationData`:
  ```dart
  final double bottomOffset =
      (-navBarHeight * inverseClampedProgressValue +
          progressValue.clamp(-1, 0) * -200) -
      (bottomInset * inverseClampedProgressValue);
  ```
- In `NowPlayingPhysics.getDeadSpace`:
  ```dart
  static double getDeadSpace({required double navBarHeight, required double bottomInset}) {
    return navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;
  }
  ```

### Detail Pages ↔ Layout Contract
- Detail screens (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) check constraints:
  ```dart
  LayoutBuilder(
    builder: (context, constraints) {
      final bool isWide = constraints.maxWidth >= 600;
      if (isWide) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 320, child: HeaderPane(...)),
            Expanded(child: TrackListView(...)),
          ],
        );
      }
      return ListView(...); // standard portrait layout
    },
  )
  ```

## Code Layout
- Exclusive File Boundaries for Workers:
  - **M1 Worker**: `lib/ui/screens/navigation_screen.dart`, `lib/ui/screens/controllers/navigation_controller.dart`
  - **M2 Worker**: `lib/ui/miniplayer/now_playing.dart`, `lib/ui/miniplayer/controllers/now_playing_controller.dart`, `lib/ui/miniplayer/widgets/player_controls.dart`, `lib/ui/miniplayer/widgets/top_bar.dart`, `lib/ui/miniplayer/widgets/track_image.dart`, `lib/ui/miniplayer/widgets/track_info.dart`
  - **M3 Worker**: `lib/ui/screens/music/album_tracks_page.dart`, `lib/ui/screens/music/artist_tracks_page.dart`, `lib/ui/screens/music/playlist_view_page.dart`, `lib/ui/screens/music/albums_page.dart`, `lib/ui/screens/music/artists_page.dart`, `lib/ui/widgets/common/nix_page_header.dart`
  - **M4 Worker**: `lib/ui/widgets/dialogs/nix_dialog.dart`, `lib/ui/screens/onboarding_page.dart`, `lib/ui/miniplayer/widgets/lyrics_section.dart`, `lib/ui/widgets/common/nix_snackbar.dart`, `lib/ui/widgets/dropdown/m3e_dropdown_menu.dart`
  - **E2E Testing Track**: `test/e2e/`, `test/widgets/` (dedicated new test files)
