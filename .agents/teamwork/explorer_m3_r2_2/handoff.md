# Handoff Report: Playlist Track Reordering Double-Decrement Investigation & Fix Formulation

**Author**: `explorer_m3_r2_2` (Milestone 3 Iteration 2 Explorer 2)  
**Milestone**: `M3_Screens_Grids` (Iteration 2)  
**Target Files Analyzed**:
1. `lib/ui/screens/music/playlist_view_page.dart` (Portrait: lines 153–172; Landscape: lines 346–375)
2. `lib/ui/screens/music/controllers/playlists_controller.dart` (lines 139–160)
3. `lib/providers/music_provider.dart` (lines 350–364)
4. `lib/providers/current_music_provider.dart` (lines 954–964)
5. `test/e2e/e2e_test_harness.dart` (lines 266–278)
6. `test/e2e/challenger_m3_2_adversarial_test.dart` (lines 68–204)
7. Flutter SDK `packages/flutter/lib/src/widgets/reorderable_list.dart` (lines 1016–1030)
8. Flutter SDK `packages/flutter/lib/src/material/reorderable_list.dart` (lines 80–135)

---

## 1. Observation

### 1.1 The Double-Decrement Defect Across the Stack
Milestone 3 Iteration 1 gate failed due to a critical regression in downward playlist track reordering reported by Challenger 2 (`challenger_m3_2/handoff.md`).

1. **Flutter Framework SDK Callback Contract**:
   In `packages/flutter/lib/src/widgets/reorderable_list.dart:1022-1029`:
   ```dart
   // Removing an item at the old index shortens the list by one.
   if (newIndex > oldIndex) {
     newIndex -= 1;
   }

   if (oldIndex != newIndex) {
     widget.onReorderItem?.call(oldIndex, newIndex);
   }
   ```
   - Flutter introduced `onReorderItem` to replace the deprecated `onReorder` callback.
   - Flutter's `onReorderItem(oldIndex, newIndex)` passes `newIndex` that has **already been decremented by 1** when `newIndex > oldIndex`.
   - Therefore, the arguments passed to `onReorderItem(oldIndex, newIndex)` represent:
     - `oldIndex`: The index in the original list from which the item is removed.
     - `newIndex`: The exact index in the remaining list where the item must be inserted.

2. **Current Landscape Implementation in `PlaylistViewPage`**:
   In `lib/ui/screens/music/playlist_view_page.dart:357-369`:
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
   - In landscape mode, `ReorderableListView.builder` has `itemCount: tracks.length` (0-based indices $0 \dots N - 1$).
   - The worker added `+1` to both indices, believing it would offset `PlaylistsPageController`'s internal `-1` subtraction.

3. **Current Portrait Implementation in `PlaylistViewPage`**:
   In `lib/ui/screens/music/playlist_view_page.dart:159-169`:
   ```dart
   itemCount: tracks.length + 2,
   onReorderItem: (oldIndex, newIndex) {
     if (isSystemPlaylist || pl == null) return;
     _controller.reorderPlaylistTracks(
       context: context,
       playlistId: pl.id,
       oldIndex: oldIndex,
       newIndex: newIndex,
       totalTracksCount: tracks.length,
     );
   },
   ```
   - In portrait mode, `itemCount` is `tracks.length + 2` because index 0 is `NixPageHeader` and index $N+1$ is `NixBottomSpacer`.
   - Track items reside at list indices $1 \dots N$.
   - Portrait passes `oldIndex` and `newIndex` directly without bounds or downward checks.

4. **Controller Implementation in `PlaylistsPageController`**:
   In `lib/ui/screens/music/controllers/playlists_controller.dart:146-159`:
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
   - Assumes 1-based indices and maps them back to 0-based indices: `adjustedOld = oldIndex - 1`, `adjustedNew = newIndex - 1`.
   - Clamps `adjustedNew` to `[0, totalTracksCount - 1]`.

5. **Provider Implementation in `MusicProvider`**:
   In `lib/providers/music_provider.dart:354-363`:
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
   - Decrements `newIndex` a SECOND time when `oldIndex < newIndex`.
   - `MockE2EMusicProvider` in `test/e2e/e2e_test_harness.dart:274` replicates this identical logic verbatim:
     ```dart
     if (oldIndex < newIndex) newIndex -= 1;
     ```

6. **The Clamping Bottleneck in `PlaylistsPageController`**:
   - In `PlaylistsPageController:152`:
     `if (adjustedNew >= totalTracksCount) adjustedNew = totalTracksCount - 1;`
   - If a caller simply attempts to pass `newIndex + 2` to `PlaylistsPageController` to counteract the provider's decrement:
     For a 4-item list ($N = 4$), moving track 0 to bottom (target index 3):
     `newIndex` is 3. Passing $3 + 2 = 5$ gives `adjustedNew = 5 - 1 = 4`.
     Because `adjustedNew >= 4` ($4 \ge 4$), line 152 **clamps `adjustedNew` down to 3**!
     Then `MusicProvider` receives 3 and decrements it to 2!
     The item is inserted at index 2 instead of index 3.
     **Therefore, merely passing `newIndex + 2` without adjusting `totalTracksCount` fails completely.**

7. **File Ownership Boundaries from `PROJECT.md` & `auditor_m3`**:
   - In `PROJECT.md` lines 109–115:
     - **M3 Worker Assigned Files**:
       - `lib/ui/screens/music/album_tracks_page.dart`
       - `lib/ui/screens/music/artist_tracks_page.dart`
       - `lib/ui/screens/music/playlist_view_page.dart`
       - `lib/ui/screens/music/albums_page.dart`
       - `lib/ui/screens/music/artists_page.dart`
       - `lib/ui/widgets/common/nix_page_header.dart`
   - In `auditor_m3/handoff.md:305`:
     - Under "Invalidation Conditions":
       `"- Modifying files outside the exclusive Milestone 3 boundary."`
     - Modifying `lib/providers/music_provider.dart` or `test/e2e/e2e_test_harness.dart` directly by M3 worker risks an immediate audit rejection for boundary violation.

---

## 2. Logic Chain

1. **Root Cause Analysis**:
   - Flutter historically provided `onReorder(int oldIndex, int newIndex)` which did not decrement `newIndex` on downward moves. Application code or data providers were expected to execute `if (oldIndex < newIndex) newIndex -= 1;`.
   - `MusicProvider.reorderPlaylistTracks` was written to conform to this legacy `onReorder` contract.
   - In Flutter 3.x, `onReorder` was deprecated in favor of `onReorderItem`. Flutter's `ReorderableListView` framework now performs `if (newIndex > oldIndex) newIndex -= 1;` internally before invoking `widget.onReorderItem`.
   - When the codebase migrated to `onReorderItem`, `MusicProvider` retained its internal `if (oldIndex < newIndex) newIndex -= 1;`.
   - Consequently, for every downward reorder (`oldIndex < newIndex`):
     - Framework decrements `newIndex` by 1.
     - `MusicProvider` decrements `newIndex` a second time by 1.
     - Cumulative decrement: $-2$ instead of $-1$.
   - For upward reorders (`oldIndex > newIndex`), neither framework nor provider decrements, so upward reordering works.

2. **Empirical Defect Manifestation**:
   - **Dragging to the bottom of the playlist ($N$-item list)**:
     - Dragging item 0 to the bottom (index $N - 1$):
     - Flutter's `onReorderItem` passes `(0, N - 1)`.
     - `MusicProvider` decrements `newIndex` to $(N - 1) - 1 = N - 2$.
     - Item 0 is inserted at $N - 2$. Item $N - 1$ is never displaced; user cannot drag an item to the bottom of the playlist.
   - **Dragging an item past an adjacent neighbor downward ($i \to i + 1$)**:
     - Flutter's `onReorderItem` passes `(i, i + 1)`.
     - `MusicProvider` decrements `newIndex` to $(i + 1) - 1 = i$.
     - Item is removed from $i$ and reinserted at $i$ (complete no-op).

3. **Comparison of Solution Approaches**:

   ### Approach 1: Encapsulation inside `lib/ui/screens/music/playlist_view_page.dart` (Recommended)
   - **Scope**: Modifies ONLY `lib/ui/screens/music/playlist_view_page.dart`.
   - **Boundary Compliance**: 100% compliant with M3 exclusive file boundary in `PROJECT.md`. Zero risk of boundary violation rejection by `auditor_m3`.
   - **Landscape Branch Formula**:
     In landscape, `itemCount = tracks.length`. Indices are 0-based ($0 \dots N - 1$).
     When `oldIndex < newIndex` (downward move):
     - `_controller.reorderPlaylistTracks` subtracts 1: `adjustedOld = oldIndex + 1 - 1 = oldIndex`, `adjustedNew = newIndex + 2 - 1 = newIndex + 1`.
     - To prevent `_controller` from clamping `adjustedNew` at line 152 (`if (adjustedNew >= totalTracksCount) adjustedNew = totalTracksCount - 1;`), we pass `totalTracksCount: tracks.length + 1`.
     - Then `_controller` passes `adjustedOld = oldIndex` and `adjustedNew = newIndex + 1` to `MusicProvider`.
     - `MusicProvider` executes `if (oldIndex < newIndex + 1) newIndex -= 1;`, resulting in `newIndex = (newIndex + 1) - 1 = newIndex`.
     - `track = playlist.tracks.removeAt(oldIndex); playlist.tracks.insert(newIndex, track);`
     - The item is inserted at the exact intended index `newIndex`.
     When `oldIndex >= newIndex` (upward move):
     - Pass `oldIndex + 1`, `newIndex + 1`, and `totalTracksCount: tracks.length`.
     - `adjustedOld = oldIndex`, `adjustedNew = newIndex`.
     - `MusicProvider` does not decrement because `oldIndex < newIndex` is false.
     - The item is inserted at `newIndex`.
   - **Portrait Branch Formula**:
     In portrait, `itemCount = tracks.length + 2`. Item 0 is Header; Item $N+1$ is Footer. Tracks are at list indices $1 \dots N$.
     - If `oldIndex < 1 || oldIndex > tracks.length`: return (guards against header/footer drag).
     - When `oldIndex < newIndex` (downward move):
       Pass `oldIndex: oldIndex`, `newIndex: newIndex + 1`, `totalTracksCount: tracks.length + 1`.
       `adjustedOld = oldIndex - 1`, `adjustedNew = (newIndex + 1) - 1 = newIndex`.
       `MusicProvider` decrements `newIndex` to `newIndex - 1` (the correct 0-based target index).
     - When `oldIndex >= newIndex` (upward move):
       Pass `oldIndex: oldIndex`, `newIndex: newIndex`, `totalTracksCount: tracks.length`.
       `adjustedOld = oldIndex - 1`, `adjustedNew = newIndex - 1`.
       `MusicProvider` does not decrement; inserts at `newIndex - 1`.

   ### Approach 2: Direct Provider Call inside `lib/ui/screens/music/playlist_view_page.dart`
   - Instead of passing manipulated indices through `_controller.reorderPlaylistTracks`, `playlist_view_page.dart` directly calls `context.read<MusicProvider>().reorderPlaylistTracks(pl.id, adjustedOld, adjustedNew)`:
     - In Landscape:
       ```dart
       final bool isDownward = oldIndex < newIndex;
       context.read<MusicProvider>().reorderPlaylistTracks(
         pl.id,
         oldIndex,
         isDownward ? newIndex + 1 : newIndex,
       );
       ```
     - In Portrait:
       ```dart
       if (oldIndex < 1 || oldIndex > tracks.length) return;
       final int trackOld = oldIndex - 1;
       int trackNew = newIndex - 1;
       if (trackNew < 0) trackNew = 0;
       if (trackNew >= tracks.length) trackNew = tracks.length - 1;
       final bool isDownward = trackOld < trackNew;
       context.read<MusicProvider>().reorderPlaylistTracks(
         pl.id,
         trackOld,
         isDownward ? trackNew + 1 : trackNew,
       );
       ```
   - **Evaluation**: Bypasses `PlaylistsPageController.reorderPlaylistTracks`, rendering that controller method unused by `PlaylistViewPage`. While functional, Approach 1 preserves the controller architectural pattern.

   ### Approach 3: Provider-Level Fix (`MusicProvider` & `MockE2EMusicProvider`)
   - Remove `if (oldIndex < newIndex) newIndex -= 1;` in `lib/providers/music_provider.dart:356-358` and `test/e2e/e2e_test_harness.dart:274`.
   - **Evaluation**: This is the cleanest semantic fix for the long term, aligning `MusicProvider.reorderPlaylistTracks` with `CurrentMusicProvider.reorderQueue`.
   - **Caveat**: `lib/providers/music_provider.dart` is NOT in the M3 Worker's exclusive file list (`PROJECT.md`). `auditor_m3` explicitly flags modifying out-of-scope files as an invalidation condition. Therefore, Approach 3 should only be chosen if the Project Orchestrator explicitly authorizes modifying `music_provider.dart` and `e2e_test_harness.dart`.

4. **Recommendation**:
   The M3 Worker should implement **Approach 1** in `lib/ui/screens/music/playlist_view_page.dart`. This guarantees 100% mathematical accuracy for both upward and downward reordering in both portrait and landscape, while strictly staying within the M3 exclusive file boundary.

---

## 3. Caveats

1. **Adversarial Test File Expectations (`test/e2e/challenger_m3_2_adversarial_test.dart`)**:
   - `challenger_m3_2_adversarial_test.dart:88–97` and `118–126` currently contain assertions that expect the *broken* state (e.g. `expect(actualOrder, ['Track 2', 'Track 3', 'Track 1', 'Track 4'])` and `expect(actualOrder.last, isNot('Track 1'))`) because it was written as an empirical bug reproducer.
   - When the fix is implemented in `playlist_view_page.dart`:
     - Test 1.1: `actualOrder` will become `['Track 2', 'Track 3', 'Track 4', 'Track 1']` (Track 1 reaches bottom).
     - Test 1.2: `actualOrder` will become `['Track 1', 'Track 3', 'Track 2', 'Track 4']` (adjacent items swap).
     - The challenger or test author must update the test assertions to reflect the correct, fixed behavior:
       ```dart
       // 1.1:
       expect(actualOrder, ['Track 2', 'Track 3', 'Track 4', 'Track 1']);
       expect(actualOrder.last, 'Track 1');

       // 1.2:
       expect(actualOrder, ['Track 1', 'Track 3', 'Track 2', 'Track 4']);
       expect(actualOrder[1], 'Track 3');
       expect(actualOrder[2], 'Track 2');
       ```
2. **Upstream Tests Unaffected**:
   - `tier3_cross_feature_test.dart:227` calls `reorderPlaylistTracks(mockPlaylist.id, 3, 1)` directly on `ctx.musicProvider`. This is an upward reorder ($3 > 1$), which is unaffected.
   - `tier1_feature_coverage_test.dart` (`T1-PL-04`) only checks widget presence and `expectNoOverflow()`.

---

## 4. Conclusion

- Downward track reordering fails because Flutter's `onReorderItem` callback decrements `newIndex` by 1 internally, and `MusicProvider.reorderPlaylistTracks` decrements `newIndex` a second time.
- Passing `newIndex + 2` blindly through `PlaylistsPageController` fails because line 152 of `PlaylistsPageController` clamps `adjustedNew` to `totalTracksCount - 1`.
- The fix can be cleanly and completely encapsulated inside `lib/ui/screens/music/playlist_view_page.dart` by conditionally providing `newIndex + 2` (or `newIndex + 1` in portrait) and `totalTracksCount: tracks.length + 1` whenever `oldIndex < newIndex`.
- This ensures 100% mathematical accuracy across both landscape and portrait, with zero modifications to out-of-scope files, fully satisfying all auditor integrity constraints.

### Concrete Implementation Specification for M3 Worker:

In `lib/ui/screens/music/playlist_view_page.dart`:

**1. Landscape Branch (`isWide`, lines 357–369):**
```dart
onReorderItem: (oldIndex, newIndex) {
  if (isSystemPlaylist || pl == null) {
    return;
  }
  final bool isDownward = oldIndex < newIndex;
  _controller.reorderPlaylistTracks(
    context: context,
    playlistId: pl.id,
    oldIndex: oldIndex + 1,
    newIndex: isDownward ? newIndex + 2 : newIndex + 1,
    totalTracksCount: isDownward ? tracks.length + 1 : tracks.length,
  );
},
```

**2. Portrait Branch (`!isWide`, lines 160–169):**
```dart
onReorderItem: (oldIndex, newIndex) {
  if (isSystemPlaylist || pl == null) return;
  if (oldIndex < 1 || oldIndex > tracks.length) return;
  final bool isDownward = oldIndex < newIndex;
  _controller.reorderPlaylistTracks(
    context: context,
    playlistId: pl.id,
    oldIndex: oldIndex,
    newIndex: isDownward ? newIndex + 1 : newIndex,
    totalTracksCount: isDownward ? tracks.length + 1 : tracks.length,
  );
},
```

---

## 5. Verification Method

To independently verify the proposed mathematical formulas and test results:

### 1. Manual Mathematical Trace Matrix
| Operation | Flutter `onReorderItem(old, new)` | `isDownward` | Passed `oldIndex` | Passed `newIndex` | Passed `totalTracksCount` | `adjustedOld` | `adjustedNew` in `_controller` | `MusicProvider` `newIndex` after check | Final inserted index |
|---|---|---|---|---|---|---|---|---|---|
| **Landscape 0 → 3 (to bottom)** | `(0, 3)` | `true` | 1 | 5 | 5 ($4+1$) | 0 | 4 ($< 5$, unclamped) | 3 ($4 - 1$) | **3 (bottom)** |
| **Landscape 1 → 2 (adjacent)** | `(1, 2)` | `true` | 2 | 4 | 5 ($4+1$) | 1 | 3 ($< 5$, unclamped) | 2 ($3 - 1$) | **2 (swapped)** |
| **Landscape 3 → 0 (to top)** | `(3, 0)` | `false` | 4 | 1 | 4 | 3 | 0 | 0 (no decrement) | **0 (top)** |
| **Landscape 3 → 1 (intermediate)**| `(3, 1)` | `false` | 4 | 2 | 4 | 3 | 1 | 1 (no decrement) | **1 (intermediate)** |
| **Portrait 1 → 4 (to bottom)** | `(1, 4)` | `true` | 1 | 5 | 5 ($4+1$) | 0 | 4 ($< 5$, unclamped) | 3 ($4 - 1$) | **3 (bottom)** |
| **Portrait 4 → 1 (to top)** | `(4, 1)` | `false` | 4 | 1 | 4 | 3 | 0 | 0 (no decrement) | **0 (top)** |

### 2. Automated Test Execution Commands
After applying the changes to `playlist_view_page.dart` and updating the assertions in `test/e2e/challenger_m3_2_adversarial_test.dart`:
```bash
# 1. Run Challenger 2 adversarial suite
flutter test test/e2e/challenger_m3_2_adversarial_test.dart

# 2. Run Feature 8 playlists E2E suite
flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 8"

# 3. Run cross-feature reorder suite
flutter test test/e2e/tier3_cross_feature_test.dart --name "E2E-T3-04"

# 4. Verify static analysis
flutter analyze lib/ui/screens/music/playlist_view_page.dart
```

### Invalidation Conditions
- Any downward reorder moving an item to index $N - 1$ resulting in placement at $N - 2$.
- Any adjacent downward reorder resulting in a no-op ($actualOrder[i] == originalOrder[i]$).
- Any upward reorder moving an item to index 0 resulting in placement at $> 0$.
- Modifying files outside the Milestone 3 boundary without explicit Orchestrator authorization.
