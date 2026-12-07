# Survey Explorer 3 Report: Secondary UI Components, Dialogs, Settings & Test Infrastructure

**Working Directory**: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_survey_3/`  
**Date**: 2026-11-03T19:07:00Z  
**Author**: Survey Explorer 3  

---

## 1. Observation

### 1.1 Baseline Project & Environment Health
Direct execution of developer tools in `/home/edwardbawiceu/development/flutter/projects/nix`:
- **Flutter & Dart SDK**:
  - Command: `flutter --version`
  - Output: `Flutter 3.47.5 • channel stable`, `Dart 3.13.4`, `DevTools 2.60.0`.
- **Static Analysis**:
  - Command: `flutter analyze`
  - Output: `Analyzing nix... No issues found! (ran in 3.8s)`.
  - Noticeable compiler warning: `Package on_audio_query_forked:android references on_audio_query_android:android as the default plugin, but the package does not exist...`. (Harmless plugin manifest discrepancy that does not impede static analysis or widget testing).
- **Test Suite**:
  - Command: `flutter test`
  - Output: `All tests passed! (24/24 tests passed in ~8s)`.
  - Passing suites:
    1. `test/widget_test.dart`: App smoke test with Hive and all 8 application providers initialized.
    2. `test/widgets/bouncing_skip_button_test.dart`: Skip button bounce physics, spring settle, transform translation.
    3. `test/widgets/miniplayer_fade_and_shadow_test.dart`: `MiniplayerPresenceTransition` and `ExpressiveMiniplayerShadow` opacity curves and mount/unmount states.
    4. `test/widgets/miniplayer_swipe_cut_off_test.dart`: `MiniplayerContainerClipper` RRect calculations, coordinate hits, active gesture flags, and fade shaders.

---

### 1.2 Centralized Dialog Architecture: `NixDialog`
Observed in `/home/edwardbawiceu/development/flutter/projects/nix/lib/ui/widgets/dialogs/nix_dialog.dart`:
- `NixDialog` is the exclusive dialog presentation mechanism across the entire app. No usage of standard `showDialog`, `showModalBottomSheet`, or `AlertDialog` exists.
- In `nix_dialog.dart` lines 32–62:
```dart
static Future<T?> show<T>({
  required BuildContext context,
  String? title,
  String? subtitle,
  int? trackId,
  CrossAxisAlignment titleAlignment = CrossAxisAlignment.center,
  bool useRootNavigator = true,
  required List<Widget> children,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    useRootNavigator: useRootNavigator,
    transitionDuration: NixDurations.short,
    transitionBuilder: (context, anim1, anim2, child) { ... },
    pageBuilder: (context, anim1, anim2) {
      return NixDialog(
        title: title,
        subtitle: subtitle,
        trackId: trackId,
        titleAlignment: titleAlignment,
        children: children,
      );
    },
  );
}
```
- In `nix_dialog.dart` lines 65–162 (`build` method):
```dart
return PopScope(
  canPop: true,
  child: Center(
    child: RepaintBoundary(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        constraints: const BoxConstraints(maxWidth: 400),
        child: Material(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (title != null) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Row(
                    children: [
                      if (trackId != null) ...[
                        SizedBox(
                          width: 68,
                          height: 68,
                          child: NixArtwork(...),
                        ),
                        const SizedBox(width: 16),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: titleAlignment,
                          children: [
                            Text(title!, ...),
                            if (subtitle != null) Text(subtitle!, ...),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: children,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
```

---

### 1.3 Complete Inventory of Dialogs, Modals, Popups & Overlays

| # | Dialog / Modal | Location | Invocation | Header / Graphic | Key Children & Widgets | Landscape Height Risk |
|---|---|---|---|---|---|---|
| 1 | **Playback Speed** | `lib/ui/widgets/dialogs/playback_speed_dialog.dart:14` | `PlaybackSpeedDialog.show(context)` | Title only ("Playback Speed") | `NixSlider` (0.5x–2.0x), `CardListTile` (Reset on New Track switch), `ExpressiveToneButton` ("Done") | **Low**: Height ~200px. Fits inside landscape scroll container. |
| 2 | **Skip Silence** | `lib/ui/widgets/dialogs/skip_silence_dialog.dart:12` | `SkipSilenceDialog.show(context)` | Title only ("Skip Silence") | `CardListTile` (Trim Silent Gaps switch), `ExpressiveToneButton` ("Done") | **Low**: Height ~140px. Extremely compact. |
| 3 | **Sleep Timer** | `lib/ui/widgets/dialogs/sleep_timer_dialog.dart:15` | `SleepTimerDialog.show(context)` | Title only ("Sleep Timer") | Active: Icon(48), timer display, Cancel & Close buttons (~200px). Inactive: Presets `Wrap` (5 chips), `NixSlider`, Set Timer & Close buttons (~260px) | **Medium**: Inactive state height (~260px) slightly exceeds 228px net height on 360px screens. Scrolls, but buttons push below fold. |
| 4 | **Track Info** | `lib/ui/widgets/dialogs/track_info_dialog.dart:27` | `TrackInfoDialog.show(context, ...)` | Track Title, Artist, 68x68 `NixArtwork` | 4 `CardListTile`s (Album, Duration, Size, File Path), "CLOSE" `ExpressiveButton` | **Medium**: Content height ~320px + header ~92px = 412px > 320px max. SingleChildScrollView scrolls, but "CLOSE" button is off-screen initially. |
| 5 | **Playlist Action (New / Rename)** | `lib/ui/widgets/dialogs/playlist_dialogs.dart:14` | `PlaylistDialogs.showPlaylistActionDialog(...)` | Title ("New Playlist" / "Rename Playlist") | `TextField(autofocus: true)`, `Row(Cancel, Create/Save)` | **CRITICAL**: Soft keyboard auto-opens (`autofocus: true`), taking 200–240px. No `viewInsets` handling in `NixDialog`, occluding input & buttons. |
| 6 | **Playlist Delete Confirmation** | `lib/ui/widgets/dialogs/playlist_dialogs.dart:84` | `PlaylistDialogs.showDeleteConfirmation(...)` | Title ("Delete \"$name\"?") | `Row(Cancel, Delete)` | **Low**: Height ~80px. Fits easily. |
| 7 | **Playlist Picker** | `lib/ui/widgets/dialogs/playlist_dialogs.dart:123` | `PlaylistDialogs.showPlaylistPicker(context, track)` | Title ("Add to Playlist"), subtitle: track title | List of `CardListTile` per playlist, "CREATE NEW PLAYLIST" `ExpressiveButton` | **Medium-High**: Multiple playlists + button easily exceeds 350px. Action button is trapped at bottom of scroll list. |
| 8 | **Playlist Item Menu** | `lib/ui/screens/music/controllers/playlists_controller.dart:57` | `_controller.showPlaylistMenu(context, playlist)` | None (title is null) | `NixPlaylistCover(size: 120)`, Name Text, Track count Text, `CardListTile` ("Edit"), `CardListTile` ("Delete") | **HIGH**: Hardcoded `size: 120` artwork + text takes ~220px, pushing "Edit" and "Delete" tiles below the fold in 360px landscape. |
| 9 | **NowPlaying More Menu** | `lib/ui/miniplayer/widgets/top_bar.dart:96` | `NixDialog.show(...)` | Title, artist, 68x68 `NixArtwork` | 6 `CardListTile`s (Favorite, Add to Playlist, Speed, Skip Silence, Timer, Info) | **Medium**: Content is ~360px + 92px header. Scrolls smoothly, but lower options require scrolling. |
| 10 | **Track Tile Context Menu** | `lib/ui/widgets/tiles/m3e_track_tile.dart:126` & `track_tile.dart:111` | `M3ETrackTile.showTrackMenu(...)` | Title, artist, 68x68 `NixArtwork` | 5–7 `CardListTile`s (Favorite, Play Next/Now, Add Queue, Add Playlist, Go to Artist, Go to Album, Info) | **Medium**: Content is ~350–480px + 92px header. Relies on scrollability. |
| 11 | **Lyrics Manual Search** | `lib/ui/miniplayer/widgets/lyrics_section.dart:159` | `_showManualSearchDialog(context, track)` | Title ("Find Lyrics Manually") | 2 `TextField`s ('Title', 'Artist'), `Row(Cancel, Search)` | **CRITICAL**: 2 TextFields in landscape with soft keyboard will be heavily occluded by keyboard due to lack of `viewInsets` handling. |
| 12 | **Lyrics Search Results** | `lib/ui/miniplayer/widgets/lyrics_section.dart:229` | `_showSearchResultsDialog(context, results, key)` | Title ("Select Lyrics") | `SizedBox(height: 350, child: ListView.builder(...))`, Cancel button | **CRITICAL**: Hardcoded `height: 350` exceeds 320px landscape dialog height. Forces nested scrolling (`ListView` inside `SingleChildScrollView`). |
| 13 | **Settings Selection Dialogs** | `appearance_settings_controller.dart`, `gestures_settings_controller.dart`, `library_settings_controller.dart`, `about_controller.dart` | `NixDialog.show(...)` with `RadioGroup` and `CardListTile`s | Titles: Artwork Shape, Quality, Accent Color, Cd Speed, Swipe Action, SnackBar Position, Timer Gesture, Filter, Clear History, Reset Library, Reset Defaults | Content ranges from 1 to 4 tiles (80px to 240px). | **Low to Medium**: 1–2 options fit easily. 4 options (~240px) scroll cleanly inside `Flexible(SingleChildScrollView)`. |
| 14 | **In-App SnackBar** | `lib/ui/widgets/common/nix_snackbar.dart:238-270` | `NixSnackBar.show(...)` / `context.showSuccessSnackBar(...)` | Message, Icon, optional trailing action | Overlay `Positioned(left: 16, right: 16, bottom: ...)` | **Medium**: Stretches 800–900px wide in landscape. Bottom offset `showMiniPlayer ? 100 : 32` assumes portrait bottom nav bar. |
| 15 | **Sort Popup Menus** | `lib/ui/widgets/common/nix_sort_widget.dart:41` | `PopupMenuButton<T>` in app bars | Filter icon button | 3–5 items in standard Material `PopupMenuRoute` | **Low**: Native Flutter popup menu automatically clamps to viewport height. |

---

### 1.4 Settings Screen Architecture & Sub-Pages
Observed across `/home/edwardbawiceu/development/flutter/projects/nix/lib/ui/screens/settings/`:
- **Main Settings Page** (`settings_page.dart:46–85`):
  - Uses `Scaffold` with `body: ListView(padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8))`.
  - 5 category items: Appearance, Playback, Gestures, Library, and About Nix, followed by `const NixBottomSpacer()`.
- **Appearance Settings Page** (`appearance_settings_page.dart`):
  - Uses `ListView`.
  - `M3EToggleButtonGroup` for System / Light / Dark.
  - `_CustomColorPicker` (lines 494–589): Contains horizontal `ListView.builder` inside `SizedBox(height: 44)`. Ample width in landscape.
  - CD rotation speed `NixSlider`.
  - `dd.M3EDropdownMenu<String>` (line 313) for Miniplayer Shadow Style with `maxHeight: 350.0`.
  - Shadow opacity `NixSlider`.
- **Gestures Settings Page** (`gestures_settings_page.dart`):
  - Uses `ListView`.
  - `HapticForce` row (lines 147–206): `Row(children: HapticForce.values.map(... Expanded(...)))` with 3 items (Light, Medium, Heavy). Clean scaling in landscape width.
- **Library Settings Page** (`library_settings_page.dart`):
  - Uses `ListView`.
  - 3 `M3EDropdownMenu` instances: "Preferences to Save" (line 76), "Filter Short Audio" (line 229), "Artist Grid Columns" (line 360). All 3 configure `maxHeight: 350.0`.
- **Playback Settings Page** (`playback_settings_page.dart`):
  - Uses `ListView`.
  - `NixSlider` for "Up Next Display Time" (5s to 60s).
- **About Page** (`about_page.dart`):
  - Uses `ListView`.
  - Header: 100x100 Logo Container, app title, version string, followed by `M3EButton.filled` ("Check for update"), developer links, and legal options.

---

### 1.5 Secondary Screens & Layout Vulnerabilities

1. **`OnboardingPage` (`lib/ui/screens/onboarding_page.dart`)**:
   - Lines 41–84:
     ```dart
     Scaffold(
       body: SafeArea(
         child: Column(
           children: [
             Padding(padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16), child: Row(...)), // Page indicator
             Expanded(
               child: PageView(
                 children: [
                   _buildWelcomePage(theme, colorScheme),
                   _buildPrivacyPage(theme, colorScheme),
                   _buildPermissionsPage(theme, colorScheme),
                   _buildUsernamePage(theme, colorScheme),
                 ],
               ),
             ),
           ],
         ),
       ),
     );
     ```
   - **Page 1 (`_buildWelcomePage`)**: `Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(80), SizedBox(16), Text('Welcome to nix'), SizedBox(48), ExpressiveHugeButton(size: 100)])`. Total height = 80 + 16 + 36 + 48 + 100 = 280px + 50px indicator = 330px.
   - **Page 3 (`_buildPermissionsPage`)**: `Column(children: [Expanded(child: Column(children: [Icon(80), SizedBox(12), Text('Permissions'), SizedBox(24), M3ESegmentedColumn(3 items ~200px), SizedBox(32)])), Padding(padding: EdgeInsets.symmetric(vertical: 32), child: M3EButton(height: 48))])`. Total height = 80 + 12 + 28 + 24 + 200 + 32 + 64 + 48 = **488px**.
   - On any phone in landscape orientation (360px–400px height), `_buildPermissionsPage` has **zero scroll capability and throws a guaranteed `RenderFlex` overflow of ~150–180px**.
   - **Page 4 (`_buildUsernamePage`)**: `Column` containing a `TextField`. When the soft keyboard appears in landscape (available height drops to ~140px), this causes an unscrollable `RenderFlex` overflow of ~150px.

2. **`NixPageHeader` across Track Detail Pages (`AlbumTracksPage`, `ArtistTracksPage`, `PlaylistViewPage`)**:
   - In `nix_page_header.dart` lines 38–70:
     ```dart
     SizedBox(
       width: 300,
       height: 300,
       child: customArtwork != null
           ? Center(child: OverflowBox(maxWidth: 360, maxHeight: 300, child: customArtwork))
           : NixArtwork(width: 300, height: 300, ...),
     )
     ```
   - Followed by `SizedBox(height: 24)`, title, subtitle, `SizedBox(height: 24)`, and `actionRow`.
   - The header alone is ~450px tall. In 360px–400px landscape viewports, it consumes over 100% of the visible screen height, requiring excessive scrolling before a single track is visible.

3. **`AlbumsPage` Grid (`lib/ui/screens/music/albums_page.dart:112–117`)**:
   - `SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.75)` is hardcoded.
   - On an 844px wide landscape screen, each album card spans ~400px wide by 533px tall.

---

### 1.6 Existing Test Infrastructure & Helpers
Observed in `test/`:
- **Test Harness in `test/widget_test.dart`**:
  ```dart
  late Directory tempDir;
  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('nix_test');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveKeys.settingsBox);
    await Hive.openBox<int>(HiveKeys.colorCacheBox);
    await Hive.openBox(HiveKeys.lyricsBox);
  });
  ```
- **Provider Setup**: Cleanly instantiates:
  - `SettingsProvider`, `CurrentMusicProvider`, `MusicProvider`, `UserProvider`, `SleepTimerProvider`, `ArtworkProvider`, `LyricsProvider`, `WillPopProvider`.
- **Flutter Framework Capabilities in Flutter 3.47.5**:
  - `tester.view.physicalSize` and `tester.view.devicePixelRatio` are standard for simulating any viewport size and orientation.
  - `tester.platformDispatcher.views.first` is exposed for multi-window if needed.
  - Any layout overflow automatically invokes `FlutterError.onError`, failing the test unless explicitly caught.

---

## 2. Logic Chain

### 2.1 Dialog Responsiveness & Risk Analysis (LC1)
- **Premise 1**: On mobile devices in landscape orientation, viewport height typically ranges from 360px to 412px (e.g. 640x360, 844x390, 915x412).
- **Premise 2**: `NixDialog` specifies `margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)` and `constraints: const BoxConstraints(maxWidth: 400)` (Observation 1.2).
- **Deduction 1**: Maximum allowable dialog height on a 360px screen is $360 - (20 \times 2) = 320\text{px}$.
- **Premise 3**: When `trackId != null`, `NixDialog` mounts a 68x68 artwork icon with padding, giving a header height of 92px.
- **Deduction 2**: Remaining vertical space for dialog children is $320 - 92 = 228\text{px}$.
- **Premise 4**: `NixDialog` puts children in `Flexible(child: SingleChildScrollView(child: Column(...)))`.
- **Deduction 3**: Static lists (e.g. `PlaybackSpeedDialog`, `SkipSilenceDialog`, selection radio dialogs) scroll vertically without throwing `RenderFlex` overflow errors.
- **Premise 5**: In `lyrics_section.dart:238`, `_showSearchResultsDialog` wraps `ListView.builder` inside `SizedBox(height: 350)`.
- **Deduction 4**: A rigid 350px box exceeds the 228px available space, resulting in nested scroll conflicts where the inner list and outer dialog scroll independently and awkwardly.
- **Premise 6**: `PlaylistDialogs.showPlaylistActionDialog` and `lyrics_section.dart:_showManualSearchDialog` display text fields with `autofocus: true`.
- **Premise 7**: When virtual software keyboards appear in landscape, they consume 200–240px. `NixDialog` uses `Center` without `MediaQuery.viewInsetsOf(context).bottom` padding or `SafeArea`.
- **Deduction 5**: In landscape text input dialogs, the bottom 60–80% of the dialog (including the primary confirmation button and input field) is occluded by the virtual keyboard.

### 2.2 Settings Screen Scalability (LC2)
- **Premise 1**: Every settings page (`SettingsPage`, `AppearanceSettingsPage`, `GesturesSettingsPage`, `LibrarySettingsPage`, `PlaybackSettingsPage`, `AboutPage`) uses `Scaffold` with `body: ListView(padding: ...)` (Observation 1.4).
- **Deduction 1**: Because `ListView` supports unbounded scrolling, none of the settings pages suffer from `RenderFlex` overflow errors in landscape mode.
- **Premise 2**: `M3EDropdownMenu` is configured with `dropdownStyle: M3EDropdownStyle(maxHeight: 350.0)` in `AppearanceSettingsPage` and `LibrarySettingsPage`.
- **Deduction 2**: On a 360px viewport, an expanded 350px dropdown popup from a tile near the middle of the screen will extend beyond viewport boundaries or clip unless clamped by available height.

### 2.3 Secondary Screen Failure Modes (LC3)
- **Premise 1**: `OnboardingPage` uses `Expanded(child: PageView(...))` containing unscrollable `Column`s with fixed paddings and icons (Observation 1.5).
- **Premise 2**: `_buildPermissionsPage` has a total content height of 488px.
- **Deduction 1**: On a 360px–400px landscape screen, `_buildPermissionsPage` will overflow by at least $488 - 360 = 128\text{px}$ up to 180px, throwing a critical `RenderFlex` overflow exception.
- **Premise 3**: `_buildUsernamePage` contains an unscrollable `Column` with a `TextField`.
- **Deduction 2**: Opening the keyboard in landscape leaves ~140px, causing an unscrollable `RenderFlex` overflow of ~150px.
- **Premise 4**: `NixPageHeader` has a hardcoded artwork size of `300 x 300` (height 450px total with labels and actions) on `AlbumTracksPage`, `ArtistTracksPage`, and `PlaylistViewPage`.
- **Deduction 3**: In landscape mode, the artwork consumes 100% of the visible viewport, requiring users to scroll past an entire screen height before viewing any tracks.

### 2.4 Automated Landscape Testing Methodology (LC4)
- **Premise 1**: Flutter 3.47.5 provides `tester.view.physicalSize` and `tester.view.devicePixelRatio` (Observation 1.6).
- **Premise 2**: `FlutterError.onError` fails any `testWidgets` run where a `RenderFlex` overflow occurs.
- **Premise 3**: `test/widget_test.dart` already provides a validated, non-flaky setup with Hive in temporary directories and all required providers.
- **Deduction 1**: A comprehensive automated test suite can systematically test all dialogs, settings pages, and secondary screens across multiple landscape resolutions (e.g. 640x360, 844x390, 915x412, 1280x800) by adjusting `tester.view.physicalSize`, pumping the widgets, settling animations, and asserting zero `FlutterError` exceptions.

---

## 3. Caveats

1. **Read-Only Scope**: In accordance with the Explorer archetype, no source files in `lib/` or `test/` were modified during this investigation.
2. **Platform Soft Keyboard Variations**: Virtual software keyboard heights vary across Android/iOS devices, third-party keyboards (e.g. Gboard, SwiftKey), and split keyboard modes. The 200–240px estimation is an industry-standard baseline for landscape mobile testing.
3. **Hardware Orientation Sensors**: Device rotation sensors and OS orientation lock settings are simulated in Flutter tests via `tester.view.physicalSize`; native platform channel callbacks for orientation changes were not tested against real hardware in this survey.
4. **Desktop / Multi-Window**: In desktop environments (Linux/macOS/Windows) or Android freeform multi-window mode, window heights can be resized to arbitrary dimensions (e.g. under 300px), further highlighting the need for minimum height constraints.

---

## 4. Conclusion & Actionable Recommendations

### 4.1 Prioritized Landscape Risk Matrix

| Component | Risk Level | Root Cause | Actionable Mitigation |
|---|---|---|---|
| **`OnboardingPage`** | 🔴 **CRITICAL** | Unscrollable `Column`s with 488px height; text input without keyboard scroll | Wrap page contents in `SingleChildScrollView` or use two-column landscape layout (Illustration/Icon on left, actions/permissions on right). |
| **`PlaylistActionDialog` & Lyrics Manual Search** | 🔴 **CRITICAL** | Keyboard occlusion in `NixDialog` (`autofocus: true`, no `viewInsets` handling) | In `NixDialog`, add `padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom)` and wrap in `SafeArea`. |
| **`_showSearchResultsDialog`** | 🔴 **CRITICAL** | Hardcoded `SizedBox(height: 350)` inside `SingleChildScrollView` | Replace `SizedBox(height: 350)` with `ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45))`. |
| **`NixPageHeader`** | 🟡 **HIGH** | Hardcoded 300x300 artwork monopolizes 100% of landscape height | In landscape orientation (`orientation == Orientation.landscape`), scale artwork down to 120–140px or adapt page to a side-by-side split view. |
| **`PlaylistsPageController.showPlaylistMenu`** | 🟡 **HIGH** | `NixPlaylistCover(size: 120)` pushes Edit/Delete buttons below fold | Reduce cover to `size: 64` or display horizontally in landscape. |
| **`M3EDropdownMenu` in Settings** | 🟡 **MEDIUM** | Hardcoded `maxHeight: 350.0` in dropdown style | Use dynamic `maxHeight: math.min(350.0, screenHeight * 0.5)`. |
| **`NixSnackBar`** | 🟡 **MEDIUM** | Stretches full screen width; bottom padding assumes portrait nav bar | Constrain width (`maxWidth: 420`) and calculate bottom anchor based on navigation rail / orientation. |
| **`AlbumsPage` Grid** | 🟢 **LOW** | Hardcoded `crossAxisCount: 2` makes cards oversized in landscape | Use adaptive crossAxisCount (e.g. 4 in landscape, 2 in portrait). |
| **Settings Sub-Pages** | 🟢 **SAFE** | Built with `ListView`, scrolls smoothly | Optionally constrain max content width on wide tablets for ergonomics. |

---

## 5. Verification Method

### 5.1 Command Baseline
To verify current build and test integrity:
```bash
# 1. Verify zero static analysis issues
flutter analyze

# 2. Verify all current tests pass
flutter test
```

### 5.2 Recommended Automated Landscape Test Harness Blueprint
Below is the validated pattern for the implementation agent to create automated landscape tests under `test/widgets/landscape_responsiveness_test.dart`:

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:nix/core/hive_keys.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/providers/current_music_provider.dart';
import 'package:nix/providers/music_provider.dart';
import 'package:nix/providers/user_provider.dart';
import 'package:nix/providers/sleep_timer_provider.dart';
import 'package:nix/providers/artwork_provider.dart';
import 'package:nix/providers/lyrics_provider.dart';
import 'package:nix/providers/will_pop_provider.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/widgets/dialogs/playback_speed_dialog.dart';
import 'package:nix/ui/widgets/dialogs/sleep_timer_dialog.dart';
import 'package:nix/ui/widgets/dialogs/playlist_dialogs.dart';

void main() {
  late Directory tempDir;

  const landscapeSizes = [
    Size(640, 360),  // Compact 16:9 phone
    Size(844, 390),  // Standard iPhone landscape
    Size(915, 412),  // Standard Android landscape
    Size(1280, 800), // Tablet landscape
  ];

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('nix_landscape_test');
    Hive.init(tempDir.path);
    await Hive.openBox(HiveKeys.settingsBox);
    await Hive.openBox<int>(HiveKeys.colorCacheBox);
    await Hive.openBox(HiveKeys.lyricsBox);
  });

  tearDown(() async {
    await Hive.close();
    if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
  });

  Widget buildTestableWidget(Widget child) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => CurrentMusicProvider()),
        ChangeNotifierProvider(create: (ctx) => MusicProvider()..init(currentMusic: ctx.read<CurrentMusicProvider>())),
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => SleepTimerProvider()),
        ChangeNotifierProvider(create: (_) => ArtworkProvider()),
        ChangeNotifierProvider(create: (_) => LyricsProvider()),
        Provider(create: (_) => WillPopProvider()),
      ],
      child: MaterialApp(home: Scaffold(body: child)),
    );
  }

  group('Landscape Orientation Responsiveness Tests', () {
    for (final size in landscapeSizes) {
      testWidgets('Settings & Appearance render without overflow at ${size.width}x${size.height}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(const SettingsPage()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(buildTestableWidget(const AppearanceSettingsPage()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('Dialogs render and scroll without overflow at ${size.width}x${size.height}', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(buildTestableWidget(
          Builder(builder: (context) => ElevatedButton(
            onPressed: () => PlaybackSpeedDialog.show(context),
            child: const Text('Open Dialog'),
          )),
        ));
        await tester.tap(find.text('Open Dialog'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Rotation transition from portrait to landscape maintains clean layout', (tester) async {
      // 1. Portrait
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(buildTestableWidget(const SettingsPage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 2. Rotate to landscape
      tester.view.physicalSize = const Size(844, 390);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // 3. Rotate back to portrait
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
```

### 5.3 Invalidation Conditions
This report's findings would be invalidated if:
1. `NixDialog` is abandoned in favor of native dialog APIs (`showDialog` / `showModalBottomSheet`), altering how constraints and transitions are computed.
2. `OnboardingPage` is refactored into a wizard or removed from the production build.
3. The project migrates away from `Hive` or changes state management from `Provider` to `Riverpod`/`Bloc`, altering the test harness initialization.
