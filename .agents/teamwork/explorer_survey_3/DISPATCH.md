# Task Assignment: Survey Explorer 3 — Dialogs, Settings, Secondary Screens, and Test Infrastructure

## Objective
Investigate secondary UI components (Settings screen, Dialogs, bottom sheets, search screens) for landscape compatibility, as well as the existing Flutter test infrastructure, mocking setup, and analyze configuration to guide E2E testing and quality assurance.

## Required Reading
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md`
- `lib/` for Settings, Dialogs, Modals, Popups, and Sheet implementations
- `test/` directory, `pubspec.yaml`, `analysis_options.yaml`

## Scope & Focus
1. Identify all Dialogs, Modals, and Action Sheets across the app (e.g., song info dialogs, equalizer dialog, playlist creation, settings dialogs).
   - How do they behave when screen height is restricted in landscape (e.g. 360-400px height)? Do they need SingleChildScrollView or constraint adjustments to prevent RenderFlex overflow?
2. Settings screen layout:
   - Does Settings have dense lists, sub-pages, or sliders that overflow in landscape?
3. Test Infrastructure:
   - Examine existing widget tests in `test/`. How are widgets pumped and tested?
   - How are screen sizes/orientations tested in Flutter widget tests (e.g. `tester.binding.setSurfaceSize(Size(width, height))` or `tester.view.physicalSize` and `tester.view.devicePixelRatio`)?
   - What packages or test helpers exist?
   - What is the current status of `flutter analyze` and existing tests?

## Output Requirements
Write a comprehensive report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/handoff.md` with:
- Feature inventory items for Dialogs, Settings, and Test Infrastructure
- Dialog & Modal inventory and landscape risk points
- Test infrastructure assessment and recommended methodology for automated landscape testing across multiple aspect ratios/resolutions


## 2026-11-03T18:53:53Z
You are Survey Explorer 3. Your task is to investigate secondary UI components (Dialogs, Modals, Settings) and existing Flutter test infrastructure/rules in the Nix music application.

Read the authoritative user request at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md`

Read your specific assignment at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/DISPATCH.md`

Your working directory is:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/`

Maintain your `progress.md` in your working directory with `Last visited:` timestamps.
Write your final survey report to:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/handoff.md`

When complete, notify your parent orchestrator via `send_message`.
