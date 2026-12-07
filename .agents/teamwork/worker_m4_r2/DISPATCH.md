## 2026-11-08T17:50:50Z

You are worker_m4_r2, Milestone 4 Remediation Worker.
Your state folder: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m4_r2/
Project root & working directory: /home/edwardbawiceu/development/flutter/projects/nix

MANDATORY INTEGRITY WARNING:
DO NOT CHEAT. All implementations must be genuine. DO NOT hardcode test results, create dummy/facade implementations, or circumvent the intended task. A teamwork_auditor will independently verify your work. Integrity violations WILL be detected and your work WILL be rejected.

Read these essential files:
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
- /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/orchestrator/DEAD_ENDS.md
- Explorer 1 Report: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_1/handoff.md
- Explorer 2 Report: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_2/handoff.md
- Explorer 3 Report: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_3/handoff.md

Your exclusive write ownership:
- lib/ui/widgets/dialogs/nix_dialog.dart
- lib/ui/miniplayer/widgets/lyrics_section.dart

Your implementation tasks:
1. In `lib/ui/widgets/dialogs/nix_dialog.dart`:
   Implement the unified scrollable architecture and dynamic margin/height calculation formulated by Explorer 1 (§4.2):
   - Calculate `availableHeight = mediaQuery.size.height - mediaQuery.viewInsets.bottom`.
   - Calculate dynamic vertical/horizontal margins (`verticalMargin: isKeyboardActive ? (availableHeight < 150 ? 4.0 : 8.0) : 16.0`).
   - Clamp `maxDialogHeight` dynamically based on available height.
   - Wrap the entire dialog content (header row + children) inside a single `SingleChildScrollView(physics: const BouncingScrollPhysics())`.
   - Adapt title styling and artwork sizing when `isConstrained` (`availableHeight < 240`).
   - Retain all Material 3 tokens, rounded corners (`28px`), `RepaintBoundary`, `SafeArea`, `AnimatedPadding`, and `PopScope`.

2. In `lib/ui/miniplayer/widgets/lyrics_section.dart`:
   Implement the dynamic height clamping and responsive layout formulated by Explorer 2 (§4.2):
   - In `_showSearchResultsDialog`: compute `availableHeight` dynamically inside a route `Builder`, clamping `listMaxHeight` to `min(350.0, max(minClamped, availableHeight * 0.48))` without rigid 160px floors.
   - In `_showManualSearchDialog`: adapt dual `TextField`s to side-by-side on wide screens (>= 480px) or compact stack on narrow screens, adding `textInputAction` and `onSubmitted` handlers so users can trigger search via keyboard IME.

3. Verification requirements:
   - Run `flutter analyze` — MUST be 0 issues repo-wide.
   - Run `flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-KEYBOARD-07"` — MUST pass with 0 layout exceptions.
   - Run `flutter test test/e2e/tier2_boundary_corner_test.dart --name "Area 2"` — all 7 tests MUST pass.
   - Run `flutter test test/widgets/challenger_m4_dialog_stress_test.dart` — all 23 tests MUST pass.
   - Run `flutter test test/widget_test.dart test/widgets/` — all 24 baseline tests MUST pass.
   - Run `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 11|Feature 12"` — all tests MUST pass.
   - Run `flutter test test/e2e/tier2_boundary_corner_test.dart` — all 38 tests MUST pass.
   - Run `flutter test test/e2e/` — full E2E suite MUST pass.

4. Deliver your handoff report to:
   `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/worker_m4_r2/handoff.md`.
5. Send a message to orchestrator upon completion.
