# Task Assignment: Milestone 3 Worker (worker_m3)

## Context
You are the Implementation Worker for Milestone 3 (`M3_Screens_Grids`).
Milestone 1 and Milestone 2 have successfully completed and passed their iteration gates.
Your mission is to implement FEAT-06 (Detail Screens Split Views) and FEAT-07 (Adaptive Grids & Content Centering).

## Mandatory Integrity Warning
> DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

## Authoritative Documentation
- Authoritative User Request: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (Read this first!)
- Master Project Architecture & Contracts: `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- Test Infrastructure: `/home/edwardbawiceu/development/flutter/projects/nix/TEST_INFRA.md`
- Explorer Reports (Read all three before modifying code):
  - `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/handoff.md` (AlbumTracksPage & PlaylistViewPage split view blueprints, reordering index fix)
  - `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_2/handoff.md` (ArtistTracksPage split view blueprint, avatar scaling, hit-test warning fix)
  - `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_3/handoff.md` (AlbumsPage & ArtistsPage grid delegates, NixPageHeader compact mode, timer leak fix)

## Exclusive File Ownership
You have exclusive write access to:
1. `lib/ui/screens/music/albums_page.dart` (contains `AlbumsPage` and `AlbumTracksPage`)
2. `lib/ui/screens/music/artists_page.dart` (contains `ArtistsPage` and `ArtistTracksPage`)
3. `lib/ui/screens/music/playlist_view_page.dart`
4. `lib/ui/widgets/common/nix_page_header.dart`

DO NOT edit any files outside this exclusive list.

## Core Implementation Requirements
1. **`lib/ui/widgets/common/nix_page_header.dart`**:
   - Add compact mode for landscape (`mediaSize.height < 500 || (mediaSize.width > mediaSize.height && mediaSize.width >= 600)`).
   - In compact mode: effective artwork size 160.0 (or custom size if passed), padding `EdgeInsets.symmetric(vertical: 12.0)`, spacing 10.0.
   - Text overflow protection: `title` maxLines 2 with ellipsis, `subtitle` maxLines 1 with ellipsis.
   - Wrap `customArtwork` in `FittedBox(fit: BoxFit.contain)` inside `SizedBox(width: effectiveArtworkSize, height: effectiveArtworkSize)`.
2. **`lib/ui/screens/music/albums_page.dart`**:
   - In `AlbumsPage`: Replace `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, ...)` with:
     ```dart
     SliverGridDelegateWithMaxCrossAxisExtent(
       maxCrossAxisExtent: 200.0,
       childAspectRatio: 0.72,
       crossAxisSpacing: 12.0,
       mainAxisSpacing: 12.0,
     )
     ```
   - In `_AlbumTracksPageState`: Replace unmanaged `Future.delayed(150ms)` with `Timer? _cdTimer` and cancel it in `dispose()`.
   - In `AlbumTracksPage`: Add 2-column landscape split view when `constraints.maxWidth >= 600` via `LayoutBuilder`.
     - Left column: width `(constraints.maxWidth * 0.38).clamp(260.0, 320.0)`, wrapped in `SingleChildScrollView(physics: BouncingScrollPhysics())`, containing `BackButton()`, CD artwork scaled to `(constraints.maxHeight * 0.45).clamp(120.0, 200.0)`, album title, artist, total duration, `NixActionRow(playLabel: "Play", ...)`, and `NixBottomSpacer()`.
     - Vertical divider.
     - Right column: `Expanded` + `NixScrollbar` + `ListView.builder` for `M3ETrackTile` items and trailing `NixBottomSpacer()`.
3. **`lib/ui/screens/music/artists_page.dart`**:
   - In `ArtistsPage`: In landscape (`width > height`), use `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 160.0, childAspectRatio: 0.85, ...)` with dynamically calculated density and spacing. Preserve user settings in portrait.
   - In `ArtistTracksPage`: Add 2-column landscape split view when `constraints.maxWidth >= 600`.
     - Left column: width `(constraints.maxWidth * 0.38).clamp(260.0, 300.0)`, wrapped in `SingleChildScrollView`, containing `BackButton()`, circular artist avatar scaled to `(constraints.maxHeight * 0.38).clamp(90.0, 150.0)`, artist name, track count, `NixActionRow(playLabel: "Play", ...)`, and `NixBottomSpacer()`.
     - Right column: `Expanded` + `NixScrollbar` + `ListView.builder` for `M3ETrackTile` items and trailing `NixBottomSpacer()`.
4. **`lib/ui/screens/music/playlist_view_page.dart`**:
   - Add 2-column landscape split view when `constraints.maxWidth >= 600`.
     - Left column: playlist cover art, title, track count, `NixActionRow(playLabel: "Play", ...)`, and `NixBottomSpacer()`, wrapped in `SingleChildScrollView`.
     - Right column: `Expanded` + `ReorderableListView.builder` with `footer: const NixBottomSpacer()`.
     - Critical: when calling `_controller.reorderPlaylistTracks(context, widget.playlistId, oldIndex + 1, newIndex + 1, ...)`, pass `oldIndex + 1` and `newIndex + 1` to compensate for the controller's internal 1-based index expectation in landscape.

## Verification Requirements
You MUST execute all the following verification commands and include their exact output in your report:
1. `flutter analyze lib/ui/screens/music/ lib/ui/widgets/common/nix_page_header.dart`
2. `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 6"`
3. `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 7"`
4. `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 8"`
5. `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-CARDINALITY-01|TC-CORNER-CARDINALITY-06"`
6. `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-DIALOG-06|RES-07"`
7. `flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 2|Scenario 3"`
8. `flutter test test/widget_test.dart test/widgets/`
9. `flutter analyze`

## Deliverables
Write your handoff report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m3/handoff.md`.
Include:
- Observation (initial defects, test failures before fix, and post-fix outcomes)
- Logic Chain (responsive architecture, layout calculations, and boundary protection)
- Caveats
- Conclusion
- Verification Method (all command logs)
Notify parent via `send_message` upon completion.


## 2026-11-04T17:08:53Z
You are worker_m3 (Milestone 3 Implementer).
Working directory: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m3/
Read your task assignment: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m3/DISPATCH.md
Read authoritative user request: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
Read project architecture: /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md
Read explorer reports:
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/handoff.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_2/handoff.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_3/handoff.md

Implement FEAT-06 Detail Screens Split Views and FEAT-07 Adaptive Grids & Content Centering across your 4 assigned files:
1. lib/ui/screens/music/albums_page.dart
2. lib/ui/screens/music/artists_page.dart
3. lib/ui/screens/music/playlist_view_page.dart
4. lib/ui/widgets/common/nix_page_header.dart

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Run all required tests and static analysis, and deliver your handoff report to /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m3/handoff.md.
Notify parent via send_message when done.
