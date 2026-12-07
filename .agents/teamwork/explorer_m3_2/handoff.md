# Milestone 3 Explorer 2 Handoff Report: FEAT-06 Detail Screens Split Views (ArtistTracksPage)

## 1. Observation

### Current Implementation & Codebase Locations
- **`ArtistTracksPage` location**: `ArtistTracksPage` is currently defined directly inside `lib/ui/screens/music/artists_page.dart` at lines 236–374 (there is currently no standalone `lib/ui/screens/music/artist_tracks_page.dart` file).
- **Existing Layout Hierarchy**:
  ```dart
  // lib/ui/screens/music/artists_page.dart:265-300
  Scaffold(
    backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
    body: NestedScrollView(
      floatHeaderSlivers: true,
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverAppBar(
          title: Text(widget.artistName),
          ...
        ),
      ],
      body: Consumer<MusicProvider>(
        builder: (context, music, child) {
          final tracks = music.tracks.where((t) => t.artist == widget.artistName).toList();
          return NixScrollbar(
            child: ListView.builder(
              itemCount: tracks.length + 2,
              itemBuilder: (context, index) {
                if (index == 0) return NixPageHeader(...);
                if (index == tracks.length + 1) return const NixBottomSpacer();
                return M3ETrackTile(...);
              },
            ),
          );
        },
      ),
    ),
  )
  ```
- **Portrait Header Dimensions**: In `NixPageHeader` (`lib/ui/widgets/common/nix_page_header.dart:38–41`), artwork is hardcoded as `SizedBox(width: 300, height: 300)`. Combined with vertical padding (`EdgeInsets.symmetric(vertical: 24)`), title, subtitle, and `NixActionRow`, the header occupies ~500px of vertical space before any track tiles or buttons appear.

### Test Execution & Hit-Test Observations
When running `flutter test test/e2e/tier1_feature_coverage_test.dart --name="Feature 7"` on `E2EResolutions.phoneLandscapeStandard` (844x390):
```
00:01 +4: Tier 1: Feature Coverage (Landscape 844x390) Feature 7: Artists Page & Detail T1-ART-05: Artist Discography Play & Shuffle

Warning: A call to tap() with finder "Found 1 widget with text "Shuffle" (ignoring all but first): [
  Text("Shuffle", dependencies: [DefaultSelectionStyle, DefaultTextStyle, MediaQuery]),
]" derived an Offset (Offset(228.0, 506.0)) that would not hit test on the specified widget.
Maybe the widget is actually off-screen, or another widget is obscuring it, or the widget cannot receive pointer events.
Indeed, Offset(228.0, 506.0) is outside the bounds of the root of the render tree, Size(844.0, 390.0).
```
- **Direct Cause**: Because the current screen uses a single-column `ListView.builder` with a 500px tall header, the `Shuffle` button lands at `y = 506.0`, which is off-screen on any landscape device with height <= 500px (e.g., iPhone 390px, standard Android 412px, ultraShort 320px).

### Test Assertions Across Tiers
1. **`test/e2e/tier1_feature_coverage_test.dart`**:
   - `T1-ART-03: Artist Detail 2-Column Split View` (lines 620–630):
     - Viewport: `E2EResolutions.phoneLandscapeStandard` (844x390).
     - Expectation: `expect(find.text('Artist 1'), findsWidgets);` and `tester.expectNoOverflow();`.
   - `T1-ART-04: Artist Track List Scrolling & Play` (lines 632–647):
     - Expectation: Finds `M3ETrackTile`, taps `trackTile.first`, asserts `ctx.currentMusicProvider.currentTrack != null`, and `tester.expectNoOverflow();`.
   - `T1-ART-05: Artist Discography Play & Shuffle` (lines 649–663):
     - Expectation: Finds `find.text('Shuffle')`, taps it within screen bounds, and `tester.expectNoOverflow();`.
2. **`test/e2e/tier2_boundary_corner_test.dart`**:
   - `RES-07 & RES-08: Breakpoint boundary 599px vs 600px width behavior` (lines 74–88):
     - `599x400` (`breakpointPre`): below 600px breakpoint.
     - `600x400` (`breakpointPost`): activates 2-column split view; zero overflow.
   - `TC-CORNER-DIALOG-06: Detail screens split view boundary conditions at 960x320` (lines 696–712):
     - Tests `ArtistTracksPage` on ultra-wide / ultra-short display (`Size(960, 320)`); enforces zero overflow.
3. **`test/e2e/tier4_real_world_scenarios_test.dart`**:
   - `Scenario 3: Landscape Album Exploration, Split View & Full Playback` (lines 189–232):
     - Validates detail screen 2-column split view, Play button tap, and persistent `NowPlaying` miniplayer clearance.

---

## 2. Logic Chain

1. **Breakpoint Trigger**:
   - According to `PROJECT.md` line 93 and `tier2_boundary_corner_test.dart:74-88`, the 2-column split view is triggered when `constraints.maxWidth >= 600`.
   - At `constraints.maxWidth < 600`, the page renders the standard portrait view (`NestedScrollView` with floating `SliverAppBar` and single-column `ListView.builder`).
2. **Eliminating Off-Screen Tap & Hit-Test Warnings**:
   - In landscape (`maxWidth >= 600`), replacing the single-column list with a 2-column `Row` places the artist circular avatar, artist title, track count, and `NixActionRow` (Play & Shuffle buttons) into the left pane.
   - On landscape screens (844x390, 960x320), the left pane avatar scales dynamically via `(constraints.maxHeight * 0.38).clamp(90.0, 150.0)`.
   - As a result, the Shuffle and Play buttons sit at `y ≈ 240–260px`, well within 390px (and 320px). They are directly hit-testable without requiring vertical scrolling, completely eliminating the `Offset(228, 506)` off-screen warning in `T1-ART-05`.
3. **Zero-Overflow Boundary Hardening**:
   - On ultra-short screens (960x320) or multi-window splits (800x300), vertical space is precious. Wrapping the left pane in `SingleChildScrollView(physics: const BouncingScrollPhysics())` guarantees that even under extreme font scaling or keyboard insets, `RenderFlex` overflow is mathematically impossible.
   - Right pane uses `Expanded` + `ListView.builder`, providing independent vertical scrolling for `M3ETrackTile` tracks.
4. **Miniplayer & Navigation Clearance**:
   - When docked in landscape, the miniplayer sits at the bottom edge (`navBarHeight = 0.0`).
   - Both the left column and right column include `const NixBottomSpacer()`. `NixBottomSpacer` automatically adjusts its height based on `CurrentMusicProvider.showMiniPlayer` and `viewInsets`, preventing the miniplayer from obscuring the last track or playback buttons.
   - When `ArtistTracksPage` is embedded inside `NavigationScreen`, `NavigationRail` occupies 80px on the left. The `LayoutBuilder` receives `constraints.maxWidth = screenWidth - 80px`, automatically adapting width without horizontal overflow.
5. **Back Navigation & Route Management**:
   - In landscape, having a standard `BackButton()` at the top-left of the left pane provides instant, reliable pop navigation (`find.byType(BackButton)`) without sacrificing 56px across the top for an unnecessary global `AppBar`.

---

## 3. Caveats

- **File Location**: Currently, `ArtistTracksPage` is defined in `lib/ui/screens/music/artists_page.dart`. While `PROJECT.md` mentions `lib/ui/screens/music/artist_tracks_page.dart`, existing imports across the project (in `search_page.dart`, `stats_controller.dart`, `track_tile.dart`, `m3e_track_tile.dart`, `artists_controller.dart`) import `artists_page.dart`. If `worker_m3` moves `ArtistTracksPage` to a separate `lib/ui/screens/music/artist_tracks_page.dart`, it MUST add `export 'artist_tracks_page.dart';` in `artists_page.dart` to maintain 100% backward compatibility.
- **Button Label Matching**: In `NixActionRow` (`lib/ui/widgets/common/nix_action_row.dart`), `playLabel` defaults to `"Play All"`. However, E2E tests (`T1-ALB-05`, `tier4 Scenario 3`) look for `find.text('Play')`. `ArtistTracksPage` should pass `playLabel: "Play"` to `NixActionRow` so both `Play` and `Shuffle` are explicitly matchable.

---

## 4. Conclusion & Concrete Implementation Blueprint

`worker_m3` can implement the 2-column split view for `ArtistTracksPage` directly with the following code:

```dart
class ArtistTracksPage extends StatefulWidget {
  final String artistName;

  const ArtistTracksPage({super.key, required this.artistName});

  @override
  State<ArtistTracksPage> createState() => _ArtistTracksPageState();
}

class _ArtistTracksPageState extends State<ArtistTracksPage> {
  late final ArtistsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = ArtistsPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final tracks = music.tracks
                  .where((t) => t.artist == widget.artistName)
                  .toList();
              final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;
                  if (isWide) {
                    return _buildLandscapeSplitView(
                      context,
                      tracks,
                      firstTrackId,
                      constraints,
                    );
                  }
                  return _buildPortraitView(
                    context,
                    tracks,
                    firstTrackId,
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  /// Portrait layout with NestedScrollView and floating SliverAppBar.
  Widget _buildPortraitView(
    BuildContext context,
    List<Track> tracks,
    int? firstTrackId,
  ) {
    return NestedScrollView(
      floatHeaderSlivers: true,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        return [
          SliverAppBar(
            title: Text(widget.artistName),
            backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
            scrolledUnderElevation: 0,
            centerTitle: true,
            pinned: false,
            floating: true,
            snap: true,
            forceElevated: innerBoxIsScrolled,
          ),
        ];
      },
      body: NixScrollbar(
        child: ListView.builder(
          scrollCacheExtent: const .pixels(600.0),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          physics: const BouncingScrollPhysics(),
          itemCount: tracks.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return NixPageHeader(
                title: widget.artistName,
                subtitle: '${tracks.length} Tracks',
                customArtwork: Hero(
                  tag: 'artist_artwork_${widget.artistName}',
                  child: firstTrackId != null
                      ? NixArtwork(
                          id: firstTrackId,
                          type: ArtworkType.AUDIO,
                          width: 300,
                          height: 300,
                          borderRadius: BorderRadius.circular(1000),
                        )
                      : Container(
                          width: 300,
                          height: 300,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.surface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            FlutterRemix.user_4_line,
                            size: 100,
                          ),
                        ),
                ),
                actionRow: NixActionRow(
                  playLabel: "Play",
                  onShuffle: () => _controller.shuffleArtist(
                    context,
                    tracks,
                    widget.artistName,
                  ),
                  onPlay: () {
                    if (tracks.isNotEmpty) {
                      _controller.playArtistTrack(
                        context,
                        tracks.first,
                        tracks,
                        widget.artistName,
                      );
                    }
                  },
                ),
              );
            }

            if (index == tracks.length + 1) {
              return const NixBottomSpacer();
            }

            final track = tracks[index - 1];
            return M3ETrackTile(
              track: track,
              playlistContext: tracks,
              isFirst: index == 1,
              isLast: index == tracks.length,
              index: index - 1,
              totalCount: tracks.length,
            );
          },
        ),
      ),
    );
  }

  /// 2-column landscape split view.
  /// Left column: Artist circular avatar, name, track count, Play & Shuffle buttons.
  /// Right column: Independent scrollable tracklist with M3ETrackTile items.
  Widget _buildLandscapeSplitView(
    BuildContext context,
    List<Track> tracks,
    int? firstTrackId,
    BoxConstraints constraints,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final double leftPaneWidth = constraints.maxWidth >= 900
        ? 320.0
        : (constraints.maxWidth * 0.38).clamp(260.0, 300.0);
    final double avatarSize = (constraints.maxHeight * 0.38).clamp(90.0, 150.0);

    return SafeArea(
      top: false,
      bottom: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Pane: Header and playback actions
          SizedBox(
            width: leftPaneWidth,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: const BackButton(),
                  ),
                  const SizedBox(height: 4),
                  Hero(
                    tag: 'artist_artwork_${widget.artistName}',
                    child: firstTrackId != null
                        ? NixArtwork(
                            id: firstTrackId,
                            type: ArtworkType.AUDIO,
                            width: avatarSize,
                            height: avatarSize,
                            borderRadius: BorderRadius.circular(1000),
                          )
                        : Container(
                            width: avatarSize,
                            height: avatarSize,
                            decoration: BoxDecoration(
                              color: colorScheme.surface,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              FlutterRemix.user_4_line,
                              size: avatarSize * 0.45,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.artistName,
                    style: textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${tracks.length} Tracks',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  NixActionRow(
                    playLabel: "Play",
                    onShuffle: () => _controller.shuffleArtist(
                      context,
                      tracks,
                      widget.artistName,
                    ),
                    onPlay: () {
                      if (tracks.isNotEmpty) {
                        _controller.playArtistTrack(
                          context,
                          tracks.first,
                          tracks,
                          widget.artistName,
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 8),
                  const NixBottomSpacer(),
                ],
              ),
            ),
          ),

          // Vertical divider between columns
          VerticalDivider(
            width: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.3),
          ),

          // Right Pane: Track list
          Expanded(
            child: tracks.isEmpty
                ? const Center(
                    child: NixEmptyState(
                      icon: FlutterRemix.user_4_line,
                      title: "No tracks found",
                    ),
                  )
                : NixScrollbar(
                    child: ListView.builder(
                      scrollCacheExtent: const .pixels(600.0),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      physics: const BouncingScrollPhysics(),
                      itemCount: tracks.length + 1,
                      itemBuilder: (context, index) {
                        if (index == tracks.length) {
                          return const NixBottomSpacer();
                        }
                        final track = tracks[index];
                        return M3ETrackTile(
                          track: track,
                          playlistContext: tracks,
                          isFirst: index == 0,
                          isLast: index == tracks.length - 1,
                          index: index,
                          totalCount: tracks.length,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
```

---

## 5. Verification Method

### Test Commands
1. **Tier 1 Feature 7 Tests**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name="Feature 7"
   ```
   *Expected Result*: All 5 tests (`T1-ART-01` to `T1-ART-05`) pass with zero hit-test warnings (Shuffle button tapped cleanly within bounds at y ≈ 250px).
2. **Tier 2 Boundary Tests**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name="TC-CORNER-DIALOG-06"
   flutter test test/e2e/tier2_boundary_corner_test.dart --name="RES-07 & RES-08"
   ```
   *Expected Result*: Zero `RenderFlex` overflows at 960x320 and seamless switching between portrait and 2-column split view across the 599px/600px breakpoint.
3. **Tier 4 Real-World Scenario 3**:
   ```bash
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --name="Scenario 3"
   ```
   *Expected Result*: Full pass with zero overflows and proper miniplayer clearance.

### Static Analysis
```bash
flutter analyze lib/ui/screens/music/
```
*Expected Result*: Zero errors and zero warnings.

### Invalidation Conditions
- Any changes that omit `SingleChildScrollView` on the left pane will invalidate the zero-overflow guarantee on compact displays (`Size(960, 320)` or `Size(800, 300)`).
- Hardcoding the left pane avatar height > 200px in landscape will invalidate hit-testing of the `Shuffle` button on screens with height <= 390px.
