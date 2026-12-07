# Task Assignment: Milestone 3 Explorer 2 (explorer_m3_2)

## Context
You are Explorer 2 for Milestone 3 (`M3_Screens_Grids`).
Milestones 1 & 2 are complete. You are investigating FEAT-06 (Detail Screens Split Views) specifically for `ArtistTracksPage`.

## Authoritative Documentation
- Authoritative User Request: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (Read this first!)
- Master Project Architecture & Contracts: `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- Test Infrastructure: `/home/edwardbawiceu/development/flutter/projects/nix/TEST_INFRA.md`
- Existing E2E Tests:
  - `test/e2e/tier1_feature_coverage_test.dart` (Feature 6: Detail Screens Split Views, specifically `T1-DETAIL-03`)
  - `test/e2e/tier2_boundary_corner_test.dart`
  - `test/e2e/tier3_cross_feature_test.dart`
  - `test/e2e/tier4_real_world_scenarios_test.dart` (Scenario 3: Artist Page & Grid Browsing)

## Files to Investigate
1. `lib/ui/screens/music/artist_tracks_page.dart`
2. Associated widgets (artist hero image, header actions, album horizontal carousels or track sections if present)

## Investigation Objectives
1. Read the code of `ArtistTracksPage`. Understand current layout and slivers (e.g. `SliverAppBar`, hero circular avatar or banner, popular tracks list).
2. In landscape mode (`screenSize.width > screenSize.height`):
   - How should the layout branch into a 2-column split view?
   - Left column: Artist avatar/image, artist name, track/album count, Play / Shuffle buttons.
   - Right column: Scrollable list of tracks / albums.
   - How does scrolling behave to prevent header clipping or overflow on compact landscape displays (844x390, 800x320)?
   - How should miniplayer bottom insets and NavigationRail leading insets be handled?
3. Review E2E tests:
   - Check `T1-DETAIL-03` in `test/e2e/tier1_feature_coverage_test.dart`
   - Check `Scenario 3` in `test/e2e/tier4_real_world_scenarios_test.dart`
4. Formulate an exact implementation recommendation for `worker_m3`.

## Deliverables
Write your exploration report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_2/handoff.md`.
Include:
- Observation (current layout, sliver architecture, test assertions)
- Logic Chain (responsive split view structure in landscape)
- Implementation blueprint for `worker_m3`
- Invalidation conditions
Notify parent via `send_message` when done.
