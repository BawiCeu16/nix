# Task Assignment: Milestone 3 Explorer 1 (explorer_m3_1)

## Context
You are Explorer 1 for Milestone 3 (`M3_Screens_Grids`).
Milestones 1 & 2 are complete. You are investigating FEAT-06 (Detail Screens Split Views) specifically for `AlbumTracksPage` and `PlaylistViewPage`.

## Authoritative Documentation
- Authoritative User Request: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (Read this first!)
- Master Project Architecture & Contracts: `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- Test Infrastructure: `/home/edwardbawiceu/development/flutter/projects/nix/TEST_INFRA.md`
- Existing E2E Tests:
  - `test/e2e/tier1_feature_coverage_test.dart` (Feature 6: Detail Screens Split Views, `T1-DETAIL-01` through `T1-DETAIL-05`)
  - `test/e2e/tier2_boundary_corner_test.dart`
  - `test/e2e/tier3_cross_feature_test.dart`
  - `test/e2e/tier4_real_world_scenarios_test.dart` (Scenario 2: Album Detail Navigation in Landscape)

## Files to Investigate
1. `lib/ui/screens/music/album_tracks_page.dart`
2. `lib/ui/screens/music/playlist_view_page.dart`
3. Any header or sub-widgets they employ (e.g. `nix_page_header.dart`, track list tiles, slivers)

## Investigation Objectives
1. Read the code of `AlbumTracksPage` and `PlaylistViewPage`. Understand current sliver / scroll layout.
2. In landscape mode (`screenSize.width > screenSize.height`):
   - How should the layout branch into a 2-column split view?
   - Left column: Album/Playlist cover art, title, artist/creator, total duration/track count, Play All / Shuffle buttons.
   - Right column: Scrollable tracklist (e.g. `ListView.builder` or `CustomScrollView`).
   - How does scrolling behave so that scrolling the tracklist does not push the artwork off-screen or cause `RenderFlex` overflows on short screens (e.g. 844x390, 800x320)?
   - How should bottom insets (miniplayer clearance when collapsed, `navBarHeight = 0.0`) be handled?
3. Review E2E tests:
   - Run or inspect `test/e2e/tier1_feature_coverage_test.dart --name "Feature 6: Detail Screens Split Views"`
   - Run or inspect `test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 2"`
   - Identify what assertions they enforce (e.g., artwork center.dx vs tracklist center.dx, widget finders).
4. Propose concrete, robust implementation blueprint for `worker_m3`.

## Deliverables
Write your exploration report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/handoff.md`.
Include:
- Observation (current code structure, sliver behaviors, test requirements)
- Logic Chain (exact layout architecture for landscape split view)
- Implementation recommendations (widget structure, flex ratios, scrolling configuration, padding/insets)
- Invalidation conditions and caveats
Notify parent via `send_message` when done.

## 2026-11-04T16:53:14Z
From: a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b
Content: You are explorer_m3_1 (Explorer 1) for Milestone 3 (M3_Screens_Grids).
Working directory: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/
Read your task assignment: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/DISPATCH.md
Read authoritative user request: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
Read project architecture: /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md

Investigate FEAT-06 Detail Screens Split Views for AlbumTracksPage (lib/ui/screens/music/album_tracks_page.dart) and PlaylistViewPage (lib/ui/screens/music/playlist_view_page.dart).
Inspect test expectations in test/e2e/tier1_feature_coverage_test.dart (Feature 6) and test/e2e/tier4_real_world_scenarios_test.dart (Scenario 2).
Write your report to /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_1/handoff.md.
Notify parent via send_message when done.

## 2026-11-04T17:05:10Z
From: a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b
Content: **Context**: Milestone 3 Exploration (AlbumTracksPage & PlaylistViewPage)
**Content**: Status check: Explorers 2 & 3 have delivered their handoffs for ArtistTracksPage and FEAT-07 grids/headers. Please provide your current progress and ETA on the exploration report for AlbumTracksPage and PlaylistViewPage.
**Action**: Reply with your current status or finalize and deliver handoff.md.
