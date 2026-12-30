# Changelog

## v1.0.3

Update Name: v1.0.3 - Modern Back Navigation & Updater Fixes
Message: Improves system back navigation to return to Home from other tabs, and fixes Android updater ABI detection and in-app APK installation.

Changes:
- Updated system back navigation from Search, Library, and Settings roots to return to the Home tab instead of exiting immediately
- Bound `PopScope.canPop` to live `NavigationScreenController.canExitApp` state to enable native Android predictive back-to-launcher on the Home root
- Unfocused active inputs (such as the Search field) when returning to Home via system back
- Added `onStackChanged` callback tracking to `_TabRouteBackObserver` so `canExitApp` stays in sync with Home tab nested routes
- Updated predictive back arbitration test and added regression tests for Settings, Library, Search, and NowPlaying back-to-Home flows

Fixes:
- Registered `.MainActivity` (extending `AudioServiceActivity`) in `AndroidManifest.xml` so the `com.c.nix/app_updater` channel works for ABI detection and in-app APK installation while keeping background audio playback intact
- Anchored `AppReleaseInfo.selectBestApkAsset` ABI matching to exact `.apk` suffixes so prefix ABIs like `x86` or `armeabi` never match `x86_64` or `armeabi-v7a` split APKs
- Added regression tests for exact ABI matching in `app_update_service_test.dart`

## v1.0.2

Update Name: v1.0.2 - Smooth Motion & Cleanup
Message: Smooths swipe animations, fixes switch haptic timing, and cleans up repository artifacts.

Changes:
- Made release notes sections expandable with icons and item counts
- Tuned miniplayer track swipe spring to critically damped (ratio 1.0, stiffness 360)
- Switched button-triggered track skips to `trackSwipe` spring with 420ms timeout
- Clamped track swipe lift-off velocity to snap direction
- Released miniplayer edge fade without blocking track skip completion
- Widened CI `dart analyze` check to cover `lib/` and `test/`
- Added `.agents/` and `/android/build/` to `.gitignore`
- Suppressed expected deprecation notice on `DynamicColorBuilder` legacy `ColorScheme` alias
- Fixed `pubspec.yaml` description typo
- Updated `README.md` features, tech stack, sibling setup, and verification commands
- Rewrote `STRUCTURE.md` to match current `lib/` layout and modules
- Updated `T1-HOME-01` and `T1-SET-05` E2E assertions to match `nix` and `About` titles
- Updated `ADV-01` and `M3-R2` E2E tests to scroll before checking lazy lists at 300px height
- Scrolled `ADV-05` playlist track tile into view before tapping at 800x320

Fixes:
- [Nix design] Fixed list swipe-to-dismiss collapse never mounting `SizeTransition` (Gmail-style queue/playlist dismiss)
- [Nix design] Added fade-out inside list swipe collapse `SizeTransition` (Gmail-style queue/playlist dismiss)
- [Nix design] Fixed `NixSwitch` haptic firing late by triggering on visual arrival instead of spring settle (settings toggles)
- [Nix design] Added `onHorizontalDragCancel` handling to `NixSwitch` drag state tracking (settings toggles)
- [Nix design] Added regression tests for Gmail swipe collapse and prompt `NixSwitch` haptic timing
- Guarded disposed state in `NowPlayingController` track swipe callbacks
- Removed invalid `@override` on `TestCurrentMusicProvider.playPlaylist`
- Removed unused `m3e_track_tile.dart` import in `tier4_real_world_scenarios_test.dart`
- Added regression test for `NixSprings.trackSwipe` damping
- Updated `app_update_service_test.dart` for expandable release note sections
- Added `CHANGELOG.md` entries in `nix` and `nix_design`

Removed:
- `.agents/` tracked teamwork files (302 files)
- `android/build/reports/problems/problems-report.html`
- `update_settings.py`
- `lib/ui/screens/widget_catalog_page.dart`
- `PROJECT.md`
- `TEST_INFRA.md`
- `TEST_READY.md`
- `MANUAL_VERIFICATION_GUIDE.md`
