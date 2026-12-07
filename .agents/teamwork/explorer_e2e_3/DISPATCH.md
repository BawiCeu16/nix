# Task Assignment: E2E Explorer 3 — Tier 3 Cross-Feature & Tier 4 Real-World Workflows & Test Infra

## Objective
Design the test architecture, test harness (`test/e2e/e2e_test_harness.dart`), Tier 3 (Cross-Feature Combinations), Tier 4 (Real-World Application Scenarios), and `TEST_INFRA.md` specification.

## Required Reading
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (MANDATORY: read first)
- `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/handoff.md`

## Scope & Focus
1. Test Infra & Harness Architecture:
   - Shared test helper that initializes Hive, sets up all 8 application providers, and wraps widgets with `MaterialApp`.
   - Reusable orientation switching and resolution assertion helpers.
2. Tier 3 Cross-Feature Interactions (Pairwise combinations):
   - Audio playing in background while switching tabs via NavigationRail.
   - NowPlaying sheet expansion while device rotates from portrait to landscape.
   - Opening sleep timer dialog or track menu while NowPlaying is active in landscape.
   - Reordering queue items in landscape while track changes.
3. Tier 4 Real-World Application Scenarios (>=5 complex user workflows):
   - Scenario 1: New user onboarding in landscape -> lands on Home -> plays track -> verifies miniplayer.
   - Scenario 2: Search for track in landscape -> open track menu -> add to playlist -> verify dialog without overflow.
   - Scenario 3: Navigate to Albums in landscape -> inspect grid layout -> click album -> view split layout -> play album.
   - Scenario 4: Full playback control in landscape NowPlaying -> seek slider -> toggle shuffle/repeat -> open queue -> collapse.
   - Scenario 5: Settings customization in landscape -> change appearance/theme -> check haptics/gestures -> return to main.
4. Structure and draft `TEST_INFRA.md` template.

## Output Requirements
Write a comprehensive report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/handoff.md`.
Maintain `progress.md` in your directory. Notify parent when complete.

## 2026-11-03T19:08:22Z
[Message] sender=ee474c51-e418-4c8e-b083-ff47dc297ec8 priority=MESSAGE_PRIORITY_HIGH
You are E2E Explorer 3. Your task is to design the test harness architecture, Tier 3 Cross-Feature Combinations, Tier 4 Real-World Application Scenarios, and draft TEST_INFRA.md for the Nix music application in landscape orientation.

Read the authoritative user request at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md`

Read the master project plan at:
`/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md`

Read your specific assignment at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/DISPATCH.md`

Your working directory is:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/`

Maintain your `progress.md` in your working directory with `Last visited:` timestamps.
Write your final report to:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_3/handoff.md`

When complete, notify your parent orchestrator via `send_message`.
