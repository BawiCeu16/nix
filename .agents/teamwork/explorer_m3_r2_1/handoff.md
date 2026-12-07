# Milestone 3 Iteration 2 Explorer Report: PlaylistViewPage Architecture Refactoring

**Agent**: `explorer_m3_r2_1` (Explorer 1 — Investigation & Architecture Synthesis)  
**Milestone**: `M3_Screens_Grids` (Iteration 2)  
**Date**: 2026-11-04  
**Target File**: `lib/ui/screens/music/playlist_view_page.dart`  
**Reference Files**:
- `lib/ui/screens/music/albums_page.dart` (`AlbumTracksPage`)
- `lib/ui/screens/music/artists_page.dart` (`ArtistTracksPage`)
- `test/e2e/challenger_m3_adversarial_test.dart` (`ADV-02`)

---

## 1. Observation

### 1.1 Verbatim Code Inspection of `PlaylistViewPage`
In `lib/ui/screens/music/playlist_view_page.dart`:
- **Lines 55–87**:
  ```dart
  55:         return Scaffold(
  56:           backgroundColor: colorScheme.surfaceContainer,
  57:           body: NestedScrollView(
  58:             floatHeaderSlivers: true,
  59:             headerSliverBuilder: (context, innerBoxIsScrolled) {
  60:               return [
  61:                 SliverAppBar(
  62:                   title: Text(widget.playlistName),
  63:                   backgroundColor: colorScheme.surfaceContainer,
  64:                   scrolledUnderElevation: 0,
  65:                   centerTitle: true,
  66:                   // 1. Allow the app bar to hide completely off-screen
  67:                   pinned: false,
  68:                   // 2. Make it reappear immediately when scrolling back up
  69:                   floating: true,
  70:                   // 3. (Optional) Snaps the bar fully open/closed without stuttering
  71:                   snap: true,
  72:                   forceElevated: innerBoxIsScrolled,
  73:                   actions: [
  74:                     IconButton(
  75:                       icon: const Icon(FlutterRemix.edit_line),
  76:                       onPressed: () => PlaylistDialogs.showPlaylistActionDialog(
  77:                         context,
  78:                         initialName: widget.playlistName,
  79:                         playlistId: widget.playlistId,
  80:                       ),
  81:                     ),
  82:                   ],
  83:                 ),
  84:               ];
  85:             },
  86:             body: Consumer<MusicProvider>(
  87:             builder: (context, music, child) {
  ```
- **Lines 121–152 (Portrait branch inside `LayoutBuilder`)**:
  ```dart
  121:               return LayoutBuilder(
  122:                 builder: (context, constraints) {
  123:                   final bool isWide = constraints.maxWidth >= 600;
  124: 
  125:                   if (!isWide) {
  126:                     return NestedScrollView(
  127:                       floatHeaderSlivers: true,
  128:                       headerSliverBuilder: (context, innerBoxIsScrolled) {
  129:                         return [
  130:                           SliverAppBar(
  131:                             title: Text(widget.playlistName),
  132:                             backgroundColor: colorScheme.surfaceContainer,
  133:                             scrolledUnderElevation: 0,
  134:                             centerTitle: true,
  135:                             pinned: false,
  136:                             floating: true,
  137:                             snap: true,
  138:                             forceElevated: innerBoxIsScrolled,
  139:                             actions: [
  140:                               IconButton(
  141:                                 icon: const Icon(FlutterRemix.edit_line),
  142:                                 onPressed: () =>
  143:                                     PlaylistDialogs.showPlaylistActionDialog(
  144:                                   context,
  145:                                   initialName: widget.playlistName,
  146:                                   playlistId: widget.playlistId,
  147:                                 ),
  148:                               ),
  149:                             ],
  150:                           ),
  151:                         ];
  152:                       },
  153:                       body: NixScrollbar(
  ```
- **Lines 263–301 (Landscape branch inside `LayoutBuilder`)**:
  The 2-column split view (`SafeArea -> Row`) is placed directly inside the `body` of the outer `NestedScrollView` (line 86).
  Inside the left pane (lines 286–301), an inner `BackButton` and a second `IconButton(icon: Icon(FlutterRemix.edit_line))` are rendered beneath the outer `SliverAppBar` that already displays an edit button:
  ```dart
  286:                                 Row(
  287:                                   mainAxisAlignment:
  288:                                       MainAxisAlignment.spaceBetween,
  289:                                   children: [
  290:                                     const BackButton(),
  291:                                     IconButton(
  292:                                       icon: const Icon(FlutterRemix.edit_line),
  293:                                       onPressed: () => PlaylistDialogs
  294:                                           .showPlaylistActionDialog(
  295:                                         context,
  296:                                         initialName: widget.playlistName,
  297:                                         playlistId: widget.playlistId,
  298:                                       ),
  299:                                     ),
  300:                                   ],
  301:                                 ),
  ```
- **Lines 444–453 (Closing tags at bottom of `PlaylistViewPage`)**:
  ```dart
  444:                   );
  445:                 },
  446:               );
  447:             },
  448:           ),
  449:         ),
  450:       );
  451:       },
  452:     );
  453:   }
  ```
  - Line 444: `);` closes `return SafeArea(` (line 269)
  - Line 445: `},` closes `builder: (context, constraints) {` of `LayoutBuilder` (line 122)
  - Line 446: `);` closes `LayoutBuilder(` (line 121)
  - Line 447: `},` closes `builder: (context, music, child) {` of `Consumer<MusicProvider>` (line 87)
  - Line 448: `),` closes `Consumer<MusicProvider>(` (line 86)
  - Line 449: `),` closes `body: NestedScrollView(` (line 57) — **redundant outer scroll view**
  - Line 450: `);` closes `return Scaffold(` (line 55)
  - Line 451: `},` closes `builder: (context, _) {` of `ListenableBuilder` (line 54)
  - Line 452: `);` closes `return ListenableBuilder(` (line 52)
  - Line 453: `}` closes `build(BuildContext context)` (line 48)

### 1.2 Reference Implementations in `albums_page.dart` & `artists_page.dart`
- **`AlbumTracksPage` (`lib/ui/screens/music/albums_page.dart:281–306` & `484–492`)**:
  ```dart
  281:         return Scaffold(
  282:           backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
  283:           body: Consumer<MusicProvider>(
  284:             builder: (context, music, child) {
  285:               final tracks = music.tracks
  286:                   .where((t) => t.album == widget.albumTitle)
  287:                   .toList();
  288:               final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;
  289: 
  290:               return LayoutBuilder(
  291:                 builder: (context, constraints) {
  292:                   final bool isWide = constraints.maxWidth >= 600;
  293: 
  294:                   if (!isWide) {
  ...
  306:                     return NestedScrollView(
  ...
  484:                   );
  485:                 },
  486:               );
  487:             },
  488:           ),
  489:         );
  ```
  `Scaffold.body` directly equals `Consumer<MusicProvider>`. In portrait (`!isWide`), `LayoutBuilder` returns a single `NestedScrollView`. In landscape (`isWide`), `LayoutBuilder` returns `SafeArea(child: Row(...))`. There is NO outer `NestedScrollView` and NO top `SliverAppBar` in landscape.

- **`ArtistTracksPage` (`lib/ui/screens/music/artists_page.dart:273–288` & `514–522`)**:
  Identical clean architecture: `Scaffold.body` hosts `Consumer<MusicProvider>`, branching inside `LayoutBuilder` into a single `NestedScrollView` when `!isWide` and `SafeArea(child: Row(...))` when `isWide`.

### 1.3 Verbatim Test Execution: `ADV-02` Breakpoint Transition
- **Command executed**:
  ```bash
  flutter test test/e2e/challenger_m3_adversarial_test.dart --name "ADV-02"
  ```
- **Output verbatim**:
  ```
  00:00 +0: ADV-02: Breakpoint Boundary Precision (599x400 vs 600x400) AlbumTracksPage switches layout precisely at 600px breakpoint
  00:02 +1: ADV-02: Breakpoint Boundary Precision (599x400 vs 600x400) ArtistTracksPage switches layout precisely at 600px breakpoint
  00:02 +2: ADV-02: Breakpoint Boundary Precision (599x400 vs 600x400) BUG CONFIRMED: PlaylistViewPage throws StackOverflowError when resizing 599px -> 600px breakpoint
  [CHALLENGER_M3] Portrait (599x400) NestedScrollView count: 2, SliverAppBar count: 2
  [CHALLENGER_M3] Caught exception upon 599px -> 600px transition: Stack Overflow
  00:04 +3: All tests passed!
  ```
  - At 599x400 (portrait): `NestedScrollView count: 2`, `SliverAppBar count: 2`.
  - Resizing across 599px -> 600px: triggers `StackOverflowError: <Stack Overflow>` in Flutter's `_NestedScrollCoordinator`.

---

## 2. Logic Chain

1. **Origin of Defect**:
   - In git commit `HEAD`, `PlaylistViewPage` was originally structured with an outer `NestedScrollView` wrapping `Consumer<MusicProvider>`.
   - When implementing Milestone 3 adaptive split layouts, the worker added an inner `NestedScrollView` inside the portrait branch of `LayoutBuilder` (lines 126–152) and added `SafeArea(child: Row(...))` for landscape (lines 269–445), but failed to remove the outer `NestedScrollView` (lines 57–85) and its closing parenthesis at line 449.
   - In `AlbumTracksPage` and `ArtistTracksPage`, the worker correctly moved the `NestedScrollView` inside the `!isWide` branch and put `Consumer<MusicProvider>` directly on `Scaffold.body`.

2. **Mechanism of `StackOverflowError`**:
   - `NestedScrollView` internally instantiates a `_NestedScrollCoordinator` that balances scroll offsets between outer header slivers and inner scrollable positions.
   - At 599px, two coordinators (`_NestedScrollCoordinator` instances) are simultaneously alive.
   - When resized across 600px, the inner `NestedScrollView` is unmounted and disposed, while the outer `NestedScrollView` remains alive in the tree.
   - `LayoutBuilder` mounts a new `ReorderableListView` inside the surviving outer `NestedScrollView.body`.
   - As the outer coordinator attempts to reconcile the detached inner controller with the newly mounted `ReorderableListView`'s scroll position during dimension update and notification dispatch, `_NestedScrollCoordinator._handleInnerNotification` enters unbounded mutual recursion, exhausting the call stack (`StackOverflowError: <Stack Overflow>`).

3. **Mechanism of Layout Degradation in Landscape**:
   - Because the outer `NestedScrollView` remains the root body of `Scaffold`:
     - Its `SliverAppBar` remains rendered at the top of the landscape screen, taking up ~56–64px of precious vertical space on landscape devices (e.g., 320px or 360px height).
     - Two edit buttons are visible: one in the top `SliverAppBar` (line 74) and one in the left column header row (line 291).
     - Scrolling the right column track list causes the top `SliverAppBar` to float/snap, causing the entire landscape split view (including the left artwork column) to jump vertically, violating the split view specification in `PROJECT.md:88–106`.

4. **Resolution via Direct Architectural Alignment**:
   - Replacing lines 57–86 with `body: Consumer<MusicProvider>(` and removing the closing `),` at line 449:
     - Directly matches `AlbumTracksPage` (lines 281–295) and `ArtistTracksPage` (lines 273–287).
     - **Portrait (`!isWide`)**: Evaluates to exactly 1 `NestedScrollView` and 1 floating `SliverAppBar`.
     - **Landscape (`isWide`)**: Evaluates to `SafeArea(child: Row(...))` with 0 `NestedScrollView` and 0 `SliverAppBar`.
     - **Transition (599px -> 600px)**: The single `NestedScrollView` is cleanly disposed when switching to landscape, eliminating any persistent `_NestedScrollCoordinator`. The `StackOverflowError` is completely eliminated.

---

## 3. Caveats

1. **Adversarial Test Assertion Update Required**:
   - In `test/e2e/challenger_m3_adversarial_test.dart` lines 272–298, the test was explicitly authored as `BUG CONFIRMED: PlaylistViewPage throws StackOverflowError...` and expects `portraitNestedScrolls == 2`, `portraitSliverAppBars == 2`, and `exception isA<StackOverflowError>()`.
   - Once the production fix is applied, that test will fail until it is updated to assert the correct behavior (`portraitNestedScrolls == 1`, `portraitSliverAppBars == 1`, `exception == null`, `NestedScrollView findsNothing in landscape`).
   - The worker must update this test in tandem with the production fix.

2. **Downward Playlist Reordering Nuance (Challenger 2 Report)**:
   - In `PlaylistViewPage:365–366`, `onReorderItem` calls `_controller.reorderPlaylistTracks(..., oldIndex: oldIndex + 1, newIndex: newIndex + 1, ...)`.
   - Flutter's `ReorderableListView.onReorderItem` already decrements `newIndex` when `newIndex > oldIndex`. `MusicProvider:356–358` decrements `newIndex` a second time, causing downward moves to land at $N-2$ instead of $N-1$.
   - While our focus in this investigation is the double `NestedScrollView` and `ADV-02`, the worker should be mindful of this interaction when touching `PlaylistViewPage`.

---

## 4. Conclusion & Precise Refactoring Strategy

### 4.1 Conclusion
The root cause of the Milestone 3 gate failure on `PlaylistViewPage` is the unintentional retention of the legacy outer `NestedScrollView` (lines 57–86) wrapping `Consumer<MusicProvider>`. Removing this outer wrapper brings `PlaylistViewPage` into 100% compliance with `AlbumTracksPage`, `ArtistTracksPage`, and `PROJECT.md:88–106`, completely resolves the `StackOverflowError`, eliminates duplicate `SliverAppBar` headers in portrait, and removes the unwanted top bar and duplicate edit button in landscape.

### 4.2 Exact Line-by-Line Code Changes for `lib/ui/screens/music/playlist_view_page.dart`

#### Change 1: Remove Outer `NestedScrollView` (Lines 57–86)
**Target File**: `lib/ui/screens/music/playlist_view_page.dart`  
**Lines to Replace**: Lines 57 to 86

**BEFORE**:
```dart
          backgroundColor: colorScheme.surfaceContainer,
          body: NestedScrollView(
            floatHeaderSlivers: true,
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              return [
                SliverAppBar(
                  title: Text(widget.playlistName),
                  backgroundColor: colorScheme.surfaceContainer,
                  scrolledUnderElevation: 0,
                  centerTitle: true,
                  // 1. Allow the app bar to hide completely off-screen
                  pinned: false,
                  // 2. Make it reappear immediately when scrolling back up
                  floating: true,
                  // 3. (Optional) Snaps the bar fully open/closed without stuttering
                  snap: true,
                  forceElevated: innerBoxIsScrolled,
                  actions: [
                    IconButton(
                      icon: const Icon(FlutterRemix.edit_line),
                      onPressed: () => PlaylistDialogs.showPlaylistActionDialog(
                        context,
                        initialName: widget.playlistName,
                        playlistId: widget.playlistId,
                      ),
                    ),
                  ],
                ),
              ];
            },
            body: Consumer<MusicProvider>(
            builder: (context, music, child) {
```

**AFTER**:
```dart
          backgroundColor: colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
```

---

#### Change 2: Remove Matching Closing Tag (Lines 447–451)
**Target File**: `lib/ui/screens/music/playlist_view_page.dart`  
**Lines to Replace**: Lines 447 to 451

**BEFORE**:
```dart
            },
          ),
        ),
      );
      },
```

**AFTER**:
```dart
            },
          ),
        );
      },
```
*(Removes line 449 `),` which previously closed the outer `NestedScrollView`).*

---

### 4.3 Clean Branching Specification in `LayoutBuilder`

With the outer `NestedScrollView` removed, `LayoutBuilder` branches as follows:

```dart
LayoutBuilder(
  builder: (context, constraints) {
    final bool isWide = constraints.maxWidth >= 600;

    if (!isWide) {
      // 1. PORTRAIT (< 600px):
      // Single NestedScrollView with floating SliverAppBar (title, back button, edit action)
      // and NixScrollbar(child: ReorderableListView.builder(...))
      return NestedScrollView(
        floatHeaderSlivers: true,
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              title: Text(widget.playlistName),
              backgroundColor: colorScheme.surfaceContainer,
              scrolledUnderElevation: 0,
              centerTitle: true,
              pinned: false,
              floating: true,
              snap: true,
              forceElevated: innerBoxIsScrolled,
              actions: [
                IconButton(
                  icon: const Icon(FlutterRemix.edit_line),
                  onPressed: () => PlaylistDialogs.showPlaylistActionDialog(
                    context,
                    initialName: widget.playlistName,
                    playlistId: widget.playlistId,
                  ),
                ),
              ],
            ),
          ];
        },
        body: NixScrollbar(
          child: ReorderableListView.builder(...),
        ),
      );
    }

    // 2. LANDSCAPE (>= 600px):
    // Zero NestedScrollView, Zero top SliverAppBar.
    // Pure 2-column split view:
    // Left column: SingleChildScrollView with BackButton, Edit action, NixPageHeader, NixActionRow
    // Right column: Expanded NixScrollbar with ReorderableListView.builder
    return SafeArea(
      top: false,
      bottom: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: leftWidth,
            height: double.infinity,
            child: SingleChildScrollView(...),
          ),
          VerticalDivider(...),
          Expanded(child: tracks.isEmpty ? ... : NixScrollbar(...)),
        ],
      ),
    );
  },
)
```

---

### 4.4 Corresponding Adversarial Test Update (`ADV-02`)

In `test/e2e/challenger_m3_adversarial_test.dart` lines 272–298:

**BEFORE**:
```dart
    testWidgets('BUG CONFIRMED: PlaylistViewPage throws StackOverflowError when resizing 599px -> 600px breakpoint', (tester) async {
      // 1. Below 600px (599x400): Portrait layout
      tester.setViewport(const Size(599, 400));
      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: basePlaylist.name,
          playlistId: basePlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      final portraitNestedScrolls = find.byType(NestedScrollView).evaluate().length;
      final portraitSliverAppBars = find.byType(SliverAppBar).evaluate().length;
      debugPrint('[CHALLENGER_M3] Portrait (599x400) NestedScrollView count: $portraitNestedScrolls, SliverAppBar count: $portraitSliverAppBars');
      expect(portraitNestedScrolls, equals(2), reason: 'BUG: PlaylistViewPage nests NestedScrollView inside NestedScrollView in portrait');
      expect(portraitSliverAppBars, equals(2), reason: 'BUG: PlaylistViewPage renders 2 stacked SliverAppBars in portrait');

      // 2. Transitioning to 600px (600x400):
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      final exception = tester.takeException();
      debugPrint('[CHALLENGER_M3] Caught exception upon 599px -> 600px transition: $exception');
      expect(exception, isA<StackOverflowError>(), reason: 'PlaylistViewPage triggers infinite recursion in _NestedScrollCoordinator upon 600px breakpoint transition');
    });
```

**AFTER**:
```dart
    testWidgets('PlaylistViewPage switches layout precisely at 600px breakpoint', (tester) async {
      // 1. Below 600px (599x400): Portrait layout
      tester.setViewport(const Size(599, 400));
      await tester.pumpWidget(wrapWithE2EProviders(
        PlaylistViewPage(
          playlistName: basePlaylist.name,
          playlistId: basePlaylist.id,
        ),
        ctx,
      ));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsOneWidget);
      expect(find.byType(SliverAppBar), findsOneWidget);

      // 2. Transitioning to 600px (600x400):
      tester.setViewport(const Size(600, 400));
      await tester.pumpAndSettle();
      tester.expectNoOverflow();

      expect(find.byType(NestedScrollView), findsNothing);
      expect(find.byType(SliverAppBar), findsNothing);
      expect(find.byType(BackButton), findsOneWidget);
      expect(find.byType(VerticalDivider), findsOneWidget);
      expect(find.byType(ReorderableListView), findsOneWidget);
    });
```

---

## 5. Verification Method

To independently verify the implementation and test resolution:

1. **Verify Static Analysis**:
   ```bash
   flutter analyze lib/ui/screens/music/playlist_view_page.dart test/e2e/challenger_m3_adversarial_test.dart
   ```
   *Expected*: `No issues found!`

2. **Verify ADV-02 Precision Breakpoint Switching**:
   ```bash
   flutter test test/e2e/challenger_m3_adversarial_test.dart --name "ADV-02"
   ```
   *Expected*: All 3 tests pass (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`), with zero exceptions and 0 `NestedScrollView` widgets in landscape.

3. **Verify Full Adversarial Detail Matrix**:
   ```bash
   flutter test test/e2e/challenger_m3_adversarial_test.dart --name "ADV-01|ADV-02|ADV-04|ADV-05"
   ```
   *Expected*: All detail screens pass across all 8 extreme viewport dimensions.

4. **Verify Baseline Feature 8 Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 8"
   ```
   *Expected*: `T1-PL-01` through `T1-PL-05` pass.

5. **Invalidation Conditions**:
   - Retaining the outer `NestedScrollView` at `lib/ui/screens/music/playlist_view_page.dart:57`.
   - `find.byType(NestedScrollView)` finding more than 0 widgets in landscape (`width >= 600`).
   - `find.byType(SliverAppBar)` finding more than 0 widgets in landscape (`width >= 600`).
   - Throwing any exception during resizing across the 599px to 600px breakpoint.
