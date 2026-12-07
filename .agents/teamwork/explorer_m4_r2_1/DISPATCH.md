# Dispatch — Explorer M4 R2 1
Role: Milestone 4 Remediation Explorer 1 (NixDialog Layout & Header Architecture)
Milestone: M4_Dialogs_Secondary Iteration 2
Parent: Orchestrator


## 2026-11-08T17:27:20Z
You are explorer_m4_r2_1, Milestone 4 R2 NixDialog Layout Explorer.
Your state folder: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_1/
Project root & working directory: /home/edwardbawiceu/development/flutter/projects/nix

Read these essential files:
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md
- /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md
- /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/orchestrator/DEAD_ENDS.md
- Reviewer 1 Handoff: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/reviewer_m4_1/handoff.md
- Challenger 1 Handoff: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m4_1/handoff.md

Failure Context:
Milestone 4 Iteration 1 Gate failed due to test `TC-CORNER-KEYBOARD-07: Extreme keyboard squeeze (280px insets on 960x320)` in `test/e2e/tier2_boundary_corner_test.dart`.
In `lib/ui/widgets/dialogs/nix_dialog.dart`:
- Container vertical margin is a fixed `const EdgeInsets.symmetric(horizontal: 24, vertical: 16)` (32px vertical).
- The dialog title/header row is rendered outside the `SingleChildScrollView` inside a non-flexible `Column`, requiring 56px minimum.
- When `viewInsets.bottom` is 280px on a 320px high screen, remaining height after margin is `(320 - 280) - 32 = 8px`. The 56px header overflows the available 8px by exactly 48px, causing `FlutterError: A RenderFlex overflowed by 48 pixels on the bottom.`

Your mission:
1. Thoroughly investigate `lib/ui/widgets/dialogs/nix_dialog.dart`.
2. Design a robust architectural layout strategy that:
   - Eliminates RenderFlex overflows under severe software keyboard insets (220px to 280px) and extreme landscape viewports (640x360, 960x320, 800x300).
   - Dynamically calculates available vertical height (`final availableHeight = mediaQuery.size.height - mediaQuery.viewInsets.bottom`).
   - Adjusts dialog container vertical margin when keyboard is active in landscape (e.g., reducing vertical margin from 16 to 4 or dynamic padding).
   - Wraps the entire dialog body (or title + children) in a scrollable structure (`SingleChildScrollView` or `CustomScrollView`), or makes the header flexible/compact so that when height is constrained, everything fits or scrolls smoothly without overflowing.
   - Preserves all styling, rounded corners (`BorderRadius.circular(28)`), `RepaintBoundary`, `SafeArea`, `AnimatedPadding`, dialog actions, and Material 3 theme colors.
3. Formulate line-by-line, concrete code recommendations for `lib/ui/widgets/dialogs/nix_dialog.dart`.
4. DO NOT implement code directly. Write your comprehensive analysis and exact recommendations to:
   `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_1/handoff.md`.
5. Send a message to orchestrator when complete.


## 2026-11-08T17:33:42Z
**Context**: Server restart recovery
**Content**: Background tasks were paused due to server restart. Please resume your exploration of NixDialog layout and header architecture, design the concrete remediation strategy for TC-CORNER-KEYBOARD-07, and deliver your handoff.md.
**Action**: Continue execution and notify orchestrator when handoff.md is ready.


## 2026-11-08T17:42:20Z
**Context**: Post-restart continuation
**Content**: System restarted. Please complete writing your handoff.md with concrete remediation recommendations.
**Action**: Finish handoff.md and send completion message to orchestrator.
