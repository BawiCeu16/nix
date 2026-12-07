# Compatibility & Test Explorer Report — Milestone 4 R2

**Agent**: `explorer_m4_r2_3` (Milestone 4 R2 Compatibility & Test Explorer)  
**Date**: 2026-11-08T17:48:00Z  
**Parent Agent**: `5f78fc2a-5d67-4b00-9eca-3398213fa40e`  
**Milestone**: `M4_Dialogs_Secondary` (Dialogs, Onboarding & Secondary UI Hardening)  
**Target Files**: 
- `lib/ui/widgets/dialogs/nix_dialog.dart`
- `lib/ui/screens/onboarding_page.dart`
- `lib/ui/widgets/common/nix_snackbar.dart`
- `lib/ui/miniplayer/widgets/lyrics_section.dart`
- `lib/ui/screens/settings/appearance_settings_page.dart`
- `lib/ui/screens/settings/library_settings_page.dart`

---

## 1. Observation

### 1.1 Direct Reproduction of `TC-CORNER-KEYBOARD-07`
Executed `flutter test test/e2e/tier2_boundary_corner_test.dart --plain-name "TC-CORNER-KEYBOARD-07"`:
```
00:00 +0: Area 2: Software Keyboard Insets in Landscape TC-CORNER-KEYBOARD-07: Extreme keyboard squeeze (280px insets on 960x320)
══╡ EXCEPTION CAUGHT BY FLUTTER TEST FRAMEWORK ╞════════════════════════════════════════════════════
The following TestFailure was thrown running a test:
Expected: null
  Actual: FlutterError:<A RenderFlex overflowed by 48 pixels on the bottom.>
Expected no layout exception, but encountered: A RenderFlex overflowed by 48 pixels on the bottom.

When the exception was thrown, this was the stack:
#4      E2ETesterExtensions.expectNoOverflow (file:///home/edwardbawiceu/development/flutter/projects/nix/test/e2e/e2e_test_harness.dart:649:5)
#5      main.<anonymous closure>.<anonymous closure> (file:///home/edwardbawiceu/development/flutter/projects/nix/test/e2e/tier2_boundary_corner_test.dart:245:14)
...
This was caught by the test expectation on the following line:
  file:///home/edwardbawiceu/development/flutter/projects/nix/test/e2e/e2e_test_harness.dart line 649
The test description was:
  TC-CORNER-KEYBOARD-07: Extreme keyboard squeeze (280px insets on 960x320)
════════════════════════════════════════════════════════════════════════════════════════════════════
00:01 +0 -1: Area 2: Software Keyboard Insets in Landscape TC-CORNER-KEYBOARD-07: Extreme keyboard squeeze (280px insets on 960x320) [E]
```

### 1.2 Authored Challenger Stress Test Suite Findings
Challenger 1 authored `test/widgets/challenger_m4_dialog_stress_test.dart` (23 test cases).
Out of 23 test cases, 7 failed identically with bottom `RenderFlex` overflows:
1. `PlaylistActionDialog on 640x360 with 280px keyboard`: `RenderFlex overflowed by 8.0 pixels on the bottom.`
2. `PlaylistActionDialog on 960x320 with 260px keyboard`: `RenderFlex overflowed by 28 pixels on the bottom.`
3. `PlaylistActionDialog on 960x320 with 280px keyboard`: `RenderFlex overflowed by 48 pixels on the bottom.`
4. `TrackInfoDialog on 960x320 with 220px keyboard`: `RenderFlex overflowed by 8.0 pixels on the bottom.`
5. `Manual Lyrics Search on 640x360 with 280px keyboard`: `RenderFlex overflowed by 8.0 pixels on the bottom.`
6. `Manual Lyrics Search on 960x320 with 260px keyboard`: `RenderFlex overflowed by 28 pixels on the bottom.`
7. `Manual Lyrics Search on 960x320 with 280px keyboard`: `RenderFlex overflowed by 48 pixels on the bottom.`

### 1.3 Target Code Inspection

#### A. `lib/ui/widgets/dialogs/nix_dialog.dart` (lines 68–174)
```dart
    final mediaQuery = MediaQuery.of(context);
    final isLandscape =
        mediaQuery.size.width > mediaQuery.size.height ||
        mediaQuery.size.height < 500;
    final double artSize = isLandscape ? 48 : 68;
    final double maxDialogHeight =
        (mediaQuery.size.height * 0.85).clamp(240.0, 700.0);
    ...
    return PopScope(
      child: SafeArea(
        child: AnimatedPadding(
          padding: mediaQuery.viewInsets,
          duration: NixDurations.short,
          curve: NixCurves.expressiveDecelerated,
          child: Center(
            child: RepaintBoundary(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                constraints: BoxConstraints(
                  maxWidth: 400,
                  maxHeight: maxDialogHeight,
                ),
                child: Material(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(28),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (title != null) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                          child: Row(
                            children: [
                              if (trackId != null) ...[
                                SizedBox(width: artSize, height: artSize, child: NixArtwork(...)),
                                const SizedBox(width: 16),
                              ],
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: titleAlignment,
                                  children: [
                                    Text(title!, style: textTheme.titleLarge?.copyWith(...)),
                                    if (subtitle != null) Text(subtitle!, style: textTheme.bodyMedium?.copyWith(...)),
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
        ),
      ),
    );
```

#### B. `lib/ui/screens/onboarding_page.dart` (lines 41–84, 186–412)
- Root layout is `Scaffold` -> `SafeArea` -> `Column` containing a 4px page indicator (`Padding(vertical: 16, height: 4) = 36px` total vertical space) and `Expanded(child: PageView(...))`.
- Each of the 4 pages (`_buildWelcomePage`, `_buildPrivacyPage`, `_buildPermissionsPage`, `_buildUsernamePage`) uses `SingleChildScrollView(physics: const BouncingScrollPhysics(), padding: const EdgeInsets.symmetric(...), child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: ...), child: Column(...)))`.
- In `_buildUsernamePage`, the single `TextField` for username is wrapped inside the `SingleChildScrollView`.
- `TC-CORNER-KEYBOARD-06` (`OnboardingPage username step with 220px keyboard on 640x360`) and `TC-CORNER-DIALOG-05` (`4-step wizard at 640x360 and 960x320`) both pass cleanly with 0 overflow errors.

#### C. `lib/ui/widgets/common/nix_snackbar.dart` (lines 228–282)
- Rendered as an overlay `Positioned` widget inside a `Stack`.
- Bottom offset uses `mediaQuery.padding.bottom + (showMiniPlayer ? (isLandscape ? 84 : 100) : 32)`.
- Content is constrained to `maxWidth: 480`. Message text uses `Flexible(child: Text(..., maxLines: 3, overflow: TextOverflow.ellipsis))` inside a `Row`.
- `TC-CORNER-INSET-06` (64px leading cutout), `TC-CORNER-DIALOG-04` (overlay with miniplayer at 844x390), and `E2E-T3-05` (landscape search input + snackbar under 220px keyboard) all pass cleanly.

#### D. `lib/ui/widgets/dropdown/m3e_dropdown_menu.dart` / Usage in Settings Pages
- `AppearanceSettingsPage` and `LibrarySettingsPage` invoke `M3EDropdownMenu` (from `package:m3e_dropdown_menu`).
- `dropdownStyle` defines `maxHeight: dropdownMaxHeight` where `dropdownMaxHeight = (MediaQuery.sizeOf(context).height * 0.42).clamp(160.0, 350.0);` and `expandDirection: dd.ExpandDirection.auto`.
- `TC-CORNER-DIALOG-03` passes with 0 overflow errors. Settings pages contain no text inputs and are unaffected by keyboard insets.

#### E. `lib/ui/miniplayer/widgets/lyrics_section.dart` (lines 234–245)
- In `_showSearchResultsDialog`:
  `final double listMaxHeight = (MediaQuery.sizeOf(context).height * 0.45).clamp(160.0, 350.0);`
- Rigid lower clamp bound of `160.0` does not subtract `mediaQuery.viewInsets.bottom`.

---

## 2. Logic Chain

### 2.1 Mathematical Proof of the 48px Bottom RenderFlex Overflow
1. **Viewport & Keyboard Inset Deduction**:
   In `TC-CORNER-KEYBOARD-07`, screen size is `Size(960, 320)` (`E2EResolutions.ultraShort`), and software keyboard insets are `bottom: 280.0` (`InsetProfiles.keyboardExtreme`).
   `AnimatedPadding(padding: mediaQuery.viewInsets)` reduces available vertical space for the dialog to:
   $$\text{Available Height} = 320.0 - 280.0 = 40.0\text{ px}$$

2. **Container Margin Consumption**:
   `Container` applies `margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 16)`.
   Vertical margin consumes:
   $$\text{Margin Height} = 16.0\text{ (top)} + 16.0\text{ (bottom)} = 32.0\text{ px}$$
   The remaining height constraint passed to `Material` and the root `Column` is:
   $$\text{Remaining Column Height} = 40.0 - 32.0 = 8.0\text{ px}$$

3. **Inflexible Non-Scrollable Header Row**:
   Inside `Column(mainAxisSize: MainAxisSize.min)`, the header row (`if (title != null) ...`) is placed outside the `SingleChildScrollView` as an inflexible sibling:
   - Header top padding: 16.0 px
   - Header bottom padding: 12.0 px
   - Title text line height (`textTheme.titleLarge` font size 22, height ~1.27): 28.0 px
   - Intrinsic height of header = $16.0 + 12.0 + 28.0 = 56.0\text{ px}$ (or $76.0\text{ px}$ when artwork is present)

4. **Exact Overflow Value**:
   Because the header is a fixed child, `Column` allocates 56.0 px to the header before any space is given to `Flexible`:
   $$\text{Overflow} = 56.0\text{ px} - 8.0\text{ px} = \mathbf{48.0\text{ px}}$$
   This matches the exact error reported by Flutter Test:
   `A RenderFlex overflowed by 48 pixels on the bottom.`

5. **Identical Root Cause Across All 7 Challenger Failures**:
   - `640x360 with 280px keyboard`: Available height $= (360 - 280) - 32 = 48.0$ px. Overflow $= 56 - 48 = \mathbf{8.0\text{ px}}$.
   - `960x320 with 260px keyboard`: Available height $= (320 - 260) - 32 = 28.0$ px. Overflow $= 56 - 28 = \mathbf{28.0\text{ px}}$.
   - `960x320 with 280px keyboard`: Available height $= (320 - 280) - 32 = 8.0$ px. Overflow $= 56 - 8 = \mathbf{48.0\text{ px}}$.
   - `TrackInfoDialog with 220px keyboard`: Available height $= (320 - 220) - 32 = 68.0$ px. Header with artwork is $76.0$ px. Overflow $= 76 - 68 = \mathbf{8.0\text{ px}}$.

6. **The Single Choke Point Architectural Vulnerability**:
   A codebase search across `lib/` reveals that `lib/ui/widgets/dialogs/nix_dialog.dart:32` is the **only** place where `showGeneralDialog` is invoked. Every single dialog in the Nix application (`PlaylistActionDialog`, `TrackInfoDialog`, `SleepTimerDialog`, `PlaybackSpeedDialog`, `SkipSilenceDialog`, `Manual Lyrics Search`, `Lyrics Results`) routes through `NixDialog`.
   Therefore, fixing `NixDialog` resolves all dialog layout failures across the entire application simultaneously.

### 2.2 Analysis of Secondary UI Components

1. **`OnboardingPage`**:
   - Every page wraps its content in `SingleChildScrollView`.
   - On step 4 (username entry), the `TextField` scrolls cleanly within `SingleChildScrollView`.
   - The only rigid element is the 36px page indicator row at the top.
   - On 960x320 with 280px keyboard, available height is 40px, giving 36px to indicator and 4px to `PageView`, without overflow.
   - Defensive hardening: If available height $< 160$ px, reducing page indicator vertical padding from 16px to 4px guarantees extra headroom.

2. **`NixSnackBar`**:
   - Positions relative to `mediaQuery.padding.bottom` (safe area) rather than `viewInsets`.
   - Constrained to `maxWidth: 480` and uses `Text(..., maxLines: 3, overflow: TextOverflow.ellipsis)`.
   - It does not attempt to compress above a 280px keyboard, avoiding any layout jitter or `RenderFlex` conflicts. Zero overflow risk.

3. **`M3EDropdownMenu`**:
   - Constrained to `(height * 0.42).clamp(160, 350)` with `ExpandDirection.auto`.
   - Exists only on settings pages which contain no text inputs; keyboard insets never occur. Zero overflow risk.

4. **`LyricsSection` (`_showSearchResultsDialog`)**:
   - Uses `listMaxHeight = (height * 0.45).clamp(160.0, 350.0)`.
   - The lower clamp bound of 160.0px is safe when `NixDialog` is scroll-wrapped, but calculating against `availableHeight = height - insets` prevents unnecessary scroll-clamping conflicts.

---

## 3. Caveats

1. **Read-Only Scope**: This report is produced under read-only investigation rules. No production files in `lib/` or `test/` have been altered by this explorer.
2. **Real-World Android Extract Mode**: On physical low-height Android devices, the software keyboard often opens in full-screen "extract mode" rather than as an in-place overlay. However, Flutter test runners simulate overlay insets (`viewInsets.bottom: 280.0`), and the layout engine must handle both seamlessly.
3. **`T1-ONB-05` Test Behavior**: Reviewer 1 observed that `T1-ONB-05` may take time to settle on route transition (`pushReplacement(NavigationScreen)`). This is related to route transition timing rather than layout overflow.

---

## 4. Conclusion & Recommended Remediation

### Final Assessment
The failure of `TC-CORNER-KEYBOARD-07` and the 7 Challenger stress tests is caused by an architectural flaw in `lib/ui/widgets/dialogs/nix_dialog.dart`:
1. Placing the non-flexible, unscrollable title header row outside the `SingleChildScrollView`.
2. Applying rigid `vertical: 16` container margins without deducting `mediaQuery.viewInsets.bottom`.
3. Calculating `maxDialogHeight` with a hard floor of `clamp(240.0, 700.0)` ignoring active keyboard insets.

### Concrete Remediation Plan for `worker_m4_r2`

#### Change 1: Fully Scroll-Wrapped `NixDialog` with Dynamic Margins
File: `lib/ui/widgets/dialogs/nix_dialog.dart`

Replace the `build` method (around lines 65–175) with the following structure:
```dart
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final mediaQuery = MediaQuery.of(context);
    final isLandscape =
        mediaQuery.size.width > mediaQuery.size.height ||
        mediaQuery.size.height < 500;
    
    // Inset-aware height computation
    final double keyboardInset = mediaQuery.viewInsets.bottom;
    final bool isKeyboardActive = keyboardInset > 0;
    final double availableHeight =
        (mediaQuery.size.height - keyboardInset).clamp(0.0, double.infinity);
    final bool isExtremelyConstrained =
        isLandscape && (availableHeight < 200 || keyboardInset > 200);

    // Responsive margins and sizing
    final double verticalMargin = isExtremelyConstrained
        ? 4.0
        : (isLandscape && isKeyboardActive ? 8.0 : 16.0);
    final double horizontalMargin = isLandscape ? 16.0 : 24.0;
    final double artSize = isLandscape ? (isExtremelyConstrained ? 36.0 : 48.0) : 68.0;
    final double maxDialogHeight =
        (availableHeight * 0.92).clamp(0.0, 700.0);

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
      },
      child: SafeArea(
        child: AnimatedPadding(
          padding: mediaQuery.viewInsets,
          duration: NixDurations.short,
          curve: NixCurves.expressiveDecelerated,
          child: Center(
            child: RepaintBoundary(
              child: Container(
                margin: EdgeInsets.symmetric(
                  horizontal: horizontalMargin,
                  vertical: verticalMargin,
                ),
                constraints: BoxConstraints(
                  maxWidth: 400,
                  maxHeight: maxDialogHeight,
                ),
                child: Material(
                  color: colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(isExtremelyConstrained ? 16 : 28),
                  clipBehavior: Clip.antiAlias,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      isExtremelyConstrained ? 8 : 16,
                      16,
                      isExtremelyConstrained ? 8 : 12,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (title != null) ...[
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: isExtremelyConstrained ? 8 : 12,
                            ),
                            child: Row(
                              children: [
                                if (trackId != null) ...[
                                  SizedBox(
                                    width: artSize,
                                    height: artSize,
                                    child: NixArtwork(
                                      id: trackId!,
                                      type: ArtworkType.AUDIO,
                                      borderRadius: BorderRadius.circular(
                                        isLandscape ? 10 : 16,
                                      ),
                                      width: artSize,
                                      height: artSize,
                                      quality: NixArtworkQuality.medium,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: titleAlignment,
                                    children: [
                                      Text(
                                        title!,
                                        textAlign:
                                            titleAlignment == CrossAxisAlignment.center
                                                ? TextAlign.center
                                                : TextAlign.start,
                                        style: (isExtremelyConstrained
                                                ? textTheme.titleMedium
                                                : textTheme.titleLarge)
                                            ?.copyWith(
                                          fontWeight: FontWeight.w500,
                                          color: colorScheme.onSurface,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (subtitle != null)
                                        Text(
                                          subtitle!,
                                          textAlign:
                                              titleAlignment == CrossAxisAlignment.center
                                                  ? TextAlign.center
                                                  : TextAlign.start,
                                          style: (isExtremelyConstrained
                                                  ? textTheme.bodySmall
                                                  : textTheme.bodyMedium)
                                              ?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        ...children,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
```

#### Change 2: Inset-Aware Dynamic Clamping in `LyricsSection`
File: `lib/ui/miniplayer/widgets/lyrics_section.dart` (lines 234–236)
```dart
    final double keyboardInset = MediaQuery.viewInsetsOf(context).bottom;
    final double availableHeight =
        (MediaQuery.sizeOf(context).height - keyboardInset).clamp(0.0, double.infinity);
    final double listMaxHeight =
        (availableHeight * 0.45).clamp(100.0, 350.0);
```

#### Change 3: Defensive Page Indicator Padding in `OnboardingPage`
File: `lib/ui/screens/onboarding_page.dart` (lines 46–49)
```dart
    final mediaQuery = MediaQuery.of(context);
    final bool isCompactHeight =
        mediaQuery.size.height < 450 ||
        (mediaQuery.size.height - mediaQuery.viewInsets.bottom) < 220;
    final double indicatorVerticalPadding = isCompactHeight ? 6.0 : 16.0;
```
Use `indicatorVerticalPadding` in `padding: EdgeInsets.symmetric(horizontal: 24, vertical: indicatorVerticalPadding)`.

---

## 5. Verification Method & Acceptance Criteria

### 5.1 Remediation Worker Verification Command Suite
The remediation Worker must execute and pass the following sequential test suite without a single failure:

#### Phase 1: Isolated Failure Verification
```bash
# Verify TC-CORNER-KEYBOARD-07 passes cleanly
flutter test test/e2e/tier2_boundary_corner_test.dart --plain-name "TC-CORNER-KEYBOARD-07"
```

#### Phase 2: Full Area 2 Keyboard Suite
```bash
# Verify all 7 keyboard tests pass
flutter test test/e2e/tier2_boundary_corner_test.dart --plain-name "Area 2: Software Keyboard Insets in Landscape"
```

#### Phase 3: Challenger Adversarial Stress Suite
```bash
# Verify all 23 extreme inset stress tests pass with 0 overflows
flutter test test/widgets/challenger_m4_dialog_stress_test.dart
```

#### Phase 4: Full Multi-Tier Regression Suite
```bash
# Full Tier 2 boundary and corner suite (all 38 tests)
flutter test test/e2e/tier2_boundary_corner_test.dart

# Dialog & Onboarding feature tests (Tier 1)
flutter test test/e2e/tier1_feature_coverage_test.dart --plain-name "Feature 11"
flutter test test/e2e/tier1_feature_coverage_test.dart --plain-name "Feature 12"

# Cross-feature and base widget tests
flutter test test/e2e/tier3_cross_feature_test.dart
flutter test test/widget_test.dart test/widgets/
```

#### Phase 5: Static Analysis Gate
```bash
# Must produce "No issues found!"
flutter analyze
```

### 5.2 Acceptance Criteria
| # | Criterion | Verification Target | Pass Condition |
|---|-----------|---------------------|----------------|
| **AC-1** | `TC-CORNER-KEYBOARD-07` Overflow Resolved | `tier2_boundary_corner_test.dart:232` | 0 `RenderFlex` exceptions at 960x320 with 280px keyboard |
| **AC-2** | Full Area 2 Suite | `tier2_boundary_corner_test.dart` (Area 2) | 7/7 tests pass |
| **AC-3** | Challenger Stress Suite | `challenger_m4_dialog_stress_test.dart` | 23/23 tests pass, all dialog buttons & fields accessible |
| **AC-4** | Tier 2 Regression Suite | `tier2_boundary_corner_test.dart` | 38/38 tests pass |
| **AC-5** | Zero Static Analysis Regressions | `flutter analyze` | 0 errors, 0 warnings repo-wide |
| **AC-6** | Secondary UI Integrity | `OnboardingPage`, `NixSnackBar`, `M3EDropdownMenu` | No overflows, no regressions across all tests |

### 5.3 Invalidation Condition
This analysis and report shall be invalidated if any of the above acceptance criteria fail after applying the proposed remediation to `lib/ui/widgets/dialogs/nix_dialog.dart`, `lib/ui/miniplayer/widgets/lyrics_section.dart`, and `lib/ui/screens/onboarding_page.dart`.
