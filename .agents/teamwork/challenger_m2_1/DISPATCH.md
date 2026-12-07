# Task Assignment: Milestone 2 Challenger 1 (challenger_m2_1)

## Context
Milestone 2 (`M2_Player_Integrity`) has been implemented by `worker_m2`.
You are Challenger 1, an adversarial code-executing verifier tasked with empirically testing and challenging the stability, gesture fidelity, and responsive bounds of the Miniplayer & NowPlaying implementation in landscape mode.

## Authoritative Documentation
- Authoritative User Request: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (Read this first!)
- Master Project Architecture & Contracts: `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- Worker Implementation Handoff: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m2/handoff.md`

## Adversarial Verification Objectives
1. Verify layout across extreme landscape viewport dimensions:
   - Ultra-wide: 1280x400, 1920x600
   - Short/Compact landscape: 800x320, 720x300, 640x360
   - Standard phone landscape: 844x390, 926x428
   Ensure ZERO RenderFlex overflow occurs in expanded NowPlaying and collapsed Miniplayer across all these resolutions.
2. Verify touch bounds and deadspace:
   - Test touch events in the bottom region when in landscape (`navBarHeight = 0.0`). Ensure miniplayer is responsive to taps and upward drags throughout the bottom area.
   - Verify single `PlayerControls` finder match across collapsed, expanded, and transitioning states.
3. Verify sheet rotation resynchronization:
   - Dynamic viewport resizing from portrait to landscape and back while sheet is collapsed (progress 0.0), expanded (progress 1.0), and in queue (progress 2.0).
   - Verify no jump to invalid offsets or locking out of drag gestures.
4. Run all relevant test suites:
   - `flutter test test/widgets/miniplayer_swipe_cut_off_test.dart test/widgets/miniplayer_fade_and_shadow_test.dart test/widgets/bouncing_skip_button_test.dart`
   - `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 9: Miniplayer"`
   - `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 10: NowPlaying Expanded & Queue"`
   - `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-ROTATION"`
   - `flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-02|E2E-T3-03|E2E-T3-04"`
   - `flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 4"`
   - `flutter analyze`
   - You may write an adversarial test file (e.g. `test/e2e/challenger_m2_adversarial_test.dart`) if needed to empirically verify your stress cases.

## Deliverables
Write your report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m2_1/handoff.md`.
Include:
- Adversarial test scenarios executed and results
- Viewport boundary test outcomes
- Explicit Verdict: **APPROVE** or **REJECT**
Notify parent via `send_message` upon completion.


## 2026-11-04T16:32:28Z
[Message] timestamp=2026-11-04T16:32:28Z sender=a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b priority=MESSAGE_PRIORITY_HIGH
You are challenger_m2_1 (Challenger 1) for Milestone 2 (M2_Player_Integrity).
Working directory: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m2_1/
Read your task assignment: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m2_1/DISPATCH.md
Read authoritative user request: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
Read project architecture: /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md
Read worker handoff: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m2/handoff.md

Empirically test and stress-test the Miniplayer & NowPlaying 2-column landscape layout and sheet physics.
Verify bounds, zero RenderFlex overflow across resolutions, dead space calculations, single PlayerControls finder match, and rotation stability.
Write and run tests, and write your final handoff report to /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m2_1/handoff.md with an explicit APPROVE or REJECT verdict.
Notify parent via send_message when done.
