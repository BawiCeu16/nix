# Dispatch: worker_m2

## Mission
Implement Milestone 2 (`M2_Player_Integrity`):
- **FEAT-03**: Miniplayer Inset & DeadSpace Fix in `NowPlayingPhysics` and `NowPlayingController`
- **FEAT-04**: Sheet Rotation Resynchronization in `NowPlayingController.updateDimensions`
- **FEAT-05**: 2-Column Expanded NowPlaying in Landscape in `NowPlaying` and child widgets

## Working Directory
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m2/`

## Exclusive File Ownership
You exclusively own and may edit:
- `lib/ui/miniplayer/now_playing.dart`
- `lib/ui/miniplayer/controllers/now_playing_controller.dart`
- `lib/ui/miniplayer/widgets/player_controls.dart`
- `lib/ui/miniplayer/widgets/top_bar.dart`
- `lib/ui/miniplayer/widgets/track_image.dart`
- `lib/ui/miniplayer/widgets/track_info.dart`
Do NOT modify files outside this list.

## Key Inputs to Read
- Authoritative User Request: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md`
- Master Project Architecture & Contracts: `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- Test Infrastructure: `/home/edwardbawiceu/development/flutter/projects/nix/TEST_INFRA.md`
- Test Readiness: `/home/edwardbawiceu/development/flutter/projects/nix/TEST_READY.md`
- Explorer 1 Report (FEAT-03 Insets & DeadSpace): `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_1/handoff.md`
- Explorer 2 Report (FEAT-04 Rotation Resynchronization): `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_2/handoff.md`
- Explorer 3 Report (FEAT-05 2-Column Landscape Player): `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_3/handoff.md`

## Mandatory Integrity Warning
> DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

## Detailed Requirements

### 1. FEAT-03: Miniplayer Insets & DeadSpace Fix
- In `lib/ui/miniplayer/controllers/now_playing_controller.dart`:
  - Parameterize `NowPlayingPhysics.calculateAnimationData` with `double navBarHeight = 80.0` (default 80.0 preserves existing callers).
  - Add `NowPlayingPhysics.getDeadSpace({required double navBarHeight, required double bottomInset}) => navBarHeight > 0 ? (navBarHeight + bottomInset) : bottomInset;`
  - In `NowPlayingController`, add `double navBarHeight = 80.0`, `double navRailWidth = 0.0`.
  - Replace static `NowPlayingPhysics.deadSpace` in pointer and drag event handlers (`onPointerDown`, `onPointerMove`, `onVerticalDragUpdate`, `onHorizontalDragUpdate`) with dynamic getter `deadSpace`.
  - In `isInsideMiniplayer`, account for `navRailWidth` in `left: navRailWidth + hPadding`.
- In `lib/ui/miniplayer/now_playing.dart`:
  - Forward `widget.navBarHeight` and `widget.navRailWidth` in `didChangeDependencies` and `didUpdateWidget` to `_controller.updateDimensions(...)`.

### 2. FEAT-04: Sheet Rotation Resynchronization
- In `NowPlayingController.updateDimensions(...)`:
  - When screen height changes, resynchronize `offset = _sheetAnimation.value * maxOffset`.
  - If `isFingerDown`, scale `prevOffset = (prevOffset / oldMaxOffset) * maxOffset` and `startY = (startY / oldMaxOffset) * maxOffset`; otherwise set `prevOffset = offset`.
  - Reset `velocity = VelocityTracker.withKind(PointerDeviceKind.touch)` upon dimension change to discard cross-orientation velocity spikes.
  - When screen width changes, resynchronize horizontal swipe `sOffset = sAnim.value * sMaxOffset` and scale `sPrevOffset` if horizontal swipe is active.
  - In `onPointerDown`, re-anchor `offset = _sheetAnimation.value * maxOffset` and `prevOffset = offset` to smoothly intercept mid-flight animations.
  - In `snap(...).then(...)`, re-anchor `offset = _sheetAnimation.value * maxOffset` and `prevOffset = offset`.

### 3. FEAT-05: 2-Column Expanded NowPlaying in Landscape
- In `lib/ui/miniplayer/now_playing.dart`:
  - Detect orientation: `final bool isLandscape = screenSize.width > screenSize.height;`.
  - When `!isLandscape || data.clampedProgress <= 0.0`: retain the existing portrait/collapsed miniplayer layout verbatim.
  - When `isLandscape && data.clampedProgress > 0.0`: render an adaptive 2-column split layout inside the expanded sheet:
    - **Left Column** (`flex: ~42-44`): Scaled `TrackImage` with Sleep Timer & Up Next chips.
    - **Right Column** (`flex: ~56-58`): Compact `TopBar` (snap to mini, title, more menu), `TrackInfo`, `PlayerControls` (slider, play/pause FAB, skip buttons), and `ActionRow` (shuffle, favorite, repeat, queue).
    - Single `PlayerControls` mounted in tree to satisfy `expect(find.byType(PlayerControls), findsOneWidget)`.
    - `QueueView` slide-up overlay on top.
  - In `TrackImage` and `PlayerControls`: support `isLandscape` parameter to render cleanly without excessive portrait offsets or horizontal center constraints.
  - Preserve ALL gesture detectors, sheet physics, velocity tracking, and controllers verbatim.

## Verification Requirements
Run and ensure 100% pass:
1. `flutter analyze lib/ui/miniplayer/`
2. `flutter test test/widgets/miniplayer_swipe_cut_off_test.dart test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/bouncing_skip_button_test.dart`
3. `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer"`
4. `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 10: NowPlaying Expanded & Queue"`
5. `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"`
6. `flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02|E2E-T3-03|E2E-T3-04"`
7. `flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"`
8. `flutter test test/widget_test.dart test/widgets/`
9. `flutter test test/e2e/challenger_m1_adversarial_test.dart test/e2e/challenger_m1_1_adversarial_test.dart`
10. `flutter analyze`

## Output Requirements
- Write your comprehensive implementation report to `handoff.md` in your working directory.
- Follow the Handoff Protocol (Observation, Logic Chain, Caveats, Conclusion, Verification Method).
- Notify the orchestrator via `send_message`.


## 2026-11-04T16:06:47Z
[Message] timestamp=2026-11-04T16:06:47Z sender=a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b priority=MESSAGE_PRIORITY_HIGH content=You are worker_m2, the implementation worker for Milestone 2 (M2_Player_Integrity).
Your working directory is /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m2/.
Read:
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m2/DISPATCH.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
- /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md
- /home/edwardbawiceu/development/flutter/projects/nix/TEST_INFRA.md
- /home/edwardbawiceu/development/flutter/projects/nix/TEST_READY.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_1/handoff.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_2/handoff.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m2_3/handoff.md

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Your exclusive files to modify:
- lib/ui/miniplayer/now_playing.dart
- lib/ui/miniplayer/controllers/now_playing_controller.dart
- lib/ui/miniplayer/widgets/player_controls.dart
- lib/ui/miniplayer/widgets/top_bar.dart
- lib/ui/miniplayer/widgets/track_image.dart
- lib/ui/miniplayer/widgets/track_info.dart

Implement:
1. FEAT-03: Miniplayer Insets & DeadSpace Fix (NowPlayingPhysics.calculateAnimationData, NowPlayingPhysics.getDeadSpace, NowPlayingController.deadSpace, isInsideMiniplayer rail clearance, NowPlaying.didUpdateWidget forwarding).
2. FEAT-04: Sheet Rotation Resynchronization in updateDimensions (offset = _sheetAnimation.value * maxOffset, prevOffset/startY scaling, velocity tracker reset, sOffset scaling, snap re-anchoring).
3. FEAT-05: 2-Column Expanded NowPlaying in Landscape (Left column: scaled TrackImage + chips; Right column: compact TopBar, TrackInfo, PlayerControls, ActionRow; single PlayerControls finder; preserve all gestures and physics).
