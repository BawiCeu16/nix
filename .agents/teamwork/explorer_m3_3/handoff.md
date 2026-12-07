# Handoff Report: FEAT-07 Adaptive Grids & Content Centering

**Explorer**: `explorer_m3_3`  
**Milestone**: `M3_Screens_Grids`  
**Target Files**:
- `lib/ui/screens/music/albums_page.dart`
- `lib/ui/screens/music/artists_page.dart`
- `lib/ui/widgets/common/nix_page_header.dart`
**Associated Files & Contracts**:
- `lib/ui/widgets/tiles/album_card_tile.dart`
- `lib/ui/widgets/common/nix_action_row.dart`
- `PROJECT.md` (FEAT-07 & FEAT-06 specifications)
- `test/e2e/tier1_feature_coverage_test.dart` (Feature 6 & Feature 7)
- `test/e2e/tier2_boundary_corner_test.dart` (Area 5 Cardinality, Area 6 Dialog/Detail)
- `test/e2e/tier4_real_world_scenarios_test.dart` (Scenario 3)

---

## 1. Observation

### 1.1 `AlbumsPage` Grid Configuration
In `lib/ui/screens/music/albums_page.dart` (lines 105–118):
```dart
child: NixScrollbar(
  child: GridView.builder(
    scrollCacheExtent: const .pixels(600.0),
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
    physics: const AlwaysScrollableScrollPhysics(
      parent: BouncingScrollPhysics(),
    ),
    gridDelegate:
        const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.75,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
    itemCount: sortedAlbums.length,
    itemBuilder: (context, index) { ... },
  ),
)
```
- `crossAxisCount: 2` is hardcoded regardless of screen orientation, viewport width, or device type.
- In `AlbumCardTile` (`lib/ui/widgets/tiles/album_card_tile.dart`, lines 83–118), each item is a `Column(mainAxisSize: MainAxisSize.min)` containing:
  - Artwork with `AspectRatio(aspectRatio: 1.0)` (square)
  - Text section (`title` [titleMedium ~20-22px], `subtitle` [bodySmall ~16px], 1px gap, padding `vertical: 6`), requiring ~51–53px of vertical space.
- In landscape orientation (e.g. 844x390 standard landscape, 915x412, or 1280x800 tablet):
  - On 844px wide screen (with 80px rail, available width = 732px; or standalone = 812px), 2 columns means each column is ~360–400px wide.
  - With `childAspectRatio: 0.75`, card height is $400 / 0.75 = 533\text{px}$.
  - A single card is 533px tall on a screen that is only 390px tall (or 360px tall in compact landscape). A single card overflows the entire vertical screen.

### 1.2 `ArtistsPage` Grid Configuration
In `lib/ui/screens/music/artists_page.dart` (lines 88–121):
```dart
final crossAxisCount = context
    .watch<SettingsProvider>()
    .artistGridCrossAxisCount;
final isDense = crossAxisCount > 2;
final isVeryDense = crossAxisCount > 3;
final double gridSpacing = isVeryDense
    ? 8.0
    : (isDense ? 12.0 : 16.0);
...
sliver: SliverGrid(
  gridDelegate:
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: gridSpacing,
        crossAxisSpacing: gridSpacing,
        childAspectRatio: 0.8,
      ),
  delegate: SliverChildBuilderDelegate((context, index) { ... })
)
```
- `crossAxisCount` strictly reads `settings.artistGridCrossAxisCount`, which defaults to 2 (user selectable in portrait settings between 2, 3, or 4).
- In landscape orientation (width > height), 2 columns produces circular avatars and artist cards that are ~400px wide and 500px tall.
- In `SliverChildBuilderDelegate` (lines 132–141), `titleSize`, `iconSize`, `spacerHeight`, and `cardPadding` are determined solely by portrait `crossAxisCount > 2` and `crossAxisCount > 3`. They do not adapt to landscape screen width or density.

### 1.3 `NixPageHeader` Dimensions and Overflow
In `lib/ui/widgets/common/nix_page_header.dart` (lines 33–90):
```dart
return Padding(
  padding: const EdgeInsets.symmetric(vertical: 24),
  child: Column(
    children: [
      if (!hideArtwork) ...[
        SizedBox(
          width: 300,
          height: 300,
          child: customArtwork != null
              ? Center(
                  child: OverflowBox(
                    maxWidth: 360,
                    maxHeight: 300,
                    child: customArtwork,
                  ),
                )
              : ...
        ),
        const SizedBox(height: 24),
      ],
      Text(
        title,
        style: textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: colorScheme.onSurface,
        ),
        textAlign: TextAlign.center,
      ),
      const SizedBox(height: 6),
      Text(
        subtitle,
        style: textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      if (actionRow != null) ...[const SizedBox(height: 24), actionRow!],
    ],
  ),
);
```
- Artwork container is fixed at `300x300` px.
- Vertical padding is fixed at `vertical: 24` (48px total).
- Spacing is fixed at 24px before and after text.
- `title` lacks `maxLines` and `overflow: TextOverflow.ellipsis`. Long titles wrap indefinitely.
- Total vertical height of `NixPageHeader` is:
  $24 + 300 + 24 + 28 + 6 + 16 + 24 + 48 + 24 = 494\text{px}$.
- When rendered on a landscape screen with height 360–390px (or 320px in ultraShort):
  - In `test/e2e/tier1_feature_coverage_test.dart` (`T1-ART-05`), executing `tap(find.text('Shuffle'))` produced:
    ```
    Warning: A call to tap() with finder "Found 1 widget with text 'Shuffle'"
    derived an Offset (Offset(228.0, 506.0)) outside the bounds of root (844.0, 390.0).
    ```
    The action row was pushed to Y=506px because the un-split header is 494px tall.

### 1.4 Co-Location of Detail Pages and Pending Timer Bug
- `AlbumTracksPage` is defined within `lib/ui/screens/music/albums_page.dart` (lines 146–349).
- `ArtistTracksPage` is defined within `lib/ui/screens/music/artists_page.dart` (lines 236–373).
- In `_AlbumTracksPageState.initState` (`albums_page.dart:168–174`):
  ```dart
  Future.delayed(const Duration(milliseconds: 150), () {
    if (mounted) {
      setState(() {
        _cdState = CDCoverState.halfOpen;
      });
    }
  });
  ```
  Running `flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 6"` triggers:
  ```
  A Timer is still pending even after the widget tree was disposed.
  'package:flutter_test/src/binding.dart': Failed assertion: line 2543 pos 12: '!timersPending'
  Failing tests: T1-ALB-03 and T1-ALB-05.
  ```
  The unmanaged `Future.delayed` leaks an active timer after test teardown.

---

## 2. Logic Chain

### Step 1: Solving Hardcoded Grid Columns in `AlbumsPage`
1. Observation 1.1 showed that `AlbumsPage` hardcodes 2 columns with aspect ratio 0.75, yielding 400px wide cards in landscape that exceed the entire screen height.
2. In `PROJECT.md` line 25:
   `FEAT-07: Adaptive Grids & Content Centering: Responsive grid delegates for AlbumsPage and ArtistsPage (SliverGridDelegateWithMaxCrossAxisExtent), and max-width list constraining`
3. We replace `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, ...)` with:
   `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 200.0, childAspectRatio: 0.72, crossAxisSpacing: 12.0, mainAxisSpacing: 12.0)`
4. Let us verify the column counts and widths mathematically for $W_{\text{avail}} = W_{\text{screen}} - W_{\text{rail}} - 32$:
   - **Portrait Phone ($W=390$)**: $W_{\text{avail}} = 358$. Columns = $\lceil 358 / 200 \rceil = 2$. Column width = $(358 - 12) / 2 = 173\text{px}$. Perfectly preserves existing 2-column portrait appearance!
   - **Compact Landscape ($W=640$, 80px rail)**: $W_{\text{avail}} = 528$. Columns = $\lceil 528 / 200 \rceil = 3$. Column width = $(528 - 24) / 3 = 168\text{px}$.
   - **Standard Landscape ($W=844$, 80px rail)**: $W_{\text{avail}} = 732$. Columns = $\lceil 732 / 200 \rceil = 4$. Column width = $(732 - 36) / 4 = 174\text{px}$.
   - **Standard Landscape ($W=844$, standalone test without rail)**: $W_{\text{avail}} = 812$. Columns = $\lceil 812 / 200 \rceil = 5$. Column width = $(812 - 48) / 5 = 152.8\text{px}$.
   - **Tablet Landscape ($W=1280$, 80px rail)**: $W_{\text{avail}} = 1168$. Columns = $\lceil 1168 / 200 \rceil = 6$. Column width = $(1168 - 60) / 6 = 184.6\text{px}$.
   - **Tablet Landscape ($W=1280$, standalone)**: $W_{\text{avail}} = 1248$. Columns = $\lceil 1248 / 200 \rceil = 7$. Column width = $(1248 - 72) / 7 = 168\text{px}$.
5. **Card Aspect Ratio Verification**:
   - In `AlbumCardTile`, artwork is square ($W \times W$), text section requires ~51px.
   - For column width $W = 152.8\text{px}$:
     - At `childAspectRatio: 0.75`: Cell height is $152.8 / 0.75 = 203.7\text{px}$. Text room = $203.7 - 152.8 = 50.9\text{px}$ (tight margin).
     - At `childAspectRatio: 0.72`: Cell height is $152.8 / 0.72 = 212.2\text{px}$. Text room = $212.2 - 152.8 = 59.4\text{px}$.
     - This gives comfortable margin against font variations and guarantees zero `RenderFlex` overflow across all screen widths.

### Step 2: Solving Adaptive Scaling in `ArtistsPage`
1. Observation 1.2 showed that `ArtistsPage` strictly reads `artistGridCrossAxisCount` (default 2), which balloons avatar cards to 400px in landscape.
2. The user's portrait setting (2, 3, or 4 columns) must be preserved when in portrait mode (`MediaQuery.sizeOf(context).width <= MediaQuery.sizeOf(context).height` or `width < 600`).
3. In landscape mode (`isLandscape = width > height`):
   - Use `SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 160.0, childAspectRatio: 0.85, crossAxisSpacing: 12.0, mainAxisSpacing: 12.0)`.
   - On 844px landscape with rail: $W_{\text{avail}} = 732$. Columns = $\lceil 732 / 160 \rceil = 5$. Column width = $136.8\text{px}$. Card height = $160\text{px}$.
   - On 1280px tablet landscape: Columns = $\lceil 1168 / 160 \rceil = 8$. Column width = $137.5\text{px}$.
4. Inside `SliverChildBuilderDelegate`:
   - Compute `effectiveColumns`:
     ```dart
     final bool isLandscape = MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
     final int effectiveColumns = isLandscape
         ? (MediaQuery.sizeOf(context).width / 160).round().clamp(3, 8)
         : crossAxisCount;
     final bool isDense = effectiveColumns > 2;
     final bool isVeryDense = effectiveColumns > 3;
     ```
   - This ensures `titleSize`, `iconSize`, `spacerHeight`, and `cardPadding` correctly adjust for the higher column count in landscape.

### Step 3: Resolving `NixPageHeader` Compact Landscape Layout
1. Observation 1.3 demonstrated that `NixPageHeader` occupies ~494px vertically due to hardcoded 300x300 artwork, 24px vertical padding, and 24px spacers, pushing buttons below 390px viewports (Offset Y=506 in T1-ART-05).
2. `NixPageHeader` needs an adaptive size mode:
   ```dart
   final size = MediaQuery.sizeOf(context);
   final bool isCompact = size.height < 500 || (size.width > size.height && size.width >= 600);
   final double effectiveArtworkSize = artworkSize ?? (isCompact ? 160.0 : 300.0);
   final EdgeInsetsGeometry effectivePadding = padding ?? EdgeInsets.symmetric(
     vertical: isCompact ? 12.0 : 24.0,
   );
   final double spacing = isCompact ? 10.0 : 24.0;
   ```
3. `customArtwork` scaling:
   - Wrapping `customArtwork` in `FittedBox(fit: BoxFit.contain, child: customArtwork)` inside `SizedBox(width: effectiveArtworkSize, height: effectiveArtworkSize)` ensures that any custom artwork (such as `NixCustomizableCDWidget` with size 220, or `NixPlaylistCover` with size 300) automatically scales down to 160x160 without clipping or distorting.
4. Text overflow defense:
   - Add `maxLines: 2, overflow: TextOverflow.ellipsis` to `title`.
   - Add `maxLines: 1, overflow: TextOverflow.ellipsis` to `subtitle`.
5. Total height in compact landscape:
   $12 + 160 + 10 + 44 + 4 + 16 + 10 + 40 + 12 = 308\text{px}$.
   This comfortably fits within 360px and 390px landscape viewports and prevents all button clipping warnings.

### Step 4: Resolving Pending Timer in `_AlbumTracksPageState`
1. Observation 1.4 revealed that `Future.delayed(Duration(milliseconds: 150), ...)` causes `T1-ALB-03` and `T1-ALB-05` to fail due to uncancelled fake timers.
2. Replace `Future.delayed` with an explicit `Timer? _cdTimer` and cancel it in `dispose()`:
   ```dart
   Timer? _cdTimer;
   @override
   void initState() {
     super.initState();
     _controller = AlbumsPageController();
     _cdTimer = Timer(const Duration(milliseconds: 150), () {
       if (mounted) setState(() => _cdState = CDCoverState.halfOpen);
     });
   }
   @override
   void dispose() {
     _cdTimer?.cancel();
     _controller.dispose();
     super.dispose();
   }
   ```

---

## 3. Caveats

1. **Detail Screen Split Views (FEAT-06)**:
   - `AlbumsPage` and `AlbumTracksPage` reside in the single file `lib/ui/screens/music/albums_page.dart`.
   - `ArtistsPage` and `ArtistTracksPage` reside in the single file `lib/ui/screens/music/artists_page.dart`.
   - While this investigation focuses on FEAT-07 (Adaptive Grids & Content Centering for `AlbumsPage`, `ArtistsPage`, and `NixPageHeader`), `worker_m3` must apply both FEAT-07 and FEAT-06 edits cleanly within these files.
2. **`SettingsProvider.artistGridCrossAxisCount` User Persistence**:
   - The user preference in settings is an explicit user choice for portrait mode. Our blueprint respects this user setting in portrait while gracefully taking over with `SliverGridDelegateWithMaxCrossAxisExtent` in landscape.
3. **Plugin Manifest Warnings in Test Output**:
   - The warning `Package on_audio_query_forked:android references on_audio_query_android:android...` printed during `flutter test` is an external plugin packaging quirk and does not affect test execution or code correctness.

---

## 4. Conclusion & Concrete Implementation Blueprint

### 4.1 Changes to `lib/ui/screens/music/albums_page.dart`

#### Grid Delegate in `AlbumsPage` (around line 111):
**Before:**
```dart
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 0.75,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
```
**After:**
```dart
                      gridDelegate:
                          const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 200.0,
                            childAspectRatio: 0.72,
                            crossAxisSpacing: 12.0,
                            mainAxisSpacing: 12.0,
                          ),
```

#### Timer Cleanup in `_AlbumTracksPageState` (around line 160):
**Before:**
```dart
class _AlbumTracksPageState extends State<AlbumTracksPage> {
  late final AlbumsPageController _controller;
  CDCoverState _cdState = CDCoverState.closed;

  @override
  void initState() {
    super.initState();
    _controller = AlbumsPageController();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _cdState = CDCoverState.halfOpen;
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
```
**After:**
```dart
import 'dart:async'; // Add at top if not present

class _AlbumTracksPageState extends State<AlbumTracksPage> {
  late final AlbumsPageController _controller;
  CDCoverState _cdState = CDCoverState.closed;
  Timer? _cdTimer;

  @override
  void initState() {
    super.initState();
    _controller = AlbumsPageController();
    _cdTimer = Timer(const Duration(milliseconds: 150), () {
      if (mounted) {
        setState(() {
          _cdState = CDCoverState.halfOpen;
        });
      }
    });
  }

  @override
  void dispose() {
    _cdTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }
```

---

### 4.2 Changes to `lib/ui/screens/music/artists_page.dart`

#### Adaptive Grid Delegate and Density in `ArtistsPage` (around lines 88–142):
**Before:**
```dart
            body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final sortedArtists = _controller.getSortedArtists(music.artists);
              final crossAxisCount = context
                  .watch<SettingsProvider>()
                  .artistGridCrossAxisCount;
              final isDense = crossAxisCount > 2;
              final isVeryDense = crossAxisCount > 3;
              final double gridSpacing = isVeryDense
                  ? 8.0
                  : (isDense ? 12.0 : 16.0);

              return NixRefreshableList(
                isEmpty: sortedArtists.isEmpty,
                onRefresh: () async => await music.scanDevice(),
                emptyState: const NixEmptyState(
                  icon: FlutterRemix.user_4_line,
                  title: "No artists found",
                ),
                child: NixScrollbar(
                  child: CustomScrollView(
                    scrollCacheExtent: const .pixels(600.0),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: gridSpacing,
                                crossAxisSpacing: gridSpacing,
                                childAspectRatio: 0.8,
                              ),
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final crossAxisCount = context
                                .watch<SettingsProvider>()
                                .artistGridCrossAxisCount;
                            final isDense = crossAxisCount > 2;
                            final isVeryDense = crossAxisCount > 3;

                            final double titleSize = isVeryDense
                                ? 12
                                : (isDense ? 14 : 16);
                            final double iconSize = isVeryDense
                                ? 24
                                : (isDense ? 36 : 48);
                            final double spacerHeight = isDense ? 8 : 12;
                            final double cardPadding = isVeryDense
                                ? 4.0
                                : (isDense ? 8.0 : 12.0);
```
**After:**
```dart
            body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final sortedArtists = _controller.getSortedArtists(music.artists);
              final crossAxisCount = context
                  .watch<SettingsProvider>()
                  .artistGridCrossAxisCount;
              final screenSize = MediaQuery.sizeOf(context);
              final bool isLandscape = screenSize.width > screenSize.height;

              final int effectiveColumns = isLandscape
                  ? (screenSize.width / 160).round().clamp(3, 8)
                  : crossAxisCount;
              final isDense = effectiveColumns > 2;
              final isVeryDense = effectiveColumns > 3;
              final double gridSpacing = isVeryDense
                  ? 8.0
                  : (isDense ? 12.0 : 16.0);

              final gridDelegate = isLandscape
                  ? const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 160.0,
                      mainAxisSpacing: 12.0,
                      crossAxisSpacing: 12.0,
                      childAspectRatio: 0.85,
                    )
                  : SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: gridSpacing,
                      crossAxisSpacing: gridSpacing,
                      childAspectRatio: 0.8,
                    );

              return NixRefreshableList(
                isEmpty: sortedArtists.isEmpty,
                onRefresh: () async => await music.scanDevice(),
                emptyState: const NixEmptyState(
                  icon: FlutterRemix.user_4_line,
                  title: "No artists found",
                ),
                child: NixScrollbar(
                  child: CustomScrollView(
                    scrollCacheExtent: const .pixels(600.0),
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        sliver: SliverGrid(
                          gridDelegate: gridDelegate,
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final double titleSize = isVeryDense
                                ? 12
                                : (isDense ? 14 : 16);
                            final double iconSize = isVeryDense
                                ? 24
                                : (isDense ? 36 : 48);
                            final double spacerHeight = isDense ? 8 : 12;
                            final double cardPadding = isVeryDense
                                ? 4.0
                                : (isDense ? 8.0 : 12.0);
```

---

### 4.3 Changes to `lib/ui/widgets/common/nix_page_header.dart`

**Full Replacement Blueprint for `NixPageHeader`:**
```dart
import 'package:flutter/material.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:on_audio_query_forked/on_audio_query.dart';
import 'package:nix/ui/widgets/common/nix_artwork.dart';
import 'package:nix/models/settings/artwork_quality.dart';

class NixPageHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final int? trackId;
  final IconData fallbackIcon;
  final Widget? actionRow;
  final bool hideArtwork;
  final Widget? customArtwork;
  final double? artworkSize;
  final EdgeInsetsGeometry? padding;

  const NixPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.trackId,
    this.fallbackIcon = FlutterRemix.play_list_fill,
    this.actionRow,
    this.hideArtwork = false,
    this.customArtwork,
    this.artworkSize,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final mediaSize = MediaQuery.sizeOf(context);
    final bool isCompact =
        mediaSize.height < 500 || (mediaSize.width > mediaSize.height && mediaSize.width >= 600);

    final double effectiveArtworkSize = artworkSize ?? (isCompact ? 160.0 : 300.0);
    final EdgeInsetsGeometry effectivePadding = padding ??
        EdgeInsets.symmetric(vertical: isCompact ? 12.0 : 24.0);
    final double spacing = isCompact ? 10.0 : 24.0;

    return Padding(
      padding: effectivePadding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!hideArtwork) ...[
            SizedBox(
              width: effectiveArtworkSize,
              height: effectiveArtworkSize,
              child: customArtwork != null
                  ? Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: customArtwork,
                      ),
                    )
                  : (trackId != null
                        ? NixArtwork(
                            id: trackId!,
                            type: ArtworkType.AUDIO,
                            fit: BoxFit.cover,
                            width: effectiveArtworkSize,
                            height: effectiveArtworkSize,
                            quality: NixArtworkQuality.high,
                          )
                        : Container(
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Icon(
                              fallbackIcon,
                              size: effectiveArtworkSize * 0.35,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          )),
            ),
            SizedBox(height: spacing),
          ],
          Text(
            title,
            style: (isCompact ? textTheme.titleLarge : textTheme.headlineSmall)?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (actionRow != null) ...[
            SizedBox(height: spacing),
            actionRow!,
          ],
        ],
      ),
    );
  }
}
```

---

## 5. Verification Method

To independently verify this implementation:

1. **Verify Albums Page & Detail Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 6"
   ```
   *Expected*: All 5 tests (`T1-ALB-01` through `T1-ALB-05`) pass with zero pending timer errors.

2. **Verify Artists Page & Detail Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Feature 7"
   ```
   *Expected*: All 5 tests (`T1-ART-01` through `T1-ART-05`) pass with zero out-of-bounds tap warnings on `Shuffle` (Y=506 warning eliminated).

3. **Verify Boundary Cardinality Tests**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-CARDINALITY-01"
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-CARDINALITY-06"
   ```
   *Expected*: Both tests pass without any `RenderFlex` overflow at 0 items (empty state) and 48 items at 1280x800 tablet resolution.

4. **Verify Real-World Exploration Scenario**:
   ```bash
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 3"
   ```
   *Expected*: Scenario 3 passes completely in landscape (844x390).

5. **Static Analysis**:
   ```bash
   dart analyze lib/ui/screens/music/albums_page.dart lib/ui/screens/music/artists_page.dart lib/ui/widgets/common/nix_page_header.dart
   ```
   *Expected*: Zero errors, zero warnings.

6. **Invalidation Conditions**:
   - Any modification that restores a hardcoded `crossAxisCount: 2` in `AlbumsPage` or `ArtistsPage` in landscape.
   - Any modification to `childAspectRatio` in `AlbumsPage` that exceeds 0.74 (which causes text overflow on column widths below 155px).
   - Any change removing `_cdTimer?.cancel()` in `_AlbumTracksPageState.dispose()`.
