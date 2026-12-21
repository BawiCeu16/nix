# Nix — Architecture & Structure

## Overview

Nix is a gesture-driven, minimal music player. Its architecture is built around three principles:

1. **Native-first media access** — `on_audio_query_forked` reads directly from Android's MediaStore. No filesystem scanning, no manual metadata parsing.
2. **Physics-based UI** — The miniplayer uses raw `PointerEvent` + `VelocityTracker` combined with `motor` springs to derive squish, bounce, and snap behaviors rather than high-level gesture detectors.
3. **Scoped state** — Global providers handle data and playback. Frame-by-frame animation state is always local to the widget that owns it.

---

## Directory Tree

```
lib/
├── main.dart                                  # Lean entry point, delegates to AppInitializer & AppProviders
│
├── core/
│   ├── app_initializer.dart                   # Bootstrap Hive storage & AudioService initialization
│   ├── constants.dart                         # Application-wide constants
│   ├── format.dart                            # Extension methods: duration, bytes formatting
│   ├── haptic_utils.dart                      # Haptic feedback helpers
│   ├── hive_keys.dart                         # Centralized constants for all persistent storage keys
│   ├── math_utils.dart                        # Pure math helpers: rangeProgress, norm, inverseAboveOne
│   ├── motion.dart                            # Convenience barrel export for motion/motion.dart
│   └── motion/
│       ├── motion.dart                        # Unified motion barrel (hides motor's Track collision)
│       ├── nix_curves.dart                    # Animation curve tokens
│       ├── nix_durations.dart                 # Duration tokens
│       ├── nix_motion_physics.dart            # Scroll and gesture physics helpers
│       └── nix_springs.dart                   # Motor spring definitions
│
├── models/
│   ├── music/
│   │   ├── album.dart                         # Album model
│   │   ├── artist.dart                        # Artist model
│   │   ├── playlist.dart                      # Playlist model
│   │   └── track.dart                         # Track model
│   └── settings/
│       ├── artwork_quality.dart               # Artwork quality enum
│       └── timer_gesture.dart                 # Sleep timer gesture enum
│
├── providers/
│   ├── app_providers.dart                     # Global MultiProvider dependency tree configuration
│   ├── artwork_provider.dart                  # Artwork extraction & caching
│   ├── current_music_provider.dart            # BaseAudioHandler: playback, queue, shuffle, seek
│   ├── lyrics_provider.dart                   # Lyrics fetching & sync state
│   ├── music_provider.dart                    # MediaStore scan, songs/albums/artists/playlists state
│   ├── settings_provider.dart                 # Appearance & playback settings (Hive-backed)
│   ├── sleep_timer_provider.dart              # Sleep timer countdown & auto-stop logic
│   ├── user_provider.dart                     # User profile (name, avatar)
│   └── will_pop_provider.dart                 # Back-button interception bridge
│
├── services/
│   ├── app_update_controller.dart             # In-app update flow state controller
│   ├── app_update_service.dart                # GitHub Actions release checker, downloader & SHA-256 verifier
│   ├── background_worker.dart                 # Background isolate task helpers
│   ├── lyrics_service.dart                    # LRCLIB HTTP API, LRC text parser, title cleaner & cache
│   ├── media_library_service.dart             # Native MediaStore scanning and isolate library parsing
│   ├── playlist_repository.dart               # Hive playlist persistence and CRUD logic
│   ├── settings_repository.dart               # Hive settings persistence and search history
│   ├── snackbar_service.dart                  # Global snackbar service backed by nix_design NixSnackBar
│   └── user_repository.dart                   # Hive user metadata persistence
│
└── ui/
    ├── nix_app.dart                           # Root widget: Material 3 dynamic color theming & app routing
    ├── controllers/
    │   └── padding_controller.dart            # Responsive content width, inset & spacer helpers
    ├── theme/
    │   └── nix_theme.dart                     # Material 3 dynamic color theme builder
    ├── miniplayer/
    │   ├── controllers/
    │   │   ├── audio_output_controller.dart   # Audio output route detection controller
    │   │   └── now_playing_controller.dart    # Physics, clamping, and animation calculation engine
    │   ├── models/
    │   │   └── animation_data.dart            # PlayerAnimationData: computed progress values bundle
    │   ├── now_playing.dart                   # Miniplayer view & orchestrator (PointerEvent + VelocityTracker)
    │   └── widgets/
    │       ├── audio_output_button.dart       # Audio route selector button (currently disabled in now_playing.dart)
    │       ├── bouncing_skip_button.dart      # Skip button with spring bounce animation
    │       ├── expressive_miniplayer_shadow.dart # Miniplayer elevation/shadow treatment
    │       ├── lyrics_section.dart            # Synced lyrics view
    │       ├── miniplayer_presence_transition.dart # Appear/dismiss transition wrapper
    │       ├── player_controls.dart           # Play/pause, seek slider, skip, shuffle buttons
    │       ├── queue_view.dart                # "Up Next" queue list (slides in on over-drag)
    │       ├── top_bar.dart                   # "Now Playing" label + dismiss chevron
    │       ├── track_image.dart               # Artwork: animated size, border-radius, parallax
    │       └── track_info.dart                # Title + artist with animated switcher on track change
    │
    ├── screens/
    │   ├── controllers/
    │   │   ├── navigation_controller.dart     # Adaptive shell, tab persistence & back-navigation arbitration
    │   │   ├── onboarding_controller.dart     # First-launch onboarding state
    │   │   └── stats_controller.dart          # Listening stats state
    │   ├── navigation_screen.dart             # Root scaffold: NavigationBar/NavigationRail, miniplayer stack
    │   ├── onboarding_page.dart               # First-launch storage permission flow
    │   ├── stats_page.dart                    # User stats and profile page
    │   │
    │   ├── main/
    │   │   ├── controllers/
    │   │   │   ├── home_controller.dart
    │   │   │   ├── library_controller.dart
    │   │   │   └── search_controller.dart
    │   │   ├── home_page.dart                 # Recently played, albums carousel, all songs preview
    │   │   ├── library_page.dart              # Tab host: Songs / Albums / Artists / Playlists
    │   │   └── search_page.dart               # Real-time search across songs, albums, artists
    │   │
    │   ├── music/
    │   │   ├── controllers/
    │   │   │   ├── albums_controller.dart
    │   │   │   ├── artists_controller.dart
    │   │   │   ├── playlists_controller.dart
    │   │   │   └── tracks_controller.dart
    │   │   ├── albums_page.dart               # Albums grid & AlbumTracksPage detail screen
    │   │   ├── artists_page.dart              # Artists grid & ArtistTracksPage detail screen
    │   │   ├── playlist_view_page.dart        # Playlist detail with reorderable track list
    │   │   ├── playlists_page.dart            # Playlists list + create / delete
    │   │   └── tracks_page.dart               # Generic reusable songs list (sort, shuffle, play all)
    │   │
    │   └── settings/
    │       ├── controllers/
    │       │   ├── about_controller.dart
    │       │   ├── appearance_settings_controller.dart
    │       │   ├── gestures_settings_controller.dart
    │       │   ├── library_settings_controller.dart
    │       │   ├── playback_settings_controller.dart
    │       │   └── settings_controller.dart
    │       ├── settings_page.dart             # Settings entry with navigation to sub-pages
    │       ├── about_page.dart                # App version, update checker & release details
    │       ├── appearance_settings_page.dart  # Theme seed color, AMOLED, CD artwork options
    │       ├── gestures_settings_page.dart    # Gesture settings
    │       ├── library_settings_page.dart     # Library settings
    │       └── playback_settings_page.dart    # Skip silence, speed, lyrics options
    │
    └── widgets/
        ├── buttons/                           # ExpressiveButton, ExpressiveHugeButton, ExpressiveToneButton, NixIconButton
        ├── common/                            # CD widget, artwork, headers, list helpers, slider, sort widget, etc.
        ├── dialogs/                           # AppUpdateDialog, NixDialog, playback/playlist/lyrics/timer/track dialogs
        └── tiles/                             # AlbumCardTile, M3ETrackTile, NixChoiceChip, QueueTile, TrackCardTile
```

---

## Providers

| Provider | Extends | Responsibility |
|---|---|---|
| `CurrentMusicProvider` | `BaseAudioHandler` + `ChangeNotifier` | Playback engine: play, pause, seek, skip, queue, shuffle, repeat. Integrates with `audio_service` for background + notification controls. |
| `MusicProvider` | `ChangeNotifier` | MediaStore scan via `on_audio_query_forked`. Exposes `songs`, `albums`, `artists`, `playlists`, `recentlyPlayed`, and favorite toggling. Persists playlists and favorites via Hive. |
| `LyricsProvider` | `ChangeNotifier` | Fetches, caches, and synchronizes lyrics with `CurrentMusicProvider` and `SettingsProvider`. |
| `SettingsProvider` | `ChangeNotifier` | Reads/writes appearance, playback, gesture, and library settings from the `settings` Hive box. |
| `SleepTimerProvider` | `ChangeNotifier` | Countdown timer that stops playback after a configured duration. |
| `UserProvider` | `ChangeNotifier` | User's display name and avatar index, persisted in Hive. |
| `ArtworkProvider` | `ChangeNotifier` | Artwork lookup and caching helper. |
| `WillPopProvider` | — | Holds a nullable `bool Function()?` callback. Lets the miniplayer and tabs arbitrate back-button presses cleanly. |

---

## Miniplayer Architecture

`NowPlaying` is the core physics engine. It tracks raw pointer events and computes several normalized progress values passed down as a `PlayerAnimationData` bundle:

| Value | Range | Meaning |
|---|---|---|
| `bounceProgress` | `0.0 → 1.0+` | Player open progress, can exceed 1.0 on over-drag |
| `bounceClampedProgress` | `0.0 → 1.0` | Clamped version used for safe interpolation |
| `queueProgress` | `0.0 → 1.0` | How far the user has dragged past fully open (shows queue) |
| `bottomOffset` | px | Vertical translation for the artwork bounce effect |

Each child widget (`TrackImage`, `TrackInfo`, `PlayerControls`, `QueueView`) receives this bundle and independently computes its own layout, opacity, and transform — no `setState` cascade.

---

## State Flow

```
main.dart
  ├── AppInitializer.initialize()       → bootstraps Hive & AudioService
  └── AppProviders (MultiProvider)
        ├── SettingsProvider            → reads Hive on init
        ├── CurrentMusicProvider        → registered as AudioService handler
        ├── LyricsProvider              → syncs with Settings & CurrentMusic
        ├── MusicProvider               → scans MediaStore on launch & pull-to-refresh
        ├── UserProvider
        ├── SleepTimerProvider
        ├── ArtworkProvider
        └── WillPopProvider
              └── NixApp (MaterialApp + DynamicColorBuilder + MaterialUiCompatibilityBridge)
                    └── NavigationScreen / OnboardingPage
                          ├── Adaptive navigation (NavigationBar portrait / NavigationRail landscape)
                          └── NowPlaying (stacked above everything)
                                ├── registers snapToMini() into WillPopProvider
                                ├── PlayerControls   (consumes CurrentMusicProvider)
                                ├── TrackImage       (consumes CurrentMusicProvider)
                                ├── TrackInfo        (consumes CurrentMusicProvider)
                                ├── LyricsSection    (consumes LyricsProvider)
                                ├── QueueView        (consumes CurrentMusicProvider)
                                └── TopBar
```
