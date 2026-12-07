# Dead Ends Registry — Project Orchestrator

| Milestone / Iteration | Approach Tried | Why It Failed | Files Touched |
|-----------------------|----------------|---------------|---------------|
| M3 / Iteration 1 | Wrapping entire `PlaylistViewPage` in outer `NestedScrollView` | Caused double `NestedScrollView` and `SliverAppBar` in portrait, and `StackOverflowError` on 599px->600px resize | `lib/ui/screens/music/playlist_view_page.dart` |
| M4 / Iteration 1 | Rigid 16px container vertical margins and header row placed outside `SingleChildScrollView` in `NixDialog` without keyboard inset deduction | On 960x320 with 280px keyboard inset (`TC-CORNER-KEYBOARD-07`), available height is 40px - 32px margin = 8px. The 56px header caused a 48px bottom `RenderFlex` overflow. | `lib/ui/widgets/dialogs/nix_dialog.dart` |
