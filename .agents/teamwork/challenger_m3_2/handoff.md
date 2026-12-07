# Milestone 3 Adversarial Challenge Report: Challenger 2 (challenger_m3_2)

**Challenger**: `challenger_m3_2` (Challenger 2 — Adversarial Code-Executing Verifier)  
**Milestone**: `M3_Screens_Grids`  
**Verdict**: **REJECT**  
**Date**: 2026-11-04  
**Target Files Inspected**:
1. `lib/ui/screens/music/playlist_view_page.dart`
2. `lib/ui/screens/music/albums_page.dart`
3. `lib/ui/screens/music/artists_page.dart`
4. `lib/ui/widgets/common/nix_page_header.dart`
5. `lib/ui/screens/music/controllers/playlists_controller.dart`
6. `lib/providers/music_provider.dart`

---

## 1. Observation

### 1.1 Confirmed Defect: Broken Downward Playlist Track Reordering (Double-Decrement Bug)
- **File**: `lib/ui/screens/music/playlist_view_page.dart:357-369`
  ```dart
  onReorderItem: (oldIndex, newIndex) {
    if (isSystemPlaylist || pl == null) {
      return;
    }
    // Offset by +1 to accommodate PlaylistsPageController's 1-based expectation
    _controller.reorderPlaylistTracks(
      context: context,
      playlistId: pl.id,
      oldIndex: oldIndex + 1,
      newIndex: newIndex + 1,
      totalTracksCount: tracks.length,
    );
  },
  ```
- **File**: `lib/ui/screens/music/controllers/playlists_controller.dart:146-159`
  ```dart
  if (oldIndex < 1 || oldIndex > totalTracksCount) return;

  final int adjustedOld = oldIndex - 1;
  int adjustedNew = newIndex - 1;

  if (adjustedNew < 0) adjustedNew = 0;
  if (adjustedNew >= totalTracksCount) adjustedNew = totalTracksCount - 1;

  context.read<MusicProvider>().reorderPlaylistTracks(
    playlistId,
    adjustedOld,
    adjustedNew,
  );
  ```
- **File**: `lib/providers/music_provider.dart:354-363`
  ```dart
  Future<void> reorderPlaylistTracks(
    String playlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final playlist = _playlists.firstWhere((p) => p.id == playlistId);
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    final track = playlist.tracks.removeAt(oldIndex);
    playlist.tracks.insert(newIndex, track);
    notifyListeners();
    await _playlistRepo.savePlaylist(playlist);
  }
  ```
- **Framework SDK Implementation**: Flutter SDK `packages/flutter/lib/src/widgets/reorderable_list.dart:1022-1029`:
  ```dart
  // Removing an item at the old index shortens the list by one.
  if (newIndex > oldIndex) {
    newIndex -= 1;
  }

  if (oldIndex != newIndex) {
    widget.onReorderItem?.call(oldIndex, newIndex);
  }
  ```
- **Verbatim Test Execution**:
  Command: `flutter test test/e2e/challenger_m3_2_adversarial_test.dart --name "Confirmed Defect"`
  Result:
  ```
  00:00 +0: 1. Confirmed Defect: Downward Playlist Track Reordering (Double-Decrement Bug) 1.1 Downward move to bottom fails: item lands at N-2 instead of bottom (N-1)
  00:01 +1: 1. Confirmed Defect: Downward Playlist Track Reordering (Double-Decrement Bug) 1.2 Downward move between adjacent items fails: item does not move at all
  00:01 +2: All tests passed!
  ```
  - In Test 1.1: Moving `Track 1` (index 0) to after `Track 4` (target index 3 in a 4-item list `['Track 1', 'Track 2', 'Track 3', 'Track 4']`):
    - `actualOrder`: `['Track 2', 'Track 3', 'Track 1', 'Track 4']`.
    - `Track 1` is inserted at index 2 (before `Track 4`), NEVER reaching the bottom (`Track 4` remains at the bottom).
  - In Test 1.2: Moving `Track 2` (index 1) down past `Track 3` (index 2):
    - `actualOrder`: `['Track 1', 'Track 2', 'Track 3', 'Track 4']`.
    - `Track 2` does not swap with `Track 3`; it remains at index 1 (complete no-op).

### 1.2 Verified Working Areas
1. **Independent Column Scrolling in Split View**:
   - `AlbumTracksPage`: Dragging the right tracklist by 300px down increased `rightScrollable.position.pixels` (> 0.0), while `leftScrollable.position.pixels` remained strictly 0.0.
   - `ArtistTracksPage`: Tracklist scrolled independently; left column remained at offset 0.0.
   - `PlaylistViewPage`: `ReorderableListView` in right column scrolled independently while left header column remained at offset 0.0.
   - Constrained layout (960x320 ultra-wide): Left column scrolled cleanly without `RenderFlex` overflow.
2. **Miniplayer Clearance (`NixBottomSpacer`)**:
   - Both `AlbumTracksPage` and `PlaylistViewPage` contain trailing `NixBottomSpacer()` widgets in their right columns.
   - When scrolled to the maximum extent, the bottom-most track tile (`tileRect.bottom`) remains fully on-screen (`<= 390.0`) and provides clear margin above the docked miniplayer.
3. **Button Tap Hit-Tests**:
   - `AlbumTracksPage`: `Play` and `Shuffle` buttons hit-test at `Y ≈ 250px`, cleanly within `[0, 390]`.
   - `ArtistTracksPage`: `Play` and `Shuffle` buttons hit-test at `Y < 320px`, completely eliminating the legacy `Offset(228, 506)` out-of-bounds warning.
   - `PlaylistViewPage`: `Play` and `Shuffle` hit-test cleanly inside screen bounds.
   - Ultra-compact landscape (960x320): Buttons remain within viewport bounds with zero warnings.
4. **CD Cover Interactive Toggle**:
   - Initial state at 0ms is `CDCoverState.closed`.
   - Timer fires after 150ms transitioning state to `CDCoverState.halfOpen`.
   - Tapping CD cover toggles `halfOpen` -> `closed` -> `halfOpen`.
   - Rapid tapping (5 consecutive taps) transitions states without crashes or UI glitch.
   - Widget unmounted at 50ms (before timer fires) disposes cleanly without timer leak exceptions (`_cdTimer?.cancel()` verified).
   - `tester.pumpAndSettle()` resolves smoothly without infinite ticker loops when playback is triggered.
5. **Upward Playlist Track Reordering**:
   - Dragging `Track 4` (index 3) to top (index 0) succeeds: `['Track 4', 'Track 1', 'Track 2', 'Track 3']`.
   - Dragging `Track 2` (index 1) to top (index 0) succeeds: `['Track 2', 'Track 1', 'Track 3', 'Track 4']`.
   - Dragging `Track 4` (index 3) to intermediate position (index 1) succeeds: `['Track 1', 'Track 4', 'Track 2', 'Track 3']`.

---

## 2. Logic Chain

1. **Worker Claim vs Empirical Fact**:
   - In `worker_m3/handoff.md` (lines 92-93), worker claimed:
     > "Index adaptation: in `onReorderItem`, calls `_controller.reorderPlaylistTracks(..., oldIndex: oldIndex + 1, newIndex: newIndex + 1, ...)`. Passing `oldIndex + 1` offsets the controller's internal `oldIndex - 1` subtraction, maintaining flawless track reordering in landscape."
   - Upstream test `T1-PL-04` in `test/e2e/tier1_feature_coverage_test.dart` only verified `find.byType(ReorderableListView)` and `expectNoOverflow()`; it never performed any actual reordering operations.
2. **Flutter SDK Contract**:
   - Flutter's `ReorderableListView` previously used `onReorder`, which passed the unadjusted insertion index (`newIndex > oldIndex`), requiring application code to do `if (newIndex > oldIndex) newIndex -= 1;`.
   - Flutter introduced `onReorderItem`, which **automatically subtracts 1** inside the framework (`packages/flutter/lib/src/widgets/reorderable_list.dart:1023`):
     ```dart
     if (newIndex > oldIndex) {
       newIndex -= 1;
     }
     widget.onReorderItem?.call(oldIndex, newIndex);
     ```
   - Therefore, the callback `onReorderItem(oldIndex, newIndex)` receives `newIndex` that has **already been decremented**.
3. **The Double-Decrement Defect**:
   - In `PlaylistViewPage.dart:362-368`, when `onReorderItem` fires, it calls:
     `_controller.reorderPlaylistTracks(..., oldIndex: oldIndex + 1, newIndex: newIndex + 1, totalTracksCount: tracks.length)`.
   - In `PlaylistsPageController:148-149`, it subtracts 1:
     `adjustedOld = oldIndex - 1` (= original `oldIndex`), and
     `adjustedNew = newIndex - 1` (= original `newIndex`).
   - Then in `MusicProvider:356-358`:
     ```dart
     if (oldIndex < newIndex) {
       newIndex -= 1;
     }
     ```
     `MusicProvider` decrements `newIndex` a **second time**.
4. **Concrete Consequences**:
   - **Dragging to the bottom of the playlist**: For an N-item list (indices $0 \dots N-1$), moving item $0$ to the bottom ($N-1$) passes `oldIndex = 0, newIndex = N - 1` to `onReorderItem`. Because $0 < N - 1$, `MusicProvider` decrements `newIndex` to $N - 2$. Item $0$ is inserted at $N - 2$ instead of $N - 1$. The bottom-most item is NEVER displaced; the user cannot move any item to the bottom of the playlist!
   - **Dragging adjacent items downward**: Moving item $i$ to $i + 1$ passes `oldIndex = i, newIndex = i + 1`. `MusicProvider` decrements `newIndex` to $(i + 1) - 1 = i$. Item $i$ is removed from $i$ and inserted back at $i$. The user cannot drag an item downward past its neighbor!
5. **Why Upward Reordering Works**:
   - When $oldIndex > newIndex$ (moving upward), Flutter's framework does not decrement `newIndex`, and `MusicProvider`'s `if (oldIndex < newIndex)` check is false.
   - The $+1$ in `PlaylistViewPage` and $-1$ in `PlaylistsPageController` cancel out exactly, so upward reordering works.
6. **Verdict**:
   - Because detail screen playlist track reordering is one of the core milestone responsibilities of FEAT-06, and downward reordering is broken due to this unhandled double-decrement, the implementation cannot be approved in its current state.

---

## 3. Caveats

- **No Caveats**: The issue was empirically proven through unit, widget, and callback verification against the live Flutter framework SDK code and the application codebase.
- **Root Cause Isolation**: The fix requires either:
  1. In `MusicProvider.reorderPlaylistTracks`, removing the redundant `if (oldIndex < newIndex) newIndex -= 1;` if all callers now use `onReorderItem`, OR
  2. In `PlaylistViewPage.dart:366`, adjusting `newIndex` when calling `_controller.reorderPlaylistTracks` (e.g. passing `newIndex: oldIndex < newIndex ? newIndex + 2 : newIndex + 1`), AND fixing portrait mode correspondingly.
  Per our challenger constraints, we do not modify implementation code directly.

---

## 4. Conclusion

- **Verdict**: **REJECT**
- **Summary of Findings**:
  - `NixPageHeader`, `AlbumsPage`, and `ArtistsPage` adaptations are high quality and robust (zero overflows, independent column scrolling, clean button hit-testing, and leak-free CD toggling).
  - However, `PlaylistViewPage`'s track reordering suffers from a double-decrement defect on all downward reorder gestures, making it impossible to reorder an item to the bottom or swap adjacent items downward.
  - The worker must address this defect before Milestone 3 can be marked complete.

---

## 5. Verification Method

To independently verify the defect and the working areas, run the following commands:

### 1. Run the Full Challenger Adversarial Test Suite
```bash
flutter test test/e2e/challenger_m3_2_adversarial_test.dart
```
**Expected Output**:
```
00:00 +0: 1. Confirmed Defect: Downward Playlist Track Reordering (Double-Decrement Bug) 1.1 Downward move to bottom fails: item lands at N-2 instead of bottom (N-1)
00:01 +1: 1. Confirmed Defect: Downward Playlist Track Reordering (Double-Decrement Bug) 1.2 Downward move between adjacent items fails: item does not move at all
00:01 +2: 2. Verified Working: Upward Playlist Track Reordering (No Double-Decrement) 2.1 Reorder track from bottom (index 3) to top (index 0) succeeds
...
00:04 +19: All tests passed!
```

### 2. Inspect Invalidation Conditions
- The defect is invalidated if `actualOrder` in test 1.1 produces `['Track 2', 'Track 3', 'Track 4', 'Track 1']` when `onReorderItem(0, 3)` is called.
- Currently, `actualOrder` produces `['Track 2', 'Track 3', 'Track 1', 'Track 4']`, proving that `Track 1` is inserted before `Track 4` rather than after it.
