# Sub-Orchestrator Assignment: E2E Testing Track

## Mission
Design, implement, and verify a comprehensive, opaque-box, requirement-driven E2E test suite for the Nix music application in landscape orientation across Tiers 1-4, publishing `TEST_READY.md` upon completion.

## Required Reading
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (authoritative user requirements)
- `/home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md` (project architecture and feature inventory)
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/handoff.md` (test harness blueprint and methodology)

## Principles & Methodology
- Opaque-box & Requirement-driven: Derive test cases from `ORIGINAL_REQUEST.md` and user-facing specifications, not internal implementation details.
- Progressive testability: Tests must give clear pass/fail signals.
- Test Case Design (4-tier):
  - Tier 1: Feature Coverage (>=5 test cases per feature across Navigation, Home, Search, Library, Settings, Player, Dialogs in landscape).
  - Tier 2: Boundary & Corner Cases (>=5 test cases per feature covering compact phone landscape 640x360, standard iPhone 844x390, Android 915x412, tablet 1280x800; zero-margin insets, rapid orientation switching, software keyboard insets).
  - Tier 3: Cross-Feature Combinations (Pairwise coverage: playing audio while navigating via rail; sheet expansion during rotation; opening dialogs with active playback).
  - Tier 4: Real-World Application Scenarios (>=5 full user flows: onboarding -> library browse -> album select -> play -> queue view -> sleep timer dialog).
  - Total minimum: ~11 × N + max(5, N ÷ 2) test cases.

## Key Deliverables
1. `TEST_INFRA.md` at project root using the standard template.
2. Automated test suite files under `test/widgets/` and `test/e2e/` using `tester.view.physicalSize` and provider test harness.
3. `TEST_READY.md` at project root with test runner command, coverage table, and feature checklist.

## Subagent Workflow
As a sub-orchestrator, decompose or execute via the iteration loop (Explorer -> Worker -> Reviewer -> Challenger -> Auditor gate cycle).
For test implementation, you may spawn `teamwork_test_writer` or `teamwork_worker`.
Report progress back to your parent orchestrator (`ee474c51-e418-4c8e-b083-ff47dc297ec8`).
