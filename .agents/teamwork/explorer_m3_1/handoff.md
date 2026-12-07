# Milestone 3 Explorer 1 Handoff Report: FEAT-06 Detail Screens Split Views (AlbumTracksPage & PlaylistViewPage)

**Explorer**: `explorer_m3_1`  
**Milestone**: `M3_Screens_Grids`  
**Date**: 2026-11-04  
**Target Files**:
- `lib/ui/screens/music/albums_page.dart` (contains `AlbumTracksPage` lines 146–349)
- `lib/ui/screens/music/playlist_view_page.dart` (lines 1–230)
- `lib/ui/widgets/common/nix_page_header.dart` (lines 1–93)
- `lib/ui/widgets/common/nix_action_row.dart` (lines 1–54)
- `lib/ui/widgets/common/nix_bottom_spacer.dart` (lines 1–172)
- `lib/ui/screens/music/controllers/playlists_controller.dart` (lines 139–160)

---

## 1. Observation

### 1.1 Existing File Locations & Class Declarations
- **`AlbumTracksPage` location**: `AlbumTracksPage` is declared in `lib/ui/screens/music/albums_page.dart` at line 146:
  ```dart
  class AlbumTracksPage extends StatefulWidget {
    final String albumTitle;
    final String albumArtist;
    const AlbumTracksPage({
      super.key,
      required this.albumTitle,
      required this.albumArtist,
    });
  ```
  *Note*: There is currently no file named `lib/ui/screens/music/album_tracks_page.dart`. All tests and existing app routes import `package:nix/ui/screens/music/albums_page.dart`.
- **`PlaylistViewPage` location**: `PlaylistViewPage` is declared in `lib/ui/screens/music/playlist_view_page.dart` at line 18:
  ```dart
  class PlaylistViewPage extends StatefulWidget {
    final String playlistName;
    final String? playlistId;
    const PlaylistViewPage({
      super.key,
      this.playlistName = "Unknown Playlist",
      this.playlistId,
    });
  ```

### 1.2 Current Layout Hierarchy in Detail Screens
Both `AlbumTracksPage` and `PlaylistViewPage` currently implement a single-column sliver layout:
```dart
// albums_page.dart:205-344 and playlist_view_page.dart:55-224
Scaffold(
  backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
  body: NestedScrollView(
    floatHeaderSlivers: true,
    headerSliverBuilder: (context, innerBoxIsScrolled) => [
      SliverAppBar(
        title: Text(...),
        scrolledUnderElevation: 0,
        centerTitle: true,
        pinned: false,
        floating: true,
        snap: true,
        forceElevated: innerBoxIsScrolled,
      ),
    ],
    body: NixScrollbar(
      child: ListView.builder( // or ReorderableListView.builder
        itemCount: tracks.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) return NixPageHeader(...);
          if (index == tracks.length + 1) return const NixBottomSpacer();
          final track = tracks[index - 1];
          return M3ETrackTile(...);
        },
      ),
    ),
  ),
)
```

### 1.3 Verbatim Test Failures & Warnings

#### Test Failure 1: Unhandled Pending Timer in `_AlbumTracksPageState`
Command executed:
```bash
flutter test test/e2e/tier1_feature_coverage_test.dart --name "Albums Page & Detail"
```
Verbatim test failure output:
```
00:00 +0: Tier 1: Feature Coverage (Landscape 844x390) Feature 6: Albums Page & Detail T1-ALB-03: Album Detail 2-Column Split View
Pending timers:
Timer (duration: 0:00:00.150000, periodic: false), created:
#0      new FakeTimer._ (package:fake_async/fake_async.dart:342:62)
#1      FakeAsync._createTimer (package:fake_async/fake_async.dart:260:29)
#2      FakeAsync.run.<anonymous closure> (package:fake_async/fake_async.dart:185:15)
#6      _AlbumTracksPageState.initState (package:nix/ui/screens/music/albums_page.dart:168:12)
...
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
The following assertion was thrown running a test:
A Timer is still pending even after the widget tree was disposed.
'package:flutter_test/src/binding.dart':
Failed assertion: line 2543 pos 12: '!timersPending'
Failing tests:
  T1-ALB-03: Album Detail 2-Column Split View
  T1-ALB-05: Album Play & Shuffle Action Row
```
Direct observation at `lib/ui/screens/music/albums_page.dart:168–174`:
```dart
Future.delayed(const Duration(milliseconds: 150), () {
  if (mounted) {
    setState(() {
      _cdState = CDCoverState.halfOpen;
    });
  }
});
```
This unmanaged `Future.delayed` timer is not stored in a `Timer?` handle and not cancelled in `dispose()`. When `pumpAndSettle()` finishes at t=0ms without pumping frames up to 150ms, `testWidgets` invariant verification fails with `!timersPending`.

#### Test Failure 2: Off-Screen Button Tap Warnings in Landscape
When `NixPageHeader` renders in landscape viewports without split view:
Header height is ~494px:
- Padding: 48px
- Artwork container: 300px
- Spacers & text: ~74px
- `NixActionRow`: 48px
- Total: 470–494px.
On standard landscape (844x390, 640x360, 960x320), the Play and Shuffle buttons land at Y ≈ 506.0px.
In `tier1_feature_coverage_test.dart` (Feature 7 / T1-ART-05):
```
Warning: A call to tap() with finder "Found 1 widget with text "Shuffle""
derived an Offset (Offset(228.0, 506.0)) outside the bounds of root (844.0, 390.0).
```

### 1.4 Test Assertions & Contracts across E2E Tiers
1. **`test/e2e/tier1_feature_coverage_test.dart`**:
   - `T1-ALB-03: Album Detail 2-Column Split View` (lines 549–559):
     - Viewport: `E2EResolutions.phoneLandscapeStandard` (844x390).
     - Expectation: `expect(find.text('Album 1'), findsWidgets);` and `tester.expectNoOverflow();`.
   - `T1-ALB-04: CD Widget Interactive Cover Toggle` (lines 561–574):
     - Expectation: `final header = find.text('Album 1').first; await tester.tap(header); tester.expectNoOverflow();`.
   - `T1-ALB-05: Album Play & Shuffle Action Row` (lines 576–590):
     - Expectation: `final playButton = find.text('Play'); if (playButton.evaluate().isNotEmpty) { await tester.tap(playButton.first); } tester.expectNoOverflow();`.
   - `T1-PL-03: Playlist Detail 2-Column Split View` (lines 694–704):
     - Expectation: `expect(find.text('Chill Vibes'), findsWidgets); tester.expectNoOverflow();`.
   - `T1-PL-04: Playlist Track Reordering` (lines 706–718):
     - Expectation: `final reorderableList = find.byType(ReorderableListView); expect(reorderableList.evaluate().isNotEmpty, isTrue); tester.expectNoOverflow();`.
   - `T1-PL-05: Playlist Play & Shuffle Action Row` (lines 720–733):
     - Expectation: Finds Play button, taps it, asserts no overflow.
2. **`test/e2e/tier2_boundary_corner_test.dart`**:
   - `RES-07 & RES-08: Breakpoint boundary 599px vs 600px width behavior` (lines 74–88):
     - Viewport 1: `breakpointPre` (599x400) -> standard layout.
     - Viewport 2: `breakpointPost` (600x400) -> activates 2-column split view.
     - Expectation: `tester.expectNoOverflow();` at both viewports.
   - `TC-CORNER-DIALOG-06: Detail screens split view boundary conditions at 960x320` (lines 696–712):
     - Viewport: `ultraShort` (960x320).
     - Expectation: Zero overflow on `AlbumTracksPage` and `ArtistTracksPage`.
3. **`test/e2e/tier4_real_world_scenarios_test.dart`**:
   - `Scenario 2: Landscape Search, Playlist Creation & Track Addition` (lines 131–186):
     - Interacts with playlist creation dialog and verifies snackbar feedback.
   - `Scenario 3: Landscape Album Exploration, Split View & Full Playback` (lines 191–232):
     - Opens `AlbumTracksPage`, verifies `find.text('Album 1')`, taps `Play`, and verifies persistent docked `NowPlaying` miniplayer clearance.

### 1.5 Contract Conflict in `PlaylistsPageController.reorderPlaylistTracks`
In `lib/ui/screens/music/controllers/playlists_controller.dart:140–158`:
```dart
void reorderPlaylistTracks({
  required BuildContext context,
  required String playlistId,
  required int oldIndex,
  required int newIndex,
  required int totalTracksCount,
}) {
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
}
```
`PlaylistsPageController` assumes that `oldIndex` and `newIndex` are 1-based because the portrait layout had the header at index 0. If in landscape the tracklist is 0-based, calling `reorderPlaylistTracks` with `oldIndex = 0` causes `if (oldIndex < 1) return;` to silently drop the reorder request!

---

## 2. Logic Chain

1. **Breakpoint Trigger (`constraints.maxWidth >= 600`)**:
   - Observation 1.4 confirms that `tier2_boundary_corner_test.dart:74-88` tests 599x400 (below breakpoint) and 600x400 (at breakpoint).
   - `PROJECT.md` line 93 specifies `final bool isWide = constraints.maxWidth >= 600;`.
   - When `constraints.maxWidth < 600`, retain the standard portrait `NestedScrollView` with floating `SliverAppBar`.
   - When `constraints.maxWidth >= 600`, branch into the 2-column split view.
2. **Left Column Geometry & Responsiveness**:
   - Width: `(constraints.maxWidth * 0.38).clamp(260.0, 340.0)`.
     - At $W=600$: width = 260px, leaving 340px for the tracklist.
     - At $W=844$: width = 320px, leaving 524px for the tracklist.
     - At $W=1280$: width = 340px, leaving 940px for the tracklist.
   - Artwork scaling: `(constraints.maxHeight - 210.0).clamp(100.0, 200.0)`.
     - At $H=320$ (`ultraShort`), artwork size = 110px.
     - At $H=390$ (`modernIPhone`), artwork size = 180px.
     - At $H=800$ (`tablet`), artwork size = 200px.
   - Pinned & Zero-Overflow Scrollability:
     - The Left Column is wrapped in `SingleChildScrollView(physics: const BouncingScrollPhysics())`.
     - This guarantees that scrolling the tracklist on the right DOES NOT scroll the artwork off-screen.
     - On ultra-short screens (300px, 320px) or with large system fonts, `SingleChildScrollView` prevents any `RenderFlex` overflow.
   - Button Placement:
     - With artwork scaled to 110–180px, the Play and Shuffle buttons land at $Y \approx 220–250\text{px}$, well within 320px and 390px viewports, completely resolving the $Y=506\text{px}$ off-screen tap warning.
3. **Right Column Tracklist Architecture**:
   - In `AlbumTracksPage`: `Expanded(child: NixScrollbar(child: ListView.builder(...)))`.
     - `itemCount: tracks.length + 1` (tracks + `NixBottomSpacer`).
     - Items 0 to `tracks.length - 1` render `M3ETrackTile(isFirst: index == 0, isLast: index == tracks.length - 1, index: index)`.
   - In `PlaylistViewPage`: `Expanded(child: NixScrollbar(child: ReorderableListView.builder(...)))`.
     - Must use `ReorderableListView.builder` to satisfy `find.byType(ReorderableListView)` in test `T1-PL-04`.
     - `footer: const NixBottomSpacer(key: ValueKey('padding'))` provides miniplayer clearance as a non-reorderable footer.
     - Reordering index adaptation: Since the landscape tracklist is 0-based, pass `oldIndex + 1` and `newIndex + 1` to `_controller.reorderPlaylistTracks`. When `reorderPlaylistTracks` subtracts 1, `(oldIndex + 1) - 1 = oldIndex`, correctly maintaining reordering functionality without touching `playlists_controller.dart`.
4. **Miniplayer Clearance (`navBarHeight = 0.0`)**:
   - In landscape mode, `NavigationScreen` docks the collapsed miniplayer directly at the bottom screen edge (`navBarHeight = 0.0`).
   - The miniplayer occupies ~82px at the bottom of the screen.
   - Including `const NixBottomSpacer()` at the bottom of both the left pane and the right tracklist ensures that neither the action buttons nor the last track are occluded by the miniplayer.
5. **Resolution of Fake Timer Leak**:
   - Observation 1.3 demonstrated that `Future.delayed(Duration(milliseconds: 150))` in `_AlbumTracksPageState.initState` causes `T1-ALB-03` and `T1-ALB-05` to fail.
   - Storing the timer in `Timer? _cdTimer` and calling `_cdTimer?.cancel()` in `dispose()` OR replacing it with `WidgetsBinding.instance.addPostFrameCallback` ensures that the CD slide animation triggers without leaving an orphaned timer when the test finishes.

---

## 3. Caveats

1. **File Co-Location**:
   `AlbumTracksPage` is co-located inside `lib/ui/screens/music/albums_page.dart`. There is no separate `lib/ui/screens/music/album_tracks_page.dart`. `PROJECT.md` permits `worker_m3` to edit `albums_page.dart`. If a separate file is created, `albums_page.dart` must export it to prevent breaking existing imports.
2. **`playLabel` Matching in `NixActionRow`**:
   `NixActionRow` defaults `playLabel` to `"Play All"`. E2E tests (`T1-ALB-05` and `tier4 Scenario 3`) search for `find.text('Play')`. Both `AlbumTracksPage` and `PlaylistViewPage` should pass `playLabel: "Play"` to `NixActionRow`.
3. **`ReorderableListView` Drag Coordinates in Landscape**:
   `ReorderableListView.builder` inside `Expanded` in a `Row` operates cleanly when `scrollDirection: Axis.vertical`. The `footer` property must be used for `NixBottomSpacer` rather than an item index to prevent the spacer from being dragged.

---

## 4. Conclusion & Concrete Implementation Blueprint

### 4.1 Implementation for `AlbumTracksPage` (`lib/ui/screens/music/albums_page.dart`)

```dart
class AlbumTracksPage extends StatefulWidget {
  final String albumTitle;
  final String albumArtist;

  const AlbumTracksPage({
    super.key,
    required this.albumTitle,
    required this.albumArtist,
  });

  @override
  State<AlbumTracksPage> createState() => _AlbumTracksPageState();
}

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

  Widget _buildCdWidget({
    required BuildContext context,
    required int? firstTrackId,
    required bool isPlaying,
    required double size,
    required bool useCdArtworkStyle,
    required bool splitCdWhenHalfOpen,
    required bool rotateCdWhenPlaying,
    required double cdRotationSpeed,
  }) {
    if (useCdArtworkStyle) {
      return Hero(
        tag: 'album_cd_${widget.albumTitle}',
        child: NixCustomizableCDWidget(
          size: size,
          state: _cdState,
          splitWhenHalfOpen: splitCdWhenHalfOpen,
          isSpinning: isPlaying && rotateCdWhenPlaying,
          rotateSpeed: cdRotationSpeed,
          seedId: widget.albumTitle,
          onTap: () {
            setState(() {
              _cdState = _cdState == CDCoverState.halfOpen
                  ? CDCoverState.closed
                  : CDCoverState.halfOpen;
            });
          },
          coverImage: Stack(
            fit: StackFit.expand,
            children: [
              NixArtwork(
                id: firstTrackId ?? 0,
                type: ArtworkType.AUDIO,
                fit: BoxFit.cover,
              ),
              Transform.scale(
                scale: 1.15,
                child: Image.asset(
                  'assets/cd_effects/cd_cover.png',
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
          discImage: NixArtwork(
            id: firstTrackId ?? 0,
            type: ArtworkType.AUDIO,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    if (firstTrackId != null) {
      return NixArtwork(
        id: firstTrackId,
        type: ArtworkType.AUDIO,
        width: size,
        height: size,
        borderRadius: BorderRadius.circular(16),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final useCdArtworkStyle = context.select<SettingsProvider, bool>(
      (s) => s.useCdArtworkStyle,
    );
    final splitCdWhenHalfOpen = context.select<SettingsProvider, bool>(
      (s) => s.splitCdWhenHalfOpen,
    );
    final rotateCdWhenPlaying = context.select<SettingsProvider, bool>(
      (s) => s.rotateCdWhenPlaying,
    );
    final cdRotationSpeed = context.select<SettingsProvider, double>(
      (s) => s.cdRotationSpeed,
    );
    final isPlaying = context.select<CurrentMusicProvider, bool>(
      (p) => p.isPlaying && p.currentTrack?.album == widget.albumTitle,
    );

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              final tracks = music.tracks
                  .where((t) => t.album == widget.albumTitle)
                  .toList();
              final firstTrackId = tracks.isNotEmpty ? tracks.first.id : null;

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  if (!isWide) {
                    // Standard Portrait layout (< 600px)
                    final cdWidget = _buildCdWidget(
                      context: context,
                      firstTrackId: firstTrackId,
                      isPlaying: isPlaying,
                      size: 220,
                      useCdArtworkStyle: useCdArtworkStyle,
                      splitCdWhenHalfOpen: splitCdWhenHalfOpen,
                      rotateCdWhenPlaying: rotateCdWhenPlaying,
                      cdRotationSpeed: cdRotationSpeed,
                    );

                    return NestedScrollView(
                      floatHeaderSlivers: true,
                      headerSliverBuilder: (context, innerBoxIsScrolled) {
                        return [
                          SliverAppBar(
                            title: Text(widget.albumTitle),
                            backgroundColor:
                                Theme.of(context).colorScheme.surfaceContainer,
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
                                title: widget.albumTitle,
                                subtitle:
                                    '${widget.albumArtist} • ${tracks.length} Tracks',
                                customArtwork: cdWidget,
                                actionRow: NixActionRow(
                                  playLabel: "Play",
                                  onShuffle: () => _controller.shuffleAlbum(
                                    context,
                                    tracks,
                                    widget.albumTitle,
                                  ),
                                  onPlay: () {
                                    if (tracks.isNotEmpty) {
                                      _controller.playAlbumTrack(
                                        context,
                                        tracks.first,
                                        tracks,
                                        widget.albumTitle,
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

                  // Landscape 2-Column Split View (>= 600px)
                  final double leftWidth =
                      (constraints.maxWidth * 0.38).clamp(260.0, 340.0);
                  final double artworkSize =
                      (constraints.maxHeight - 210.0).clamp(100.0, 200.0);

                  final cdWidget = _buildCdWidget(
                    context: context,
                    firstTrackId: firstTrackId,
                    isPlaying: isPlaying,
                    size: artworkSize,
                    useCdArtworkStyle: useCdArtworkStyle,
                    splitCdWhenHalfOpen: splitCdWhenHalfOpen,
                    rotateCdWhenPlaying: rotateCdWhenPlaying,
                    cdRotationSpeed: cdRotationSpeed,
                  );

                  return Column(
                    children: [
                      AppBar(
                        title: Text(widget.albumTitle),
                        backgroundColor:
                            Theme.of(context).colorScheme.surfaceContainer,
                        scrolledUnderElevation: 0,
                        centerTitle: true,
                        elevation: 0,
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column: Artwork, Info, Actions
                            SizedBox(
                              width: leftWidth,
                              height: double.infinity,
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    NixPageHeader(
                                      title: widget.albumTitle,
                                      subtitle:
                                          '${widget.albumArtist} • ${tracks.length} Tracks',
                                      customArtwork: cdWidget,
                                      artworkSize: artworkSize,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      actionRow: NixActionRow(
                                        playLabel: "Play",
                                        onShuffle: () => _controller.shuffleAlbum(
                                          context,
                                          tracks,
                                          widget.albumTitle,
                                        ),
                                        onPlay: () {
                                          if (tracks.isNotEmpty) {
                                            _controller.playAlbumTrack(
                                              context,
                                              tracks.first,
                                              tracks,
                                              widget.albumTitle,
                                            );
                                          }
                                        },
                                      ),
                                    ),
                                    const NixBottomSpacer(),
                                  ],
                                ),
                              ),
                            ),
                            const VerticalDivider(width: 1, thickness: 0.5),
                            // Right Column: Independent Scrollable Tracklist
                            Expanded(
                              child: NixScrollbar(
                                child: ListView.builder(
                                  scrollCacheExtent: const .pixels(600.0),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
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
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
```

---

### 4.2 Implementation for `PlaylistViewPage` (`lib/ui/screens/music/playlist_view_page.dart`)

```dart
class PlaylistViewPage extends StatefulWidget {
  final String playlistName;
  final String? playlistId;

  const PlaylistViewPage({
    super.key,
    this.playlistName = "Unknown Playlist",
    this.playlistId,
  });

  @override
  State<PlaylistViewPage> createState() => _PlaylistViewPageState();
}

class _PlaylistViewPageState extends State<PlaylistViewPage> {
  late final PlaylistsPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = PlaylistsPageController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          body: Consumer<MusicProvider>(
            builder: (context, music, child) {
              Playlist? pl;
              bool isSystemPlaylist = false;

              if (widget.playlistId == "recently_played" ||
                  widget.playlistName == "Recently Listened") {
                pl = music.recentlyPlayed;
                isSystemPlaylist = true;
              } else if (widget.playlistId == "favorites" ||
                  widget.playlistName == "Favorites") {
                pl = music.favorites;
                isSystemPlaylist = true;
              } else if (widget.playlistId == "top_played" ||
                  widget.playlistName == "Top Listened") {
                pl = music.topPlayed;
                isSystemPlaylist = true;
              } else {
                pl = music.playlists.firstWhere(
                  (p) =>
                      p.id == widget.playlistId ||
                      p.name == widget.playlistName,
                  orElse: () => music.playlists.first,
                );
              }

              final tracks = List<Track>.from(pl.tracks);

              if (tracks.isEmpty && isSystemPlaylist) {
                return const NixEmptyState(
                  icon: FlutterRemix.music_2_line,
                  title: "No tracks here yet",
                );
              }

              return LayoutBuilder(
                builder: (context, constraints) {
                  final bool isWide = constraints.maxWidth >= 600;

                  if (!isWide) {
                    // Portrait Layout (< 600px)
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
                                onPressed: () =>
                                    PlaylistDialogs.showPlaylistActionDialog(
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
                        child: ReorderableListView.builder(
                          scrollCacheExtent: const .pixels(600.0),
                          buildDefaultDragHandles: !isSystemPlaylist,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          physics: const BouncingScrollPhysics(),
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
                          proxyDecorator: (child, index, animation) =>
                              Material(color: Colors.transparent, child: child),
                          itemBuilder: (context, index) {
                            if (index == 0) {
                              return Column(
                                key: const ValueKey('header'),
                                children: [
                                  NixPageHeader(
                                    title: pl!.name,
                                    subtitle: "${tracks.length} Tracks",
                                    customArtwork: NixPlaylistCover(
                                      playlist: pl,
                                      size: 300,
                                      radius: 24,
                                    ),
                                    actionRow: NixActionRow(
                                      playLabel: "Play",
                                      onShuffle: () => _controller
                                          .shufflePlaylist(context, pl!),
                                      onPlay: () => _controller
                                          .playPlaylist(context, pl!),
                                    ),
                                  ),
                                ],
                              );
                            }

                            if (index == tracks.length + 1) {
                              return const NixBottomSpacer(
                                key: ValueKey('padding'),
                              );
                            }

                            final trackIndex = index - 1;
                            final track = tracks[trackIndex];
                            final isFirst = trackIndex == 0;
                            final isLast = trackIndex == tracks.length - 1;

                            final Widget tile = M3ETrackTile(
                              track: track,
                              playlistContext: tracks,
                              isFirst: isFirst,
                              isLast: isLast,
                              index: trackIndex,
                              totalCount: tracks.length,
                            );

                            if (!isSystemPlaylist) {
                              return Dismissible(
                                key: ValueKey('${pl!.id}_${track.id}'),
                                direction: DismissDirection.endToStart,
                                background: Container(
                                  margin: EdgeInsets.only(
                                    bottom: isLast ? 0.0 : 2.5,
                                  ),
                                  padding: const EdgeInsets.only(right: 24),
                                  alignment: Alignment.centerRight,
                                  decoration: BoxDecoration(
                                    color: colorScheme.errorContainer,
                                    borderRadius: calculateSegmentedItemRadius(
                                      position: calculateSegmentedItemPosition(
                                        trackIndex,
                                        tracks.length,
                                      ),
                                      outerRadius: 16.0,
                                      innerRadius: 5.0,
                                    ),
                                  ),
                                  child: Icon(
                                    FlutterRemix.delete_bin_line,
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                                onDismissed: (_) =>
                                    _controller.removeTrackFromPlaylist(
                                  context: context,
                                  playlistId: pl!.id,
                                  track: track,
                                ),
                                child: tile,
                              );
                            }

                            return Container(
                              key: ValueKey('track_${track.id}'),
                              child: tile,
                            );
                          },
                        ),
                      ),
                    );
                  }

                  // Landscape 2-Column Split View (>= 600px)
                  final double leftWidth =
                      (constraints.maxWidth * 0.38).clamp(260.0, 340.0);
                  final double artworkSize =
                      (constraints.maxHeight - 210.0).clamp(100.0, 200.0);

                  return Column(
                    children: [
                      AppBar(
                        title: Text(widget.playlistName),
                        backgroundColor: colorScheme.surfaceContainer,
                        scrolledUnderElevation: 0,
                        centerTitle: true,
                        elevation: 0,
                        actions: [
                          IconButton(
                            icon: const Icon(FlutterRemix.edit_line),
                            onPressed: () =>
                                PlaylistDialogs.showPlaylistActionDialog(
                              context,
                              initialName: widget.playlistName,
                              playlistId: widget.playlistId,
                            ),
                          ),
                        ],
                      ),
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Left Column: Artwork, Info, Actions
                            SizedBox(
                              width: leftWidth,
                              height: double.infinity,
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    NixPageHeader(
                                      title: pl!.name,
                                      subtitle: "${tracks.length} Tracks",
                                      customArtwork: NixPlaylistCover(
                                        playlist: pl,
                                        size: artworkSize,
                                        radius: 20,
                                      ),
                                      artworkSize: artworkSize,
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 8,
                                      ),
                                      actionRow: NixActionRow(
                                        playLabel: "Play",
                                        onShuffle: () => _controller
                                            .shufflePlaylist(context, pl!),
                                        onPlay: () => _controller
                                            .playPlaylist(context, pl!),
                                      ),
                                    ),
                                    const NixBottomSpacer(),
                                  ],
                                ),
                              ),
                            ),
                            const VerticalDivider(width: 1, thickness: 0.5),
                            // Right Column: Reorderable Tracklist
                            Expanded(
                              child: NixScrollbar(
                                child: ReorderableListView.builder(
                                  scrollCacheExtent: const .pixels(600.0),
                                  buildDefaultDragHandles: !isSystemPlaylist,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  physics: const BouncingScrollPhysics(),
                                  itemCount: tracks.length,
                                  footer: const NixBottomSpacer(
                                    key: ValueKey('padding'),
                                  ),
                                  onReorderItem: (oldIndex, newIndex) {
                                    if (isSystemPlaylist || pl == null) return;
                                    // Offset by +1 to accommodate PlaylistsPageController's 1-based expectation
                                    _controller.reorderPlaylistTracks(
                                      context: context,
                                      playlistId: pl.id,
                                      oldIndex: oldIndex + 1,
                                      newIndex: newIndex + 1,
                                      totalTracksCount: tracks.length,
                                    );
                                  },
                                  proxyDecorator: (child, index, animation) =>
                                      Material(
                                    color: Colors.transparent,
                                    child: child,
                                  ),
                                  itemBuilder: (context, trackIndex) {
                                    final track = tracks[trackIndex];
                                    final isFirst = trackIndex == 0;
                                    final isLast =
                                        trackIndex == tracks.length - 1;

                                    final Widget tile = M3ETrackTile(
                                      track: track,
                                      playlistContext: tracks,
                                      isFirst: isFirst,
                                      isLast: isLast,
                                      index: trackIndex,
                                      totalCount: tracks.length,
                                    );

                                    if (!isSystemPlaylist) {
                                      return Dismissible(
                                        key: ValueKey('${pl!.id}_${track.id}'),
                                        direction: DismissDirection.endToStart,
                                        background: Container(
                                          margin: EdgeInsets.only(
                                            bottom: isLast ? 0.0 : 2.5,
                                          ),
                                          padding:
                                              const EdgeInsets.only(right: 24),
                                          alignment: Alignment.centerRight,
                                          decoration: BoxDecoration(
                                            color: colorScheme.errorContainer,
                                            borderRadius:
                                                calculateSegmentedItemRadius(
                                              position:
                                                  calculateSegmentedItemPosition(
                                                trackIndex,
                                                tracks.length,
                                              ),
                                              outerRadius: 16.0,
                                              innerRadius: 5.0,
                                            ),
                                          ),
                                          child: Icon(
                                            FlutterRemix.delete_bin_line,
                                            color: colorScheme.onErrorContainer,
                                          ),
                                        ),
                                        onDismissed: (_) => _controller
                                            .removeTrackFromPlaylist(
                                          context: context,
                                          playlistId: pl!.id,
                                          track: track,
                                        ),
                                        child: tile,
                                      );
                                    }

                                    return Container(
                                      key: ValueKey('track_${track.id}'),
                                      child: tile,
                                    );
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}
```

---

### 4.3 Support Edits in `NixPageHeader` (`lib/ui/widgets/common/nix_page_header.dart`)
Add `artworkSize` and `padding` parameters to `NixPageHeader`:
```dart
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

    final double effectiveArtworkSize = artworkSize ?? 300.0;

    return Padding(
      padding: padding ?? const EdgeInsets.symmetric(vertical: 24),
      child: Column(
        children: [
          if (!hideArtwork) ...[
            SizedBox(
              width: effectiveArtworkSize,
              height: effectiveArtworkSize,
              child: customArtwork != null
                  ? Center(
                      child: OverflowBox(
                        maxWidth: (effectiveArtworkSize * 1.2)
                            .clamp(effectiveArtworkSize, 360.0),
                        maxHeight: effectiveArtworkSize,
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
                              size: effectiveArtworkSize * 0.27,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          )),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            title,
            style: textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (actionRow != null) ...[const SizedBox(height: 16), actionRow!],
        ],
      ),
    );
  }
}
```

---

## 5. Verification Method

### 5.1 Verification Commands
Run each of the following commands in the project directory:

1. **Verify Album Detail tests (Feature 6)**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Albums Page & Detail"
   ```
   *Expected result*: All 5 tests pass (`T1-ALB-01` through `T1-ALB-05`). Zero pending timer failures. Zero `RenderFlex` overflows.

2. **Verify Playlist Detail tests (Feature 8)**:
   ```bash
   flutter test test/e2e/tier1_feature_coverage_test.dart --name "Playlists Page & Detail"
   ```
   *Expected result*: All 5 tests pass (`T1-PL-01` through `T1-PL-05`), verifying `ReorderableListView` presence and tap hit-tests.

3. **Verify Breakpoint & Boundary Corner tests**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "RES-07 & RES-08"
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "TC-CORNER-DIALOG-06"
   ```
   *Expected result*: Passes across 599x400 (portrait single-column), 600x400 (split view), and 960x320 (ultra-short split view) with 0 overflows.

4. **Verify Real-World Scenarios (Scenario 2 & Scenario 3)**:
   ```bash
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 2"
   flutter test test/e2e/tier4_real_world_scenarios_test.dart --name "Scenario 3"
   ```
   *Expected result*: Full end-to-end journey passes, verifying split view rendering, Play action execution, and persistent miniplayer clearance.

5. **Static Analysis**:
   ```bash
   flutter analyze
   ```
   *Expected result*: Zero errors or warnings introduced.

### 5.2 Invalidation Conditions
- If `constraints.maxWidth` condition is altered from `>= 600` to `< 600` or aspect-ratio check, `RES-07 & RES-08` breakpoint test will fail.
- If `_cdTimer` is not cancelled in `dispose()`, `!timersPending` failure will re-emerge in fakeAsync widget tests.
- If `footer` is omitted from `ReorderableListView.builder` in `PlaylistViewPage`, the collapsed MiniPlayer will visually occlude the last item.
- If `oldIndex + 1` and `newIndex + 1` are not passed to `_controller.reorderPlaylistTracks`, playlist reordering will be ignored.
