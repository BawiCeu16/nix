# BRIEFING — 2026-11-04T17:55:00Z

## Mission
Investigate nested NestedScrollView defect in playlist_view_page.dart, analyze Album/Artist page reference architectures, and design clean single-scroll refactoring to resolve StackOverflowError in ADV-02.

## 🔒 My Identity
- Archetype: explorer
- Roles: investigation, synthesis
- Working directory: /home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m3_r2_1
- Original parent: a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b
- Milestone: m3_r2

## 🔒 Key Constraints
- Read-only investigation — do NOT implement
- Do NOT write code or modify source code files
- Document findings and refactoring strategy in handoff.md

## Current Parent
- Conversation ID: a8d517f9-7bfe-43f6-a25e-8e2ef4b16e8b
- Updated: 2026-11-04T17:50:00Z

## Investigation State
- **Explored paths**:
  - `lib/ui/screens/music/playlist_view_page.dart` (lines 48-155, 260-455)
  - `lib/ui/screens/music/albums_page.dart` (AlbumTracksPage, lines 270-320, 380-492)
  - `lib/ui/screens/music/artists_page.dart` (ArtistTracksPage, lines 270-315, 500-524)
  - `test/e2e/challenger_m3_adversarial_test.dart` (ADV-02, lines 225-298)
  - `test/e2e/challenger_m3_2_adversarial_test.dart`
  - `.agents/teamwork/reviewer_m3_2/handoff.md`
  - `.agents/teamwork/challenger_m3_1/handoff.md`
  - `.agents/teamwork/challenger_m3_2/handoff.md`
- **Key findings**:
  1. `PlaylistViewPage.build` mistakenly retains the legacy outer `NestedScrollView` (lines 57-86) wrapping `Consumer<MusicProvider>`, while also adding an inner `NestedScrollView` (lines 126-152) inside `LayoutBuilder` for portrait mode (`!isWide`).
  2. In portrait (`!isWide`), 2 `NestedScrollView`s and 2 `SliverAppBar`s render simultaneously.
  3. When transitioning across the 600px breakpoint (599px -> 600px), unmounting the inner `NestedScrollView` while the outer `NestedScrollView`'s `_NestedScrollCoordinator` tries to coordinate scroll notifications with the newly mounted `ReorderableListView` triggers infinite recursion: `StackOverflowError: <Stack Overflow>`.
  4. In landscape (`isWide`), the 2-column split view `SafeArea(child: Row(...))` is trapped inside the outer `NestedScrollView.body`, displaying an unwanted top `SliverAppBar` that wastes vertical space and duplicates the edit button.
  5. In contrast, `AlbumTracksPage` (albums_page.dart:281-295) and `ArtistTracksPage` (artists_page.dart:273-287) place `Consumer<MusicProvider>` directly in `Scaffold.body`, cleanly branching via `LayoutBuilder` into a single `NestedScrollView` in portrait and `SafeArea(child: Row(...))` in landscape.
  6. Removing lines 57-85 and the matching closing bracket at line 449 restores perfect symmetry with `AlbumTracksPage` and `ArtistTracksPage`, eliminates duplicate headers, and completely cures the `StackOverflowError`.
- **Unexplored areas**: None. Problem, root cause, and refactoring strategy are completely characterized.

## Key Decisions Made
- Formulated exact line-by-line diff and replacement chunk for `lib/ui/screens/music/playlist_view_page.dart`.
- Clarified how test `ADV-02` in `test/e2e/challenger_m3_adversarial_test.dart` should be updated from defect-asserting to invariant-asserting.

## Artifact Index
- DISPATCH.md — Received dispatch instructions
- progress.md — Liveness heartbeat and progress tracker
- BRIEFING.md — Persistent working memory
- handoff.md — Final investigation report
