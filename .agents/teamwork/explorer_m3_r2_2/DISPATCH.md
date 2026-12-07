## 2026-11-04T17:50:04Z
You are explorer_m3_r2_2 (Milestone 3 Iteration 2 Explorer 2).
Your working directory: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_r2_2/

MANDATORY FIRST STEP:
Read /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/ORIGINAL_REQUEST.md before starting work.
Also read /home/edwardbawiceu/development/flutter/projects/nix/PROJECT.md and /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/challenger_m3_2/handoff.md.

CONTEXT & PREVIOUS GATE FAILURE:
Milestone 3 Iteration 1 gate failed due to a critical defect reported by Challenger 2 (`challenger_m3_2/handoff.md`):
- Downward playlist track reordering is broken due to a double-decrement bug between Flutter's `onReorderItem` and `MusicProvider.reorderPlaylistTracks`.
- In `lib/ui/screens/music/playlist_view_page.dart:357-369`:
  `onReorderItem` in landscape calls `_controller.reorderPlaylistTracks(..., oldIndex: oldIndex + 1, newIndex: newIndex + 1, totalTracksCount: tracks.length)`.
- In `lib/ui/screens/music/controllers/playlists_controller.dart:146-159`:
  Subtracts 1 from both: `adjustedOld = oldIndex - 1` and `adjustedNew = newIndex - 1`.
- In `lib/providers/music_provider.dart:354-363`:
  `if (oldIndex < newIndex) newIndex -= 1;` decrements `newIndex` a SECOND time!
- Because Flutter's `onReorderItem` callback has ALREADY decremented `newIndex` when `newIndex > oldIndex` (see Flutter SDK `packages/flutter/lib/src/widgets/reorderable_list.dart:1023`), `MusicProvider` decrements it again!
- Consequently:
  - Dragging any item to the bottom of an N-item list lands at index N-2 instead of N-1 (item can never be dragged to the bottom).
  - Dragging an item down past its neighbor results in a complete no-op (item removed from i and reinserted at i).
- See `test/e2e/challenger_m3_2_adversarial_test.dart` for empirical proof.

YOUR MISSION:
1. Deeply investigate the reordering flow across `lib/ui/screens/music/playlist_view_page.dart`, `lib/ui/screens/music/controllers/playlists_controller.dart`, and `lib/providers/music_provider.dart`.
2. Notice file ownership boundaries: Milestone 3 worker owns `playlist_view_page.dart`. Check whether the fix can be cleanly encapsulated inside `playlist_view_page.dart` (both portrait and landscape branches) or if `playlists_controller.dart` or `music_provider.dart` should be adjusted.
3. Formulate the exact mathematical and implementation formula for `onReorderItem` in `playlist_view_page.dart` (or controller) so both upward and downward reorders work 100% accurately without double-decrementing.
4. Verify your proposed fix against the tests in `test/e2e/challenger_m3_2_adversarial_test.dart`.
5. Document your full analysis and proposed fix in `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_r2_2/handoff.md`.
6. DO NOT write code or modify source code files. You are read-only.
7. Send your completion report to your parent (orchestrator) using `send_message`.
