# Handoff Report: Tier 1 Feature Coverage Specification (Landscape Orientation)

**Agent**: E2E Explorer 1  
**Working Directory**: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_e2e_1/`  
**Date**: 2026-11-03T19:15:00Z  
**Target Milestone**: E2E Testing Track / FEAT-11 Multi-Tier Automated Test Suite  
**Status**: COMPLETE  

---

## 1. Observation

### 1.1 Direct Source Code Observations Across 12 Feature Areas

Direct inspection of the Nix music application codebase revealed the exact architecture, widget hierarchy, and layout mechanics for all 12 feature areas specified in `PROJECT.md § Feature Inventory`:

1. **NavigationScreen (`lib/ui/screens/navigation_screen.dart`, `navigation_controller.dart`)**:
   - `NavigationScreen` lines 27–48 define 4 primary navigation destinations: Home (`FlutterRemix.home_line`), Search (`FlutterRemix.search_line`), Library (`FlutterRemix.music_2_line`), Settings (`FlutterRemix.settings_3_line`).
   - Lines 125–149: Hosts each tab in an `IndexedStack` using independent sub-navigators via `_controller.buildTabNavigator` and `GlobalKey<NavigatorState>()`.
   - Lines 153–203: Bottom `NavigationBar` is hardcoded to `Alignment.bottomCenter` with background surface color.
   - Lines 95–103: Background tab height is scaled by `(80.0 + (bottom ?? 0))`.
   - Contract for landscape: Adapts to `NavigationRail` leading on start edge (`width >= 600` or `width > height`), supplying `navBarHeight = 0.0` and `navRailWidth = 80.0`.

2. **Home Page (`lib/ui/screens/main/home_page.dart`)**:
   - Lines 69–97: `SliverAppBar` with 'Home' headline title.
   - Lines 108–164: 'Recently Played' `NixSectionHeader` with `onShowAll` opening `TracksPage` (Recently Listened), followed by horizontal `ListView.builder` of `TrackCardTile` (width: 161, height: 215) or empty text `'No recents yet'`.
   - Lines 172–234: 'Albums' `NixSectionHeader` with `onShowAll` opening `AlbumsPage`, followed by horizontal `ListView.builder` of `AlbumCardTile` (width: 160, height: 213) or empty text `'No albums found.'`.
   - Lines 242–296: 'Songs' `NixSectionHeader` with `onShowAll` opening `TracksPage` (All Songs), followed by `SliverList.builder` of `M3ETrackTile` (previewing 6 tracks) or `LoadingIndicatorM3E` / `'No tracks found'`.
   - Line 299: `NixBottomSpacer.sliver()` clearing the miniplayer.

3. **Search Page (`lib/ui/screens/main/search_page.dart`)**:
   - Lines 94–124: `SearchBar` with hint `'Search'`, leading `FlutterRemix.search_line`, trailing clear button `FlutterRemix.close_line` when text is non-empty.
   - Lines 126–175: Horizontal scrollable row of `NixChoiceChip<SearchFilter>`: `'Tracks'`, `'Artists'`, `'Playlists'`, `'Albums'` when search text is non-empty.
   - Lines 177–240: When text is empty:
     - If history is empty: `SliverFillRemaining`.
     - If history is non-empty: `'Recent'` section header, `'Clear'` button opening `NixDialog` ('Clear Search History?'), followed by segmented list of recent queries.
   - Lines 242–450: When search produces results: renders filtered list/grid of `M3ETrackTile`, `NixArtwork` for artists, `AlbumCardTile` for albums, or `NixPlaylistCover` for playlists.

4. **Library Page (`lib/ui/screens/main/library_page.dart`)**:
   - Lines 39–45: `AppBar` with centered `'Library'` title.
   - Lines 58–84: Primary category `CardListTile`s: `'Playlists'` (`FlutterRemix.play_list_line`), `'Artists'` (`FlutterRemix.user_4_line`), `'Albums'` (`FlutterRemix.disc_line`), `'Songs'` (`FlutterRemix.music_2_line`).
   - Lines 86–105: Personal activity `CardListTile`s: `'Favorites'` (`FlutterRemix.heart_3_line`), `'Recently Played'` (`FlutterRemix.time_line`), `'Listening Stats'` (`FlutterRemix.bar_chart_line`).
   - Line 106: `NixBottomSpacer()`.

5. **Settings Screen & Sub-Pages (`lib/ui/screens/settings/`)**:
   - `settings_page.dart:46–85`: `AppBar` with `'Settings'` title; `CardListTile`s for `'Appearance'`, `'Playback'`, `'Gestures'`, `'Library'`, and `'About nix'`.
   - `appearance_settings_page.dart`: `M3EToggleButtonGroup` for System/Light/Dark mode, horizontal `_CustomColorPicker` list, CD rotation speed `NixSlider`, shadow controls.
   - `playback_settings_page.dart`: `NixSlider` for 'Up Next Display Time', toggle switches.
   - `gestures_settings_page.dart`: `HapticForce` 3-way toggle row (Light, Medium, Heavy), swipe-to-skip toggles.
   - `library_settings_page.dart`: `M3EDropdownMenu` for preferences, audio filter, artist grid columns.
   - `about_page.dart`: Logo, app title, version string, update button, and legal links.

6. **Albums Page & Album Detail (`lib/ui/screens/music/albums_page.dart`)**:
   - Lines 54–91: `SliverAppBar` with `'Albums'`, `NixSortWidget<AlbumSort>` (`AlbumSort.name`, `AlbumSort.artist`, `AlbumSort.trackCount`).
   - Lines 105–135: `GridView.builder` of `AlbumCardTile` with `crossAxisCount`.
   - Lines 146–250: `AlbumTracksPage` (nested in same file) hosting CD widget hero animation (`NixCustomizableCDWidget` with `CDCoverState.closed` / `halfOpen`), album title, artist, `NixActionRow` (Play, Shuffle), and `M3ETrackTile` list.
   - Contract for landscape: 2-column split view (Left: CD Cover & Info, Right: Tracks list).

7. **Artists Page & Artist Detail (`lib/ui/screens/music/artists_page.dart`)**:
   - Lines 52–84: `SliverAppBar` with `'Artists'`, `NixSortWidget<ArtistSort>` (`ArtistSort.name`, `ArtistSort.trackCount`).
   - Lines 112–225: `SliverGrid` rendering circular artist avatars (`NixArtwork` or fallback user icon), artist names, and track counts.
   - Lines 236–350: `ArtistTracksPage` (nested in same file) hosting artist artwork hero header, discography track list, and `NixActionRow`.
   - Contract for landscape: 2-column split view (Left: Artist Header & Play/Shuffle, Right: Tracks list).

8. **Playlists Page & Playlist Detail (`lib/ui/screens/music/playlists_page.dart`, `playlist_view_page.dart`)**:
   - `playlists_page.dart:49–70`: `SliverAppBar` with `'Playlists'`, `IconButton(FlutterRemix.add_line)` for creating new playlist.
   - `playlists_page.dart:94–135`: `ListView.builder` with `NixPlaylistCover`, playlist name, and track count.
   - `playlist_view_page.dart:61–84`: `SliverAppBar` with edit button `IconButton(FlutterRemix.edit_line)`.
   - `playlist_view_page.dart:122–220`: `ReorderableListView.builder` hosting `NixPageHeader` at index 0 (300px artwork, title, subtitle, `NixActionRow`), followed by `M3ETrackTile` list with drag handles and dismissible remove action.
   - Contract for landscape: 2-column split view (Left: Playlist Artwork & Actions, Right: Reorderable tracks list).

9. **Miniplayer (`lib/ui/miniplayer/now_playing.dart`)**:
   - Lines 110–171: Collapsed miniplayer container: height 82px, horizontal padding 12px, vertical padding 12px, border radius 20px.
   - Sits at `bottomOffset = -navBarHeight - bottomInset`. In landscape, `navBarHeight = 0.0`, docking flush against the bottom edge.
   - Lines 470–500: Hosts 58x58 `TrackImage` thumbnail, `TrackInfo` (title, artist), and `PlayerControls` (Play/Pause FAB).
   - Skip buttons are hidden (`fastOpacity == 0.0`).
   - Horizontal swipe gesture triggers track skipping with `MiniplayerContainerClipper` and `SwipeFadeMask`.

10. **NowPlaying Expanded & Queue (`lib/ui/miniplayer/now_playing.dart`, `top_bar.dart`, `player_controls.dart`, `queue_view.dart`)**:
    - Expanded state (`progress == 1.0`):
      - Height expands to full viewport.
      - Contract for landscape: 2-column responsive layout:
        - Left column (flex ~42%): 200x200 `TrackImage`, sleep timer chip, Up Next indicator.
        - Right column (flex ~58%): `TopBar` (collapse button, album title, more options), `TrackInfo` (title, artist), `_PlayerSlider` (`M3EWavySeekbar`), `PlayerControls` (Previous skip, Play/Pause FAB, Next skip), `M3EToggleButtonGroup` (Shuffle, Favorite, Repeat), Queue button.
    - Lines 517–535: `QueueView` (`progress == 2.0`) featuring `M3EReorderableSegmentedList`, overscroll pull-down gesture to collapse, and floating toolbar.

11. **Centralized Dialogs & Menus (`lib/ui/widgets/dialogs/`)**:
    - `NixDialog` (`nix_dialog.dart:36–62`): Custom dialog using `showGeneralDialog`, `constraints: BoxConstraints(maxWidth: 400)`, `margin: EdgeInsets.symmetric(horizontal: 24, vertical: 20)`, and `Flexible(SingleChildScrollView(...))`.
    - `PlaybackSpeedDialog`: `NixSlider` (0.5x–2.0x), reset toggle, Done button.
    - `SleepTimerDialog`: Active/Inactive state, preset chips wrap (15m, 30m, 45m, 1h, End), slider.
    - `SkipSilenceDialog`: Trim silent gaps switch, Done button.
    - `TrackInfoDialog`: 68x68 artwork, 4 metadata `CardListTile`s, CLOSE button.
    - `PlaylistDialogs`: New playlist / rename dialog with `TextField`, delete confirmation, playlist picker.
    - `TopBar` More Menu: `NixDialog.show(...)` with 6 action tiles (Favorite, Playlist, Speed, Silence, Timer, Info).

12. **Onboarding Page (`lib/ui/screens/onboarding_page.dart`)**:
    - Lines 41–84: `PageView` with 4 steps and top segmented progress bar:
      1. Welcome: Icon (80), 'Welcome to nix', `ExpressiveHugeButton` (arrow forward).
      2. Privacy: Shield icon (80), 'Privacy', explanatory text, 'Next' `M3EButton`.
      3. Permissions: Icon (80), 'Permissions', `M3ESegmentedColumn` (Audio, Notification, Bluetooth), 'Next' `M3EButton`.
      4. Username: 'What should we call you?', `TextField`, 'Get Started' `M3EButton`.
    - Contract for landscape: Scroll wrapping with `SingleChildScrollView` to prevent `RenderFlex` overflows on short screens.

### 1.2 Test Infrastructure & Baseline Health
- Commands executed:
  - `flutter analyze` -> `Analyzing nix... No issues found! (ran in 3.8s)`.
  - `flutter test` -> `All tests passed! (24/24 tests passed in ~8s)`.
- Standard landscape phone resolution: `Size(844, 390)` with `devicePixelRatio = 1.0` (iPhone 12/13/14 landscape baseline).

---

## 2. Logic Chain

### 2.1 The Role of Tier 1 Feature Coverage in Multi-Tier Testing
- **Premise 1**: Tier 1 represents "Feature Coverage" in opaque-box testing. Its primary mandate is to guarantee that every primary feature and screen of the application renders and functions properly in its intended happy path under landscape orientation.
- **Premise 2**: In Flutter widget testing, any layout calculation that violates screen boundaries triggers `FlutterError.onError`, and `tester.takeException()` captures the resulting `RenderFlex` overflow exception.
- **Deduction 1**: For every feature, the Tier 1 test catalog must execute representative user actions and verify:
  1. Complete absence of `RenderFlex` overflow exceptions via `expect(tester.takeException(), isNull)`.
  2. Accurate presence, positioning, and layout of user-facing widgets (e.g., `NavigationRail` in place of `NavigationBar`, 2-column split layouts in detail and NowPlaying screens).
  3. Successful execution of happy-path interactions (tab switching, playback controls, list scrolling, dialog confirmation).

### 2.2 Deductions on Landscape Layout Constraints
- **Premise 3**: In standard mobile landscape (`844x390`), vertical height ($390$px) is scarce, while horizontal width ($844$px) is generous.
- **Deduction 2**:
  - A bottom `NavigationBar` (80px) consumes 20.5% of vertical screen height. Replacing it with a leading `NavigationRail` (~72–80px wide) reclaims the full 390px vertical height for content.
  - A collapsed Miniplayer (82px) must dock flush to the bottom edge (`bottomOffset = 0.0`) rather than floating 80px above it.
  - An expanded NowPlaying sheet cannot stack artwork, track info, seekbar, controls, and action row vertically ($>455$px required). It must split into a 2-column layout (Left: Artwork/Timer, Right: Controls/Seekbar).
  - Detail screens (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`) with 300px headers cannot vertically stack above the track list. They must adapt to a 2-column layout (Left: Header, Right: Tracks).
  - Dialogs and Onboarding must allow vertical scrolling inside `SingleChildScrollView` to accommodate short viewports.

---

## 3. Caveats

1. **Scope Boundary**: Tier 1 is strictly scoped to feature coverage and happy paths in standard landscape orientation (844x390). Boundary resolutions (e.g. 640x360, 960x320, 1280x800), rapid physical rotation, and notch insets are designated to Tier 2 (Explorer 2). Cross-feature state combinations and end-to-end multi-step scenarios are designated to Tier 3 and Tier 4 (Explorer 3). Adversarial edge-case stressing is designated to Tier 5.
2. **Audio Service Interop**: In automated widget tests, hardware audio codecs and Android/iOS background notification channels are replaced with Provider-level mock state (`CurrentMusicProvider`). Playback assertions verify state changes and UI response rather than physical device speaker output.
3. **Read-Only Explorer Discipline**: This specification produces the complete catalog and file layout blueprint for the implementation team. No production application files were altered during this investigation.

---

## 4. Conclusion: Tier 1 Feature Coverage Specification Catalog

This section specifies the complete catalog of **60 Tier 1 test cases** across all 12 feature areas (5 test cases per feature area), followed by the exact assertion strategy and the file layout blueprint for `test/e2e/tier1_feature_coverage_test.dart`.

### 4.1 Master Test Catalog (60 Test Cases across 12 Features)

#### Feature 1: NavigationScreen (Adaptive Shell & Routing)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-NAV-01` | Landscape NavigationRail Rendering | `NavigationScreen` | Size: 844x390 landscape, 4 tabs initialized | `pumpWidget(buildApp())`, settle | `find.byType(NavigationRail)` = 1;<br>`find.byType(NavigationBar)` = 0;<br>4 destinations found ('Home', 'Search', 'Library', 'Settings');<br>`tester.takeException() == null`. |
| `T1-NAV-02` | Tab Switching via NavigationRail | `NavigationScreen`, `IndexedStack` | Size: 844x390, selectedIndex = 0 | Tap Search icon;<br>pump & settle;<br>Tap Library icon;<br>pump & settle;<br>Tap Settings icon;<br>pump & settle;<br>Tap Home icon | `_controller.selectedIndex` matches each tapped tab;<br>Respective page becomes visible;<br>Zero overflow at each step. |
| `T1-NAV-03` | Sub-Navigator State Persistence across Tabs | `NavigationScreen`, `NavigationController` | Size: 844x390, Library tab active | Tap 'Playlists' card to push `PlaylistsPage`;<br>Switch to Search tab via rail;<br>Switch back to Library tab via rail | `find.byType(PlaylistsPage)` = 1 (sub-route preserved, not reset to Library root);<br>`tester.takeException() == null`. |
| `T1-NAV-04` | NavigationRail Clearance & Left Inset Offset | `NavigationScreen`, Main content stack | Size: 844x390, any tab active | Inspect content area `Offset.dx` | Content left coordinate >= 72.0 (rail width);<br>Content is not occluded by `NavigationRail`;<br>Zero overflow. |
| `T1-NAV-05` | Back Navigation (PopScope) in Landscape | `NavigationScreen`, `WillPopProvider` | Size: 844x390, Settings -> Appearance pushed | Trigger back navigation via `_controller.handlePopInvoked` or `Navigator.pop` | Sub-route pops back to `SettingsPage`;<br>Rail remains at index 3;<br>`tester.takeException() == null`. |

#### Feature 2: Home Page (Content & Feeds)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-HOME-01` | Home Page Header & Section Layout | `HomePage` | Size: 844x390, Home tab active | `pumpWidget(buildApp())`, settle | `find.text('Home')` = 1 in `SliverAppBar`;<br>`find.text('Recently Played')` = 1;<br>`find.text('Albums')` = 1;<br>`find.text('Songs')` = 1;<br>`tester.takeException() == null`. |
| `T1-HOME-02` | Recently Played Horizontal Carousel | `HomePage`, `TrackCardTile` | Size: 844x390, 5 recently played tracks | Drag horizontal `ListView` left by 200px;<br>pumpAndSettle() | Horizontal list scrolls smoothly;<br>`TrackCardTile` widgets remain visible;<br>`tester.takeException() == null`. |
| `T1-HOME-03` | Albums Carousel & Sub-Page Navigation | `HomePage`, `AlbumCardTile` | Size: 844x390, 5 albums in provider | Tap first `AlbumCardTile` | Navigates to `AlbumTracksPage`;<br>`find.byType(AlbumTracksPage)` = 1;<br>2-column split view mounts cleanly;<br>`tester.takeException() == null`. |
| `T1-HOME-04` | Preview Songs Sliver List & Play Trigger | `HomePage`, `M3ETrackTile` | Size: 844x390, 6 songs loaded | Tap first `M3ETrackTile` | `CurrentMusicProvider.currentTrack` is set;<br>`MiniplayerPresenceTransition` triggers;<br>`tester.takeException() == null`. |
| `T1-HOME-05` | Section Headers 'Show All' Navigation | `HomePage`, `NixSectionHeader` | Size: 844x390 | Tap 'Show All' on 'Recently Played';<br>pop back;<br>Tap 'Show All' on 'Albums';<br>pop back;<br>Tap 'Show All' on 'Songs' | Sub-pages (`TracksPage`, `AlbumsPage`, `TracksPage`) open without crash or overflow;<br>`tester.takeException() == null`. |

#### Feature 3: Search Page (Query, Filters, History)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-SRCH-01` | Search Bar Presence & Layout | `SearchPage`, `SearchBar` | Size: 844x390, Search tab active | `pumpWidget(buildApp())`, settle | `find.byType(SearchBar)` = 1;<br>`find.text('Search')` hint visible;<br>`FlutterRemix.search_line` icon visible;<br>`tester.takeException() == null`. |
| `T1-SRCH-02` | Category Filter Chips on Active Search | `SearchPage`, `NixChoiceChip` | Size: 844x390, enter text 'pop' | `enterText(find.byType(SearchBar), 'pop')`;<br>pumpAndSettle() | 4 `NixChoiceChip` widgets appear ('Tracks', 'Artists', 'Playlists', 'Albums');<br>Tapping each chip updates filter;<br>`tester.takeException() == null`. |
| `T1-SRCH-03` | Live Search Results Rendering | `SearchPage`, `M3ETrackTile` | Size: 844x390, query matching tracks | `enterText(find.byType(SearchBar), 'Track 1')`;<br>pumpAndSettle() | Matching `M3ETrackTile` results appear;<br>Results scrollable without overflow;<br>`tester.takeException() == null`. |
| `T1-SRCH-04` | Clear Search Button Interaction | `SearchPage`, Clear button | Size: 844x390, active query 'test' | Tap clear button `find.byIcon(FlutterRemix.close_line)`;<br>pumpAndSettle() | Search text is cleared;<br>Filter chips disappear;<br>Empty/recent state restored;<br>`tester.takeException() == null`. |
| `T1-SRCH-05` | Search History & Clear Dialog Flow | `SearchPage`, `NixDialog` | Size: 844x390, history = ['Rock', 'Jazz'] | Tap 'Clear' TextButton;<br>pumpAndSettle();<br>Tap 'Cancel';<br>pumpAndSettle();<br>Tap 'Clear' -> Tap 'Clear' confirmation | Dialog opens with 'Clear Search History?';<br>Cancel closes dialog;<br>Clear confirmation empties history list;<br>`tester.takeException() == null`. |

#### Feature 4: Library Page (Collections & Categories)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-LIB-01` | Library Category & Activity Tiles | `LibraryPage`, `CardListTile` | Size: 844x390, Library tab active | `pumpWidget(buildApp())`, settle | `find.text('Library')` = 1;<br>Categories visible: 'Playlists', 'Artists', 'Albums', 'Songs';<br>Activity visible: 'Favorites', 'Recently Played', 'Listening Stats';<br>`tester.takeException() == null`. |
| `T1-LIB-02` | Navigate to Playlists from Library | `LibraryPage`, `PlaylistsPage` | Size: 844x390, Library tab active | Tap 'Playlists' `CardListTile`;<br>pumpAndSettle() | `find.byType(PlaylistsPage)` = 1;<br>`find.text('Playlists')` AppBar title visible;<br>`tester.takeException() == null`. |
| `T1-LIB-03` | Navigate to Artists from Library | `LibraryPage`, `ArtistsPage` | Size: 844x390, Library tab active | Tap 'Artists' `CardListTile`;<br>pumpAndSettle() | `find.byType(ArtistsPage)` = 1;<br>`find.text('Artists')` AppBar title visible;<br>`tester.takeException() == null`. |
| `T1-LIB-04` | Navigate to Albums from Library | `LibraryPage`, `AlbumsPage` | Size: 844x390, Library tab active | Tap 'Albums' `CardListTile`;<br>pumpAndSettle() | `find.byType(AlbumsPage)` = 1;<br>`find.text('Albums')` AppBar title visible;<br>`tester.takeException() == null`. |
| `T1-LIB-05` | Navigate to All Songs & Personal Stats | `LibraryPage`, `TracksPage`, `StatsPage` | Size: 844x390, Library tab active | Tap 'Songs' -> verify -> pop;<br>Tap 'Favorites' -> verify -> pop;<br>Tap 'Listening Stats' -> verify | All destination pages mount cleanly in landscape without overflow;<br>`tester.takeException() == null`. |

#### Feature 5: Settings Screen & Sub-Pages
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-SET-01` | Main Settings Layout in Landscape | `SettingsPage`, `CardListTile` | Size: 844x390, Settings tab active | `pumpWidget(buildApp())`, settle | `find.text('Settings')` = 1;<br>Tiles: 'Appearance', 'Playback', 'Gestures', 'Library', 'About nix';<br>`tester.takeException() == null`. |
| `T1-SET-02` | Appearance Settings Controls | `AppearanceSettingsPage` | Size: 844x390 | Tap 'Appearance';<br>Toggle theme buttons (Light/Dark);<br>Drag CD speed slider | Theme state updates in `SettingsProvider`;<br>Horizontal color picker scrolls smoothly;<br>`tester.takeException() == null`. |
| `T1-SET-03` | Playback Settings Sliders & Toggles | `PlaybackSettingsPage` | Size: 844x390 | Tap 'Playback';<br>Drag 'Up Next Display Time' slider | Slider value updates in `SettingsProvider`;<br>Zero overflow;<br>`tester.takeException() == null`. |
| `T1-SET-04` | Gestures Settings Haptic & Swipe Options | `GesturesSettingsPage` | Size: 844x390 | Tap 'Gestures';<br>Tap 'Heavy' haptic force;<br>Toggle 'Swipe to skip track' | `HapticForce` 3-way toggle row renders without truncation;<br>Setting persists;<br>`tester.takeException() == null`. |
| `T1-SET-05` | Library Settings & About Page | `LibrarySettingsPage`, `AboutPage` | Size: 844x390 | Tap 'Library' -> check dropdowns -> pop;<br>Tap 'About nix' | About page displays Nix logo, version string, update button, and legal links;<br>`tester.takeException() == null`. |

#### Feature 6: Albums Page & Album Detail (Split View)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-ALB-01` | Albums Grid Responsive Layout | `AlbumsPage`, `AlbumCardTile` | Size: 844x390, 8 albums in provider | Navigate to `AlbumsPage`;<br>pumpAndSettle() | Responsive grid displays >= 3 or 4 columns (cards not oversized);<br>`AlbumCardTile`s render cleanly;<br>`tester.takeException() == null`. |
| `T1-ALB-02` | Album Sorting Popup Menu | `AlbumsPage`, `NixSortWidget` | Size: 844x390 | Tap sort button in AppBar;<br>pumpAndSettle();<br>Tap 'Artist Name' | Popup menu displays options and clamps to screen;<br>Albums re-sorted by artist;<br>`tester.takeException() == null`. |
| `T1-ALB-03` | Album Detail 2-Column Split View | `AlbumTracksPage` | Size: 844x390 | Tap an album card to open `AlbumTracksPage`;<br>pumpAndSettle() | 2-column split layout verified:<br>Left column: CD/Artwork header (width ~320);<br>Right column: Tracks list;<br>`tester.takeException() == null`. |
| `T1-ALB-04` | CD Widget Interactive Cover Toggle | `AlbumTracksPage`, `NixCustomizableCDWidget` | Size: 844x390, CD style enabled | Tap CD widget | CD cover toggles between `CDCoverState.closed` and `halfOpen`;<br>Hero animation runs smoothly;<br>`tester.takeException() == null`. |
| `T1-ALB-05` | Album Play & Shuffle Action Row | `AlbumTracksPage`, `NixActionRow` | Size: 844x390 | Tap 'Play' button in `NixActionRow`;<br>pumpAndSettle() | `CurrentMusicProvider.play()` triggered with album tracks;<br>Miniplayer docks at bottom;<br>`tester.takeException() == null`. |

#### Feature 7: Artists Page & Artist Detail (Split View)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-ART-01` | Artists Grid Responsive Layout | `ArtistsPage`, Artist Card | Size: 844x390, 6 artists in provider | Navigate to `ArtistsPage`;<br>pumpAndSettle() | Grid renders circular artist avatars and names;<br>Grid column count scales appropriately;<br>`tester.takeException() == null`. |
| `T1-ART-02` | Artist Sorting Menu | `ArtistsPage`, `NixSortWidget` | Size: 844x390 | Tap sort button in AppBar;<br>Select 'Track Count' | Artist list re-orders by track count descending;<br>`tester.takeException() == null`. |
| `T1-ART-03` | Artist Detail 2-Column Split View | `ArtistTracksPage` | Size: 844x390 | Tap artist card to open `ArtistTracksPage`;<br>pumpAndSettle() | 2-column split layout verified:<br>Left column: Artist header & actions;<br>Right column: Tracks list;<br>`tester.takeException() == null`. |
| `T1-ART-04` | Artist Track List Scrolling & Play | `ArtistTracksPage`, `M3ETrackTile` | Size: 844x390, 10 artist tracks | Scroll track list in right column;<br>Tap track #3 | List scrolls vertically in right column;<br>Track begins playback;<br>`tester.takeException() == null`. |
| `T1-ART-05` | Artist Discography Play & Shuffle | `ArtistTracksPage`, `NixActionRow` | Size: 844x390 | Tap 'Shuffle' button in `NixActionRow` | All artist tracks queued in shuffled order;<br>Playback starts;<br>`tester.takeException() == null`. |

#### Feature 8: Playlists Page & Playlist Detail (Split View)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-PL-01` | Playlists List View Layout | `PlaylistsPage`, `NixPlaylistCover` | Size: 844x390, 3 user playlists | Navigate to `PlaylistsPage`;<br>pumpAndSettle() | List renders playlist covers, titles, track counts;<br>'+' New playlist button in AppBar;<br>`tester.takeException() == null`. |
| `T1-PL-02` | Create New Playlist Trigger & Flow | `PlaylistsPage`, `PlaylistDialogs` | Size: 844x390 | Tap '+' button in AppBar;<br>Enter 'Gym Playlist';<br>Tap 'Create' | `showPlaylistActionDialog` renders without overflow;<br>New playlist added to `music.playlists`;<br>`tester.takeException() == null`. |
| `T1-PL-03` | Playlist Detail 2-Column Split View | `PlaylistViewPage` | Size: 844x390 | Tap playlist item to open `PlaylistViewPage`;<br>pumpAndSettle() | 2-column split layout verified:<br>Left: 300px playlist artwork, title, subtitle, ActionRow;<br>Right: Tracks list;<br>`tester.takeException() == null`. |
| `T1-PL-04` | Playlist Track Reordering | `PlaylistViewPage`, `ReorderableListView` | Size: 844x390, user playlist with 4 tracks | Drag track 0 down to track 2 position | Drag handle activates;<br>Track reordered successfully without error;<br>`tester.takeException() == null`. |
| `T1-PL-05` | Playlist Play & Shuffle Action Row | `PlaylistViewPage`, `NixActionRow` | Size: 844x390 | Tap 'Play' in `NixActionRow` | Playlist tracks loaded into `CurrentMusicProvider`;<br>Playback commences;<br>`tester.takeException() == null`. |

#### Feature 9: Miniplayer (Collapsed Docking & Interactions)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-MINI-01` | Miniplayer Docking Flush at Bottom | `NowPlaying`, `NowPlayingPhysics` | Size: 844x390, track playing, sheet progress = 0.0 | `pumpWidget(buildApp())`, settle | Miniplayer bottom position sits flush at `Y = 390 - 82` (NO 80px floating void);<br>`tester.takeException() == null`. |
| `T1-MINI-02` | Miniplayer Rail Clearance | `NowPlaying`, `NavigationRail` | Size: 844x390, Miniplayer visible | Inspect Miniplayer left coordinate | Miniplayer left margin >= 72.0px (clears `NavigationRail`);<br>Rail destinations remain interactive;<br>`tester.takeException() == null`. |
| `T1-MINI-03` | Miniplayer Artwork, Info & Controls Layout | `NowPlaying`, `TrackImage`, `TrackInfo` | Size: 844x390, Miniplayer visible | Inspect children of `NowPlaying` | 58x58 `TrackImage` at left;<br>`TrackInfo` in center;<br>Play/Pause FAB at right;<br>Skip buttons hidden (`fastOpacity == 0`);<br>`tester.takeException() == null`. |
| `T1-MINI-04` | Miniplayer Play/Pause Toggle Interaction | `NowPlaying`, Play/Pause FAB | Size: 844x390, Miniplayer visible | Tap Play/Pause FAB on Miniplayer | `CurrentMusicProvider.playOrPause()` toggles playback state;<br>Icon morphs between play/pause;<br>`tester.takeException() == null`. |
| `T1-MINI-05` | Miniplayer Horizontal Swipe-to-Skip | `NowPlaying`, `SwipeFadeMask` | Size: 844x390, queue has 3 tracks | Drag Miniplayer horizontally left by 180px;<br>pumpAndSettle() | Horizontal track skip triggers;<br>`playNext()` called;<br>Clipper and linear edge mask applied;<br>`tester.takeException() == null`. |

#### Feature 10: NowPlaying (Expanded 2-Column Player & Queue)
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-EXP-01` | Expanded NowPlaying 2-Column Responsive Split | `NowPlaying`, 2-column layout | Size: 844x390, sheet progress = 1.0 | Drag Miniplayer up to expand (or set animation = 1.0);<br>pumpAndSettle() | 2-column layout verified:<br>Left column: Artwork (`TrackImage` ~200x200), Timer chip, UpNext;<br>Right column: TopBar, TrackInfo, Seekbar, Controls, Actions, Queue button;<br>Zero vertical crowding or collision;<br>`tester.takeException() == null`. |
| `T1-EXP-02` | Playback Controls in Landscape (Play, Skip) | `PlayerControls`, `BouncingSkipButton` | Size: 844x390, expanded player | Tap Next skip button;<br>pumpAndSettle();<br>Tap Previous skip button | `playNext()` and `playPrevious()` called;<br>Skip buttons bounce with spring physics;<br>`tester.takeException() == null`. |
| `T1-EXP-03` | M3E Wavy Seekbar Interaction | `PlayerControls`, `_PlayerSlider` | Size: 844x390, expanded player | Drag seekbar thumb to 50% position | `CurrentMusicProvider.seek()` called with target timestamp;<br>Elapsed time updates;<br>`tester.takeException() == null`. |
| `T1-EXP-04` | Action Row (Shuffle, Favorite, Repeat) | `NowPlaying`, `M3EToggleButtonGroup` | Size: 844x390, expanded player | Tap Favorite button;<br>Tap Shuffle button;<br>Tap Repeat button | Favorite persists in `HiveKeys.favoritesBox`;<br>Shuffle & Repeat states toggle;<br>`tester.takeException() == null`. |
| `T1-EXP-05` | Queue View Slide-Up & Reordering | `QueueView`, `NowPlaying` | Size: 844x390, expanded player | Tap Queue button (or drag up to progress = 2.0);<br>pumpAndSettle();<br>Drag pull-down to collapse | `QueueView` mounts with reorderable list of upcoming tracks;<br>Pull-down collapses back to expanded player;<br>`tester.takeException() == null`. |

#### Feature 11: Dialogs & Menus
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-DLG-01` | Playback Speed Dialog in Landscape | `PlaybackSpeedDialog`, `NixDialog` | Size: 844x390, any screen active | Call `PlaybackSpeedDialog.show(context)`;<br>pumpAndSettle();<br>Drag slider to 1.5x;<br>Tap 'Done' | Dialog renders title, slider, Done button;<br>Speed updates to 1.5x;<br>Dialog dismisses cleanly;<br>`tester.takeException() == null`. |
| `T1-DLG-02` | Sleep Timer Dialog in Landscape | `SleepTimerDialog`, `NixDialog` | Size: 844x390 | Call `SleepTimerDialog.show(context)`;<br>pumpAndSettle();<br>Tap '30m' chip;<br>Tap 'Close' | Dialog displays preset chips wrapped cleanly;<br>Timer duration updates to 30 mins;<br>Dialog dismisses;<br>`tester.takeException() == null`. |
| `T1-DLG-03` | Skip Silence Dialog in Landscape | `SkipSilenceDialog`, `NixDialog` | Size: 844x390 | Call `SkipSilenceDialog.show(context)`;<br>pumpAndSettle();<br>Toggle trim switch;<br>Tap 'Done' | Compact dialog renders without overflow;<br>Setting toggles;<br>Dialog dismisses;<br>`tester.takeException() == null`. |
| `T1-DLG-04` | Track Info Dialog in Landscape | `TrackInfoDialog`, `NixDialog` | Size: 844x390, mock track | Call `TrackInfoDialog.show(context, track: mockTrack)`;<br>pumpAndSettle();<br>Scroll dialog content;<br>Tap 'CLOSE' | 68x68 artwork and 4 metadata tiles render inside `SingleChildScrollView`;<br>Scrolls smoothly;<br>CLOSE dismisses;<br>`tester.takeException() == null`. |
| `T1-DLG-05` | TopBar Options Menu Dialog | `TopBar`, `NixDialog` | Size: 844x390, expanded player active | Tap more options button in `TopBar`;<br>pumpAndSettle() | Dialog renders options: Favorite, Add to Playlist, Speed, Silence, Timer, Info;<br>Fits within landscape viewport;<br>`tester.takeException() == null`. |

#### Feature 12: Onboarding Page
| Test ID | Test Name | Target Screen / Component | Preconditions & Inputs | Action Sequence | Assertions & Layout Verifications |
|---|---|---|---|---|---|
| `T1-ONB-01` | Onboarding Welcome Page Layout | `OnboardingPage`, Step 1 | Size: 844x390, `hasCompletedOnboarding: false` | `pumpWidget(buildApp())`, settle | Music icon (80), 'Welcome to nix' text, and `ExpressiveHugeButton` render cleanly;<br>Page indicator (4 segments) visible;<br>`tester.takeException() == null`. |
| `T1-ONB-02` | Onboarding Privacy Page Layout | `OnboardingPage`, Step 2 | Size: 844x390, on Step 1 | Tap huge arrow button;<br>pumpAndSettle() | Advances to Step 2 (Privacy);<br>Shield icon, 'Privacy' heading, descriptive text, and 'Next' button render;<br>`tester.takeException() == null`. |
| `T1-ONB-03` | Onboarding Permissions Page (Scrollable) | `OnboardingPage`, Step 3 | Size: 844x390, on Step 2 | Tap 'Next' button;<br>pumpAndSettle() | Advances to Step 3 (Permissions);<br>`M3ESegmentedColumn` (Audio, Notification, Bluetooth) renders inside scroll view without `RenderFlex` overflow;<br>`tester.takeException() == null`. |
| `T1-ONB-04` | Onboarding Username Input Validation | `OnboardingPage`, Step 4 | Size: 844x390, on Step 3 | Tap 'Next';<br>pumpAndSettle();<br>Enter 'Alex' in `TextField` | Advances to Step 4;<br>'Get Started' is disabled when empty;<br>Enters 'Alex' -> 'Get Started' becomes enabled;<br>`tester.takeException() == null`. |
| `T1-ONB-05` | Complete Onboarding Flow into Main App | `OnboardingPage`, `NavigationScreen` | Size: 844x390, on Step 4 with valid name | Tap 'Get Started';<br>pumpAndSettle() | `UserProvider.completeOnboarding()` invoked;<br>Navigates to `NavigationScreen`;<br>`NavigationRail` mounts in landscape;<br>`tester.takeException() == null`. |

---

### 4.2 Exact Assertion Strategy

To ensure zero false positives and comprehensive regression detection, the implementation agent must apply the following assertion rules across all Tier 1 tests:

1. **Mandatory Overflow Assertion**:
   ```dart
   expect(tester.takeException(), isNull, reason: 'RenderFlex overflow occurred in landscape mode');
   ```
   Every test must evaluate this assertion immediately after each `pumpAndSettle()`.

2. **Adaptive Navigation Shell Assertions**:
   ```dart
   // When width >= 600 or width > height:
   expect(find.byType(NavigationRail), findsOneWidget, reason: 'NavigationRail must be present in landscape');
   expect(find.byType(NavigationBar), findsNothing, reason: 'NavigationBar must be absent in landscape');
   
   // Verify rail destinations:
   final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
   expect(rail.destinations.length, 4);
   ```

3. **Miniplayer Bottom Docking Assertions**:
   ```dart
   // Verify miniplayer is seated at the bottom of the screen (bottomOffset == 0.0)
   final miniplayerFinder = find.byType(NowPlaying);
   final miniplayerRect = tester.getRect(miniplayerFinder);
   // On an 844x390 screen, miniplayer bottom must equal 390.0 (or within 1px sub-pixel tolerance)
   expect(miniplayerRect.bottom, closeTo(390.0, 1.0));
   // Verify miniplayer left edge does not overlap NavigationRail (X >= 72.0)
   expect(miniplayerRect.left, greaterThanOrEqualTo(72.0));
   ```

4. **Expanded NowPlaying 2-Column Split Assertions**:
   ```dart
   // When NowPlaying is expanded in landscape (progress == 1.0):
   final artworkRect = tester.getRect(find.byType(TrackImage));
   final controlsRect = tester.getRect(find.byType(PlayerControls));
   
   // Artwork must be on the left half of the screen
   expect(artworkRect.center.dx, lessThan(844.0 * 0.5));
   // Controls must be on the right half of the screen
   expect(controlsRect.center.dx, greaterThan(844.0 * 0.4));
   ```

5. **Detail Page 2-Column Split Assertions**:
   ```dart
   // In AlbumTracksPage, ArtistTracksPage, PlaylistViewPage when width >= 600:
   // Assert presence of Row holding header on left and track list on right:
   final headerRect = tester.getRect(find.byType(NixPageHeader));
   final trackListRect = tester.getRect(find.byType(M3ETrackTile).first);
   expect(headerRect.right, lessThanOrEqualTo(trackListRect.left));
   ```

6. **Interactive State Verification**:
   - Verify provider state updates: `expect(musicProvider.isPlaying, isTrue)`, `expect(settingsProvider.playbackSpeed, 1.5)`.
   - Verify navigation stack changes: `expect(find.byType(TargetSubPage), findsOneWidget)`.

---

### 4.3 Recommended File Layout for `test/e2e/tier1_feature_coverage_test.dart`

The recommended concrete file structure for the implementation worker:

```
test/
└── e2e/
    ├── e2e_test_harness.dart               # Shared test harness (Hive, MultiProvider, mock data)
    └── tier1_feature_coverage_test.dart    # Tier 1 Master Test Suite (all 60 test cases)
```

#### Code Skeleton for `test/e2e/tier1_feature_coverage_test.dart`:

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';

import 'package:nix/core/hive_keys.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/artist.dart';
import 'package:nix/models/music/playlist.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/user_provider.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/artwork_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';

import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/miniplayer/now_playing.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/skip_silence_dialog.dart';
import 'package:nix/ui/widgets/dialogs/track_info_dialog.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';

void main() {
  late Directory tempDir;
  const Size landscapeSize = Size(844, 390);

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('nix_e2e_tier1');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveKeys.settingsBox);
    await Hive.openBox<int>(HiveKeys.colorCacheBox);
    await Hive.openBox(HiveKeys.lyricsBox);
    await Hive.openBox<int>(HiveKeys.favoritesBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  void setLandscape(WidgetTester tester) {
    tester.view.physicalSize = landscapeSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget buildApp({
    Widget home = const NavigationScreen(),
    List<Track>? initialTracks,
    List<Album>? initialAlbums,
    List<Artist>? initialArtists,
    List<Playlist>? initialPlaylists,
  }) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => CurrentMusicProvider()),
        ChangeNotifierProvider(create: (ctx) {
          final mp = MusicProvider()..init(currentMusic: ctx.read<CurrentMusicProvider>());
          if (initialTracks != null) mp.setTracksForTest(initialTracks);
          if (initialAlbums != null) mp.setAlbumsForTest(initialAlbums);
          if (initialArtists != null) mp.setArtistsForTest(initialArtists);
          if (initialPlaylists != null) mp.setPlaylistsForTest(initialPlaylists);
          return mp;
        }),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => SleepTimerProvider()),
        ChangeNotifierProvider(create: (_) => ArtworkProvider()),
        ChangeNotifierProvider(create: (_) => LyricsProvider()),
        Provider(create: (_) => WillPopProvider()),
      ],
      child: MaterialApp(
        home: home,
      ),
    );
  }

  group('Tier 1: Feature Coverage (Landscape 844x390)', () {
    // -------------------------------------------------------------------------
    // Feature 1: NavigationScreen (Adaptive Shell & Routing)
    // -------------------------------------------------------------------------
    group('Feature 1: NavigationScreen', () {
      testWidgets('T1-NAV-01: Landscape NavigationRail Rendering', (tester) async {
        setLandscape(tester);
        await tester.pumpWidget(buildApp());
        await tester.pumpAndSettle();

        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('T1-NAV-02: Tab Switching via NavigationRail', (tester) async { ... });
      testWidgets('T1-NAV-03: Sub-Navigator State Persistence', (tester) async { ... });
      testWidgets('T1-NAV-04: NavigationRail Clearance & Left Inset', (tester) async { ... });
      testWidgets('T1-NAV-05: Back Navigation (PopScope) in Landscape', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 2: Home Page
    // -------------------------------------------------------------------------
    group('Feature 2: Home Page', () {
      testWidgets('T1-HOME-01: Home Page Header & Section Layout', (tester) async { ... });
      testWidgets('T1-HOME-02: Recently Played Horizontal Carousel', (tester) async { ... });
      testWidgets('T1-HOME-03: Albums Carousel & Sub-Page Navigation', (tester) async { ... });
      testWidgets('T1-HOME-04: Preview Songs Sliver List & Play Trigger', (tester) async { ... });
      testWidgets('T1-HOME-05: Section Headers Show All Navigation', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 3: Search Page
    // -------------------------------------------------------------------------
    group('Feature 3: Search Page', () {
      testWidgets('T1-SRCH-01: Search Bar Presence & Layout', (tester) async { ... });
      testWidgets('T1-SRCH-02: Category Filter Chips on Active Search', (tester) async { ... });
      testWidgets('T1-SRCH-03: Live Search Results Rendering', (tester) async { ... });
      testWidgets('T1-SRCH-04: Clear Search Button Interaction', (tester) async { ... });
      testWidgets('T1-SRCH-05: Search History & Clear Dialog Flow', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 4: Library Page
    // -------------------------------------------------------------------------
    group('Feature 4: Library Page', () {
      testWidgets('T1-LIB-01: Library Category & Activity Tiles', (tester) async { ... });
      testWidgets('T1-LIB-02: Navigate to Playlists from Library', (tester) async { ... });
      testWidgets('T1-LIB-03: Navigate to Artists from Library', (tester) async { ... });
      testWidgets('T1-LIB-04: Navigate to Albums from Library', (tester) async { ... });
      testWidgets('T1-LIB-05: Navigate to All Songs & Personal Stats', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 5: Settings Screen & Sub-Pages
    // -------------------------------------------------------------------------
    group('Feature 5: Settings Screen', () {
      testWidgets('T1-SET-01: Main Settings Layout in Landscape', (tester) async { ... });
      testWidgets('T1-SET-02: Appearance Settings Controls', (tester) async { ... });
      testWidgets('T1-SET-03: Playback Settings Sliders & Toggles', (tester) async { ... });
      testWidgets('T1-SET-04: Gestures Settings Haptic & Swipe Options', (tester) async { ... });
      testWidgets('T1-SET-05: Library Settings & About Page', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 6: Albums Page & Album Detail
    // -------------------------------------------------------------------------
    group('Feature 6: Albums Page & Detail', () {
      testWidgets('T1-ALB-01: Albums Grid Responsive Layout', (tester) async { ... });
      testWidgets('T1-ALB-02: Album Sorting Popup Menu', (tester) async { ... });
      testWidgets('T1-ALB-03: Album Detail 2-Column Split View', (tester) async { ... });
      testWidgets('T1-ALB-04: CD Widget Interactive Cover Toggle', (tester) async { ... });
      testWidgets('T1-ALB-05: Album Play & Shuffle Action Row', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 7: Artists Page & Artist Detail
    // -------------------------------------------------------------------------
    group('Feature 7: Artists Page & Detail', () {
      testWidgets('T1-ART-01: Artists Grid Responsive Layout', (tester) async { ... });
      testWidgets('T1-ART-02: Artist Sorting Menu', (tester) async { ... });
      testWidgets('T1-ART-03: Artist Detail 2-Column Split View', (tester) async { ... });
      testWidgets('T1-ART-04: Artist Track List Scrolling & Play', (tester) async { ... });
      testWidgets('T1-ART-05: Artist Discography Play & Shuffle', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 8: Playlists Page & Playlist Detail
    // -------------------------------------------------------------------------
    group('Feature 8: Playlists Page & Detail', () {
      testWidgets('T1-PL-01: Playlists List View Layout', (tester) async { ... });
      testWidgets('T1-PL-02: Create New Playlist Trigger & Flow', (tester) async { ... });
      testWidgets('T1-PL-03: Playlist Detail 2-Column Split View', (tester) async { ... });
      testWidgets('T1-PL-04: Playlist Track Reordering', (tester) async { ... });
      testWidgets('T1-PL-05: Playlist Play & Shuffle Action Row', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 9: Miniplayer (Collapsed Docking & Interactions)
    // -------------------------------------------------------------------------
    group('Feature 9: Miniplayer', () {
      testWidgets('T1-MINI-01: Miniplayer Docking Flush at Bottom', (tester) async { ... });
      testWidgets('T1-MINI-02: Miniplayer Rail Clearance', (tester) async { ... });
      testWidgets('T1-MINI-03: Miniplayer Artwork, Info & Controls Layout', (tester) async { ... });
      testWidgets('T1-MINI-04: Miniplayer Play/Pause Toggle Interaction', (tester) async { ... });
      testWidgets('T1-MINI-05: Miniplayer Horizontal Swipe-to-Skip', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 10: NowPlaying (Expanded 2-Column Player & Queue)
    // -------------------------------------------------------------------------
    group('Feature 10: NowPlaying Expanded & Queue', () {
      testWidgets('T1-EXP-01: Expanded NowPlaying 2-Column Responsive Split', (tester) async { ... });
      testWidgets('T1-EXP-02: Playback Controls in Landscape (Play, Skip)', (tester) async { ... });
      testWidgets('T1-EXP-03: M3E Wavy Seekbar Interaction', (tester) async { ... });
      testWidgets('T1-EXP-04: Action Row (Shuffle, Favorite, Repeat)', (tester) async { ... });
      testWidgets('T1-EXP-05: Queue View Slide-Up & Reordering', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 11: Dialogs & Menus
    // -------------------------------------------------------------------------
    group('Feature 11: Dialogs & Menus', () {
      testWidgets('T1-DLG-01: Playback Speed Dialog in Landscape', (tester) async { ... });
      testWidgets('T1-DLG-02: Sleep Timer Dialog in Landscape', (tester) async { ... });
      testWidgets('T1-DLG-03: Skip Silence Dialog in Landscape', (tester) async { ... });
      testWidgets('T1-DLG-04: Track Info Dialog in Landscape', (tester) async { ... });
      testWidgets('T1-DLG-05: TopBar Options Menu Dialog', (tester) async { ... });
    });

    // -------------------------------------------------------------------------
    // Feature 12: Onboarding Page
    // -------------------------------------------------------------------------
    group('Feature 12: Onboarding Page', () {
      testWidgets('T1-ONB-01: Onboarding Welcome Page Layout', (tester) async { ... });
      testWidgets('T1-ONB-02: Onboarding Privacy Page Layout', (tester) async { ... });
      testWidgets('T1-ONB-03: Onboarding Permissions Page (Scrollable)', (tester) async { ... });
      testWidgets('T1-ONB-04: Onboarding Username Input Validation', (tester) async { ... });
      testWidgets('T1-ONB-05: Complete Onboarding Flow into Main App', (tester) async { ... });
    });
  });
}
```

---

## 5. Verification Method

### 5.1 Verification Commands
To verify the specification's validity and check project baseline integrity:

```bash
# 1. Run static analysis (must report zero errors/warnings)
flutter analyze

# 2. Run existing unit & widget test suite (24 tests must pass)
flutter test

# 3. Once test/e2e/tier1_feature_coverage_test.dart is implemented:
flutter test test/e2e/tier1_feature_coverage_test.dart
```

### 5.2 Independent Invalidation Conditions
This report's design and test catalog would be invalidated if:
1. `NavigationScreen` adopts a bottom floating bar or collapsible drawer rather than `NavigationRail` for landscape mode.
2. The team replaces `IndexedStack` with an imperative router (e.g. `go_router`) that breaks sub-navigator tab key state persistence.
3. Expanded `NowPlaying` abandons the 2-column split layout and attempts a single-column layout on landscape mobile devices.
4. `NixDialog` is deprecated in favor of native platform modals, altering how constraints and padding are applied.
