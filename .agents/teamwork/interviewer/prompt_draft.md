Prepare the Nix music application for smooth, responsive landscape orientation across all screens and components as a production feature.

Working directory: /home/edwardbawiceu/development/flutter/projects/nix
Integrity mode: development

## Requirements

### R1. Responsive Landscape Layouts Across Application
Adapt the application to support landscape orientation across the entire app (all main screens, navigation, now playing / miniplayer, dialogs) using adaptive layouts where appropriate, such as a side navigation rail and split or two-column views for lists and player views.

### R2. Smooth Orientation Transitions and Layout Scaling
Ensure smooth, responsive transitions when switching orientations, avoiding layout jank, stutter, or RenderFlex overflow errors across different screen dimensions in landscape mode.

### R3. Preservation of Miniplayer and NowPlaying Core Foundation
Do not break or destroy the functionality, animations, physics, gestures, or structure of the Miniplayer and NowPlaying components. Any landscape adaptation to NowPlaying or Miniplayer must preserve their existing gesture handling, sheet physics, playback controls, and animation behavior.

## Acceptance Criteria

### Layout and Responsiveness
- [ ] All main screens (NavigationScreen, Home/Main, Library/Music screens, Settings, and Dialogs) render without RenderFlex overflow errors in landscape orientation.
- [ ] Navigation adapts appropriately in landscape orientation (e.g. side navigation rail) while maintaining access to all destinations.
- [ ] Orientation switching between portrait and landscape occurs smoothly without crashes or broken state.

### Miniplayer and NowPlaying Integrity
- [ ] Miniplayer and NowPlaying retain full functionality, gestures, sheet expansion/collapse physics, animations, and playback controls in both portrait and landscape orientations.
- [ ] Existing gesture recognizers, spring/motion physics, and controller callbacks in the Miniplayer and NowPlaying modules remain intact and functional.

### Quality and Verification
- [ ] `flutter analyze` passes with zero errors or warnings introduced by landscape changes.
- [ ] Automated Flutter widget tests are added to verify landscape orientation rendering and ensure no overflow errors occur across screens.
- [ ] A manual verification guide is provided outlining the steps and scenarios to verify landscape layouts and Miniplayer/NowPlaying gestures on device or emulator.
