<p align="center">
  <img src="assets/nix_icon/icon.svg" width="120" alt="Nix Icon" />
</p>

<h1 align="center">nix</h1>

<p align="center">A fast, minimal music player for Android built with Flutter.</p>

## Features

- **Native media scanning** via `on_audio_query` — reads directly from MediaStore, no filesystem parsing
- **High-quality artwork** — `QueryArtworkWidget` with resolution-matched requests and `FilterQuality.high` across all surfaces
- **Gesture-driven player** — physics-based miniplayer with velocity tracking, parallax artwork, and snap animations
- **Synced lyrics** — LRCLIB fetching, offline caching, and animated synced lyric views
- **Dynamic color** — Material You theming from album art via `dynamic_color`
- **Audio service** — background playback, media session, and notification controls via `audio_service` + `just_audio`
- **Sleep timer** — configurable auto-stop with fade-out
- **Playlists** — create, edit, and reorder user playlists persisted with Hive
- **Favorites** — one-tap heart toggle, persisted across sessions
- **Queue** — play next / add to queue with icon-only swipe actions
- **Sort & filter** — per-page sorting for songs, albums, artists, and playlists
- **Search** — real-time search across songs, albums, and artists
- **Responsive layout** — adaptive portrait (`NavigationBar`) and landscape (`NavigationRail`) shell with unified scrollable detail screens
- **In-app updates** — GitHub Actions release checking, SHA-256 verification, and ABI-aware APK downloads
- **Onboarding** — first-launch permission flow
- **Settings** — appearance (theme seed, AMOLED, CD artwork), playback (skip silence, speed, lyrics), gestures, library, and about

## Tech Stack

| Layer | Technology |
|---|---|
| Framework | Flutter 3.x (Dart 3) |
| Design system | `nix_design`, `material_ui`, `motor` |
| State management | `provider` |
| Audio engine | `just_audio` + `audio_service` |
| Media query | `on_audio_query_forked` |
| Persistence | `hive` + `hive_flutter` |
| Theming | `dynamic_color` (Material You) |
| Updates & integrity | `http`, `package_info_plus`, `crypto`, `url_launcher` |
| UI extras | `expressive_refresh`, `loading_indicator_m3e`, `m3e_buttons`, `m3e_dropdown_menu`, `m3e_floating_toolbar`, `output_route_selector`, `amicons`, `flutter_remix` |

## Getting Started

`nix` expects the sibling [`nix_design`](https://github.com/BawiCeu16/nix_design) package at `../packages/nix_design` (matching `.github/workflows/ci.yml`):

```bash
git clone https://github.com/BawiCeu16/nix_design.git ../packages/nix_design
flutter pub get
flutter run
```

> Requires Android device or emulator with API 21+. Storage / media permission is requested on first launch via the onboarding flow.

## Verification

```bash
dart analyze lib/ test/
flutter test -j 1 test/widgets/ test/widget_test.dart
```

## Project Layout

See [`STRUCTURE.md`](STRUCTURE.md) for the full directory breakdown and architecture notes.
