# Task Assignment: Survey Explorer 2 — Miniplayer and NowPlaying Architecture & Integrity

## Objective
Deeply investigate the Miniplayer and NowPlaying components in the Nix music application, their gesture recognizers, sheet physics, animations, controllers, state management, and layout scaling behavior across orientations.

## Required Reading
- `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md` (specifically R3: Preservation of Miniplayer and NowPlaying Core Foundation)
- Source files for Miniplayer and NowPlaying (e.g., in `lib/widgets/player/`, `lib/screens/player/`, or wherever they are located)

## Scope & Focus
1. Identify the exact file structure, classes, controllers, and physics models powering Miniplayer and NowPlaying (e.g. draggable scrollable sheet, sliding up panel, custom physics, gesture recognizers, animation controllers).
2. Detail how the transition between collapsed Miniplayer and expanded NowPlaying works (heights, constraints, drag physics, snaps).
3. Analyze how Miniplayer and NowPlaying behave in landscape:
   - What happens to the Miniplayer width/position when a side navigation rail is present vs bottom navigation?
   - How does the expanded NowPlaying view fit on a short height landscape screen? (e.g., two-column layout: album art + title/controls on left, lyrics/queue/waveform on right).
   - What core mechanics MUST be preserved verbatim (gesture detectors, velocity calculations, spring physics, callbacks)?
4. Enumerate potential failure modes and RenderFlex overflow risks in landscape orientation.

## Output Requirements
Write a comprehensive report to `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_2/handoff.md` with:
- Feature inventory items related to Player/Miniplayer
- Detailed architecture map of Miniplayer & NowPlaying
- Core invariant checklist (gestures, physics, controllers) that must remain untouched or preserved
- Concrete landscape adaptation strategy for NowPlaying & Miniplayer


## 2026-11-03T18:53:47Z
You are Survey Explorer 2. Your task is to deeply investigate the Miniplayer and NowPlaying architecture, gesture mechanics, sheet physics, animations, and controller integrity for responsive landscape support in the Nix music application.

Read the authoritative user request at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md`

Read your specific assignment at:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_2/DISPATCH.md`

Your working directory is:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_2/`

Maintain your `progress.md` in your working directory with `Last visited:` timestamps.
Write your final survey report to:
`/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_2/handoff.md`

When complete, notify your parent orchestrator via `send_message`.
