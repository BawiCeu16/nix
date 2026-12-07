# BRIEFING — 2026-11-08T17:52:00Z

## Mission
Milestone 4 Remediation Worker: Implement unified scrollable architecture and dynamic margin/height calculation in `lib/ui/widgets/dialogs/nix_dialog.dart` and responsive height clamping and layout in `lib/ui/miniplayer/widgets/lyrics_section.dart`.

## 🔒 My Identity
- Archetype: worker
- Roles: implementer, qa
- Working directory: /home/edwardbawiceu/development/flutter/projects/nix
- State folder: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m4_r2
- Original parent: 5f78fc2a-5d67-4b00-9eca-3398213fa40e
- Milestone: Milestone 4 Remediation

## 🔒 Key Constraints
- Exclusive write ownership: `lib/ui/widgets/dialogs/nix_dialog.dart` and `lib/ui/miniplayer/widgets/lyrics_section.dart` ONLY.
- DO NOT CHEAT: Genuine implementations only. No hardcoding test results or facade implementations.
- Retain all Material 3 tokens, rounded corners (28px), RepaintBoundary, SafeArea, AnimatedPadding, and PopScope in NixDialog.
- All verification tests and `flutter analyze` must pass with 0 issues.

## Current Parent
- Conversation ID: 5f78fc2a-5d67-4b00-9eca-3398213fa40e
- Updated: not yet

## Task Summary
- **What to build**:
  1. `lib/ui/widgets/dialogs/nix_dialog.dart`: Unified SingleChildScrollView, dynamic margin calculation based on availableHeight (screen height minus keyboard viewInsets), dynamic maxDialogHeight clamping, constrained styling for title and artwork when availableHeight < 240px.
  2. `lib/ui/miniplayer/widgets/lyrics_section.dart`: Dynamic listMaxHeight calculation in `_showSearchResultsDialog` inside route Builder, responsive side-by-side or stacked TextFields with `textInputAction` and `onSubmitted` in `_showManualSearchDialog`.
- **Success criteria**:
  - `flutter analyze` 0 issues.
  - `TC-CORNER-KEYBOARD-07` passes with 0 overflow.
  - Area 2 (7 tests) pass.
  - challenger_m4_dialog_stress_test.dart (23 tests) pass.
  - test/widget_test.dart & test/widgets/ (24 tests) pass.
  - tier1_feature_coverage_test (Feature 11|12) pass.
  - tier2_boundary_corner_test (38 tests) pass.
  - full test/e2e/ suite passes.
- **Interface contracts**: PROJECT.md
- **Code layout**: PROJECT.md

## Change Tracker
- **Files modified**: None yet
- **Build status**: Untested
- **Pending issues**: None

## Quality Status
- **Build/test result**: Not run yet
- **Lint status**: Clean
- **Tests added/modified**: None (tests are read-only)

## Loaded Skills
- None explicitly required

## Key Decisions Made
- [TBD]

## Artifact Index
- handoff.md — Final handoff report
