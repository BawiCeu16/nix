# BRIEFING — 2026-11-08T17:45:00Z

## Mission
Analyze compatibility and test failure on TC-CORNER-KEYBOARD-07, inspect secondary UI components for keyboard inset/overflow risks, and define a comprehensive verification command suite and acceptance criteria.

## 🔒 My Identity
- Archetype: explorer
- Roles: Compatibility & Test Explorer (explorer_m4_r2_3)
- Working directory: /home/edwardbawiceu/development/flutter/projects/nix
- State folder: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/
- Original parent: 5f78fc2a-5d67-4b00-9eca-3398213fa40e
- Milestone: Milestone 4 R2

## 🔒 Key Constraints
- Read-only investigation — do NOT implement
- Analyze TC-CORNER-KEYBOARD-07 in tier2_boundary_corner_test.dart and related tests
- Inspect onboarding_page.dart, nix_snackbar.dart, m3e_dropdown_menu.dart for keyboard inset/overflow risks
- Formulate verification command suite & acceptance criteria for remediation Worker
- Output handoff report to .agents/teamwork/explorer_m4_r2_3/handoff.md

## Current Parent
- Conversation ID: 5f78fc2a-5d67-4b00-9eca-3398213fa40e
- Updated: 2026-11-08T17:42:20Z

## Investigation State
- **Explored paths**:
  - `test/e2e/tier2_boundary_corner_test.dart` (TC-CORNER-KEYBOARD-01..07, TC-CORNER-DIALOG-01..06)
  - `test/widgets/challenger_m4_dialog_stress_test.dart` (23 test cases)
  - `test/e2e/tier1_feature_coverage_test.dart` (Feature 11, Feature 12)
  - `test/e2e/tier3_cross_feature_test.dart` (E2E-T3-05)
  - `lib/ui/widgets/dialogs/nix_dialog.dart` (root cause identified)
  - `lib/ui/widgets/dialogs/playlist_dialogs.dart`
  - `lib/ui/widgets/dialogs/track_info_dialog.dart`
  - `lib/ui/widgets/dialogs/sleep_timer_dialog.dart`
  - `lib/ui/miniplayer/widgets/lyrics_section.dart`
  - `lib/ui/screens/onboarding_page.dart`
  - `lib/ui/screens/controllers/onboarding_controller.dart`
  - `lib/ui/widgets/common/nix_snackbar.dart`
  - `lib/ui/screens/settings/appearance_settings_page.dart` & `library_settings_page.dart` (M3EDropdownMenu)
- **Key findings**:
  1. Root cause of `TC-CORNER-KEYBOARD-07` failure and 7 Challenger stress test failures is `NixDialog` placing a fixed 56px (or 76px) title header row outside `SingleChildScrollView` alongside rigid 16px vertical margins inside a container constrained to 40px total height by 280px keyboard insets at 960x320 ($40 - 32 = 8$ px available, $56 - 8 = 48$ px bottom RenderFlex overflow).
  2. Single point of failure: all modal dialogs in Nix route through `NixDialog.show()`. Wrapping the entire dialog content (title + children) inside `SingleChildScrollView` and dynamically tuning vertical margins and `maxDialogHeight` based on `availableHeight` completely eliminates the overflow across all dialogs.
  3. Secondary UI analysis:
     - `OnboardingPage`: Safe from overflow under tested insets (220px on 640x360). Recommend reducing page indicator padding when available vertical height $< 200$ px as defensive hardening.
     - `NixSnackBar`: Safe; uses `mediaQuery.padding.bottom` to dock cleanly without keyboard overlap clipping, horizontal max-width 480px, passes `TC-CORNER-INSET-06` and `E2E-T3-05`.
     - `M3EDropdownMenu`: Safe; clamped to `(0.42 * height).clamp(160, 350)` with `ExpandDirection.auto`; no virtual keyboard present on settings pages.
     - `lyrics_section.dart`: `listMaxHeight` clamped to `(0.45 * height).clamp(160, 350)`. Should be hardened to deduct `viewInsets.bottom`.
- **Unexplored areas**: None.

## Key Decisions Made
- Formulate concrete code replacement blueprints for `lib/ui/widgets/dialogs/nix_dialog.dart` and `lib/ui/miniplayer/widgets/lyrics_section.dart`.
- Formulate complete multi-tier verification command suite and acceptance criteria for worker_m4_r2.

## Artifact Index
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/DISPATCH.md — Dispatch log
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/BRIEFING.md — Persistent context & memory
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/progress.md — Progress & heartbeat
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/handoff.md — Final handoff report
