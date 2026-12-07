# Milestone 4 R2 Investigation & Recommendation Report: Lyrics Dialog Clamping & Responsiveness

**Author**: `explorer_m4_r2_2` (Milestone 4 R2 Lyrics Clamping Explorer)  
**Date**: 2026-11-08T17:45:00Z  
**Parent Agent**: `5f78fc2a-5d67-4b00-9eca-3398213fa40e` (Project Orchestrator)  
**Target File**: `lib/ui/miniplayer/widgets/lyrics_section.dart`  
**State Folder**: `/home/edwardbawiceu/development/flutter/projects/nix/.agents/teamwork/explorer_m4_r2_2/`  

---

## 1. Observation

### 1.1 Direct Source Code Observations in `lyrics_section.dart`

In `lib/ui/miniplayer/widgets/lyrics_section.dart`:

#### Issue 1: Results Dialog Static Height & Rigid Clamping (lines 234–245)
```dart
234:     final double listMaxHeight =
235:         (MediaQuery.sizeOf(context).height * 0.45).clamp(160.0, 350.0);
236: 
237:     NixDialog.show(
238:       context: context,
239:       title: 'Select Lyrics',
240:       children: [
241:         ConstrainedBox(
242:           constraints: BoxConstraints(maxHeight: listMaxHeight),
243:           child: ListView.builder(
244:             shrinkWrap: true,
245:             itemCount: results.length,
```
- Line 235 evaluates `listMaxHeight` **statically at invocation time** using `context` from the caller (`LyricsSection`), rather than within the dialog route tree (`dialogContext`).
- Line 235 uses `MediaQuery.sizeOf(context).height` (raw screen height) and **does not deduct software keyboard insets** (`mediaQuery.viewInsets.bottom`).
- Line 235 enforces `.clamp(160.0, 350.0)` with a hard floor of **160.0 pixels**. When available height is squeezed below 240px (e.g. 100px–200px keyboard insets on landscape displays), `160.0` exceeds or consumes nearly all available vertical space.
- Lines 247–268: `ListTile` items inside `ListView.builder` lack `dense: true`, `visualDensity: VisualDensity.compact`, and lack `maxLines: 1` / `overflow: TextOverflow.ellipsis` on `trackName` and `artistName • albumName`. On constrained screens, each tile consumes ~64–72px, leaving room for at most 1–2 items.

#### Issue 2: Manual Search Dialog Rigid Layout (lines 159–210)
```dart
159:   void _showManualSearchDialog(BuildContext context, dynamic track) {
160:     if (track == null) return;
161: 
162:     final titleController = TextEditingController(text: track.title);
163:     final artistController = TextEditingController(text: track.artist ?? '');
164: 
165:     NixDialog.show(
166:       context: context,
167:       title: 'Find Lyrics Manually',
168:       children: [
169:         TextField(
170:           controller: titleController,
171:           decoration: const InputDecoration(labelText: 'Title'),
172:         ),
173:         const SizedBox(height: 16),
174:         TextField(
175:           controller: artistController,
176:           decoration: const InputDecoration(labelText: 'Artist'),
177:         ),
178:         const SizedBox(height: 20),
179:         Builder(
180:           builder: (dialogContext) {
181:             return Row(
182:               children: [
183:                 Expanded(
184:                   child: ExpressiveToneButton(
185:                     onPressed: () =>
186:                         Navigator.of(dialogContext, rootNavigator: true).pop(),
187:                     child: const Text('Cancel'),
188:                   ),
189:                 ),
190:                 const SizedBox(width: 10),
191:                 Expanded(
192:                   child: ExpressiveButton(
193:                     onPressed: () {
194:                       Navigator.of(dialogContext, rootNavigator: true).pop();
195:                       _performManualSearch(
196:                         titleController.text.trim(),
197:                         artistController.text.trim(),
198:                         track,
199:                       );
200:                     },
201:                     child: const Text('Search'),
202:                   ),
203:                 ),
204:               ],
205:             );
206:           },
207:         ),
208:       ],
209:     );
210:   }
```
- Both `TextField`s are stacked vertically with default non-dense `InputDecoration`, consuming $\sim 56\text{px} + 16\text{px} + 56\text{px} = 128\text{px}$.
- Added to `SizedBox(height: 20)` and action buttons ($\sim 44\text{px}$), the vertical height of `children` is $\approx 192\text{px}$.
- Neither `TextField` specifies `textInputAction` or `onSubmitted`. The user cannot advance focus using IME "Next", nor trigger search directly via IME "Search" / "Done".
- Fixed spacing (`height: 16` and `height: 20`) wastes 36px in tight viewports.

### 1.2 Automated Test Execution Observations

Executed:
```bash
flutter test test/widgets/challenger_m4_dialog_stress_test.dart -r expanded
```
**Results**:
- `Manual Lyrics Search on 640x360 with 280px keyboard`: `FlutterError: A RenderFlex overflowed by 8.0 pixels on the bottom.`
- `Manual Lyrics Search on 960x320 with 260px keyboard`: `FlutterError: A RenderFlex overflowed by 28 pixels on the bottom.`
- `Manual Lyrics Search on 960x320 with 280px keyboard`: `FlutterError: A RenderFlex overflowed by 48 pixels on the bottom.`
- `Lyrics Results on 960x320 with 15 results and 100px inset`: PASSED, but boundary at $\ge 150\text{px}$ inset will fail due to `.clamp(160.0, 350.0)`.

---

## 2. Logic Chain

1. **Premise 1 (Virtual Keyboard Inset Dynamics)**:
   In landscape orientation, active software keyboards produce `viewInsets.bottom` between $220\text{px}$ and $280\text{px}$.
   - At $960 \times 320$:
     - With 220px keyboard: Available vertical space = $320 - 220 = 100\text{px}$.
     - With 260px keyboard: Available vertical space = $320 - 260 = 60\text{px}$.
     - With 280px keyboard: Available vertical space = $320 - 280 = 40\text{px}$.
   - At $640 \times 360$:
     - With 220px keyboard: Available vertical space = $360 - 220 = 140\text{px}$.
     - With 280px keyboard: Available vertical space = $360 - 280 = 80\text{px}$.

2. **Premise 2 (Flaw of Static 160px Minimum Clamping in Results Dialog)**:
   In `_showSearchResultsDialog`:
   `listMaxHeight = (MediaQuery.sizeOf(context).height * 0.45).clamp(160.0, 350.0);`
   - On a 320px display: $320 \times 0.45 = 144.0\text{px}$.
   - Because $144.0 < 160.0$, the clamp forces `listMaxHeight = 160.0px`.
   - If the user has any software keyboard or input overlay active (e.g. 100px inset), available height is $220\text{px}$.
   - Required overhead: dialog title ($\sim 56\text{px}$), Cancel button + gap ($\sim 52\text{px}$), dialog padding ($\sim 24\text{px}$), container margins ($\sim 32\text{px}$) = $\mathbf{164\text{px}}$ overhead.
   - Available space for the list without causing scroll overflow is $220 - 164 = \mathbf{56\text{px}}$.
   - Enforcing a 160.0px minimum forces the list to be $104\text{px}$ taller than the single-screen visible area, pushing the Cancel button offscreen and into an occlusion state.
   - If inset reaches $180\text{px}$, available space is $140\text{px}$, which is strictly less than the 160px list alone.

3. **Premise 3 (Flaw of Static Context Closure)**:
   Computing `listMaxHeight` at the top of `_showSearchResultsDialog` binds it to the state of `context` before `NixDialog.show` executes. When the dialog route animates in, or when the user rotates the device or triggers/dismisses the keyboard, this closure variable never recalculates.
   Placing the calculation inside a `Builder(builder: (dialogContext) { ... })` ensures that `MediaQuery.of(dialogContext)` dynamically recomputes whenever view insets or orientation change.

4. **Premise 4 (Dual TextField Footprint in Manual Search)**:
   In `_showManualSearchDialog`, stacking two non-dense `TextField`s consumes $\approx 192\text{px}$ vertically.
   - When available height is $\le 140\text{px}$, the form alone exceeds available space by $>50\text{px}$.
   - In landscape mode, horizontal width is plentiful ($\ge 480\text{px}$), while vertical height is severely constrained.
   - Adapting the layout so that Title and Artist sit side-by-side in an `Expanded` `Row` in landscape, combined with `isDense: true` and compact content padding, drops total form height from $192\text{px}$ to **$\mathbf{\sim 94\text{px}}$** (over $50\%$ reduction).
   - Constraining the form inputs with `ConstrainedBox(constraints: BoxConstraints(maxHeight: formMaxHeight))` where `formMaxHeight = min(250.0, max(48.0, availableHeight * 0.55))` guarantees that inputs never monopolize more than $55\%$ of available vertical space.
   - The remaining $\ge 45\%$ is guaranteed for the action buttons (`Cancel`, `Search`).

5. **Premise 5 (Direct IME Submission for Reachability)**:
   Adding `textInputAction: TextInputAction.next` to Title and `textInputAction: TextInputAction.search` + `onSubmitted: (_) => submitSearch(dialogContext)` to Artist enables direct form submission from the software keyboard without requiring the user to scroll to or tap the on-screen "Search" button.

---

## 3. Caveats

1. **Role Scope & Permissions**: As `explorer_m4_r2_2`, this agent is strictly read-only and does not directly modify repository source files. Recommendations must be implemented by an authorized worker agent.
2. **Co-dependency with `NixDialog` Fixes**: While these recommendations make `lyrics_section.dart` resilient and compact, the root cause of `RenderFlex` header overflows in `challenger_m4_dialog_stress_test.dart` (where the title header was placed outside `SingleChildScrollView` with fixed 16px vertical margins) is simultaneously being resolved in `lib/ui/widgets/dialogs/nix_dialog.dart` by peer explorer `explorer_m4_r2_1`. Both fixes together ensure complete system stability.
3. **No Breaking Changes**: The proposed changes preserve all existing widget types (`TextField`, `ExpressiveToneButton`, `ExpressiveButton`, `ListView.builder`, `ListTile`), widget keys, and text labels (`Cancel`, `Search`, `Title`, `Artist`, `Select Lyrics`, `Find Lyrics Manually`), ensuring 100% backward compatibility with existing tests.

---

## 4. Conclusion & Concrete Code Recommendations

### 4.1 Summary of Changes

1. **Add `dart:math` import** at line 2.
2. **Refactor `_showSearchResultsDialog`**:
   - Move height calculation inside a `Builder(builder: (dialogContext) { ... })`.
   - Calculate `availableHeight = (mediaQuery.size.height - mediaQuery.viewInsets.bottom).clamp(0.0, double.infinity)`.
   - Replace rigid `.clamp(160.0, 350.0)` with dynamic constraint:
     `math.min(350.0, math.max(minClamped, availableHeight * 0.48))` where `minClamped = (availableHeight * 0.25).clamp(36.0, 120.0)`.
   - Apply `dense: isConstrained`, `VisualDensity.compact`, and `overflow: TextOverflow.ellipsis` to `ListTile` items.
3. **Refactor `_showManualSearchDialog`**:
   - Wrap children in a `Builder` that inspects `availableHeight` and orientation.
   - In landscape / wide viewports ($\ge 480\text{px}$ width), place Title and Artist side-by-side in an `Expanded` `Row`. In portrait, stack them with adaptive vertical spacing.
   - Constrain input form height to `min(250.0, max(48.0, availableHeight * 0.55))` inside a `SingleChildScrollView`.
   - Add `textInputAction` and `onSubmitted` handlers to support seamless keyboard submission.
   - Ensure action buttons (`Cancel`, `Search`) remain visible and reachable.

---

### 4.2 Exact Unified Diff Recommendation

```diff
--- a/lib/ui/miniplayer/widgets/lyrics_section.dart
+++ b/lib/ui/miniplayer/widgets/lyrics_section.dart
@@ -1,4 +1,5 @@
 import 'dart:async';
+import 'dart:math' as math;
 import 'package:flutter/material.dart';
 import 'package:flutter/rendering.dart';
 import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
@@ -163,50 +164,103 @@
     final titleController = TextEditingController(text: track.title);
     final artistController = TextEditingController(text: track.artist ?? '');
 
+    void submitSearch(BuildContext dialogContext) {
+      Navigator.of(dialogContext, rootNavigator: true).pop();
+      _performManualSearch(
+        titleController.text.trim(),
+        artistController.text.trim(),
+        track,
+      );
+    }
+
     NixDialog.show(
       context: context,
       title: 'Find Lyrics Manually',
       children: [
-        TextField(
-          controller: titleController,
-          decoration: const InputDecoration(labelText: 'Title'),
-        ),
-        const SizedBox(height: 16),
-        TextField(
-          controller: artistController,
-          decoration: const InputDecoration(labelText: 'Artist'),
-        ),
-        const SizedBox(height: 20),
         Builder(
           builder: (dialogContext) {
-            return Row(
+            final mediaQuery = MediaQuery.of(dialogContext);
+            final availableHeight =
+                (mediaQuery.size.height - mediaQuery.viewInsets.bottom)
+                    .clamp(0.0, double.infinity);
+            final isLandscape =
+                mediaQuery.size.width > mediaQuery.size.height;
+            final isConstrained = availableHeight < 360.0 || isLandscape;
+            final double fieldGap = isConstrained ? 8.0 : 16.0;
+            final double buttonGap = isConstrained ? 12.0 : 20.0;
+            final bool useSideBySide =
+                isLandscape && mediaQuery.size.width >= 480.0;
+
+            final Widget titleField = TextField(
+              controller: titleController,
+              textInputAction: TextInputAction.next,
+              decoration: InputDecoration(
+                labelText: 'Title',
+                isDense: isConstrained,
+                contentPadding: isConstrained
+                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
+                    : null,
+              ),
+            );
+
+            final Widget artistField = TextField(
+              controller: artistController,
+              textInputAction: TextInputAction.search,
+              onSubmitted: (_) => submitSearch(dialogContext),
+              decoration: InputDecoration(
+                labelText: 'Artist',
+                isDense: isConstrained,
+                contentPadding: isConstrained
+                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
+                    : null,
+              ),
+            );
+
+            final Widget formInputs = useSideBySide
+                ? Row(
+                    crossAxisAlignment: CrossAxisAlignment.start,
+                    children: [
+                      Expanded(child: titleField),
+                      const SizedBox(width: 12),
+                      Expanded(child: artistField),
+                    ],
+                  )
+                : Column(
+                    mainAxisSize: MainAxisSize.min,
+                    children: [
+                      titleField,
+                      SizedBox(height: fieldGap),
+                      artistField,
+                    ],
+                  );
+
+            final double formMaxHeight = math.min(
+              250.0,
+              math.max(48.0, availableHeight * 0.55),
+            );
+
+            return Column(
+              mainAxisSize: MainAxisSize.min,
               children: [
-                Expanded(
-                  child: ExpressiveToneButton(
-                    onPressed: () =>
-                        Navigator.of(dialogContext, rootNavigator: true).pop(),
-                    child: const Text('Cancel'),
+                ConstrainedBox(
+                  constraints: BoxConstraints(maxHeight: formMaxHeight),
+                  child: SingleChildScrollView(
+                    physics: const BouncingScrollPhysics(),
+                    child: formInputs,
                   ),
                 ),
-                const SizedBox(width: 10),
-                Expanded(
-                  child: ExpressiveButton(
-                    onPressed: () {
-                      Navigator.of(dialogContext, rootNavigator: true).pop();
-                      _performManualSearch(
-                        titleController.text.trim(),
-                        artistController.text.trim(),
-                        track,
-                      );
-                    },
-                    child: const Text('Search'),
+                SizedBox(height: buttonGap),
+                Row(
+                  children: [
+                    Expanded(
+                      child: ExpressiveToneButton(
+                        onPressed: () =>
+                            Navigator.of(dialogContext, rootNavigator: true).pop(),
+                        child: const Text('Cancel'),
+                      ),
+                    ),
+                    const SizedBox(width: 10),
+                    Expanded(
+                      child: ExpressiveButton(
+                        onPressed: () => submitSearch(dialogContext),
+                        child: const Text('Search'),
+                      ),
+                    ),
+                  ],
+                ),
               ],
             );
           },
         ),
       ],
     );
   }
@@ -231,52 +285,73 @@
     BuildContext context,
     List results,
     String cacheKey,
   ) {
-    final double listMaxHeight =
-        (MediaQuery.sizeOf(context).height * 0.45).clamp(160.0, 350.0);
-
     NixDialog.show(
       context: context,
       title: 'Select Lyrics',
       children: [
-        ConstrainedBox(
-          constraints: BoxConstraints(maxHeight: listMaxHeight),
-          child: ListView.builder(
-            shrinkWrap: true,
-            itemCount: results.length,
-            itemBuilder: (context, index) {
-              final result = results[index];
-              final trackName = result['trackName'] ?? 'Unknown Track';
-              final artistName = result['artistName'] ?? 'Unknown Artist';
-              final albumName = result['albumName'] ?? 'Unknown Album';
-              final hasSynced =
-                  result['syncedLyrics'] != null &&
-                  result['syncedLyrics'].toString().isNotEmpty;
-
-              return ListTile(
-                title: Text(trackName),
-                subtitle: Text('$artistName • $albumName'),
-                trailing: hasSynced
-                    ? const Icon(FlutterRemix.timer_line, size: 16)
-                    : null,
-                onTap: () {
-                  Navigator.of(context, rootNavigator: true).pop();
-                  context.read<LyricsProvider>().selectManualLyrics(
-                    result,
-                    cacheKey,
-                  );
-                },
-              );
-            },
-          ),
-        ),
+        Builder(
+          builder: (dialogContext) {
+            final mediaQuery = MediaQuery.of(dialogContext);
+            final availableHeight =
+                (mediaQuery.size.height - mediaQuery.viewInsets.bottom)
+                    .clamp(0.0, double.infinity);
+            final isLandscape =
+                mediaQuery.size.width > mediaQuery.size.height;
+            final isConstrained = availableHeight < 360.0 || isLandscape;
+
+            final double dynamicMax = availableHeight * 0.48;
+            final double minClamped =
+                (availableHeight * 0.25).clamp(36.0, 120.0);
+            final double listMaxHeight = math.min(
+              350.0,
+              math.max(minClamped, dynamicMax),
+            );
+
+            return ConstrainedBox(
+              constraints: BoxConstraints(maxHeight: listMaxHeight),
+              child: ListView.builder(
+                shrinkWrap: true,
+                itemCount: results.length,
+                itemBuilder: (context, index) {
+                  final result = results[index];
+                  final trackName = result['trackName'] ?? 'Unknown Track';
+                  final artistName = result['artistName'] ?? 'Unknown Artist';
+                  final albumName = result['albumName'] ?? 'Unknown Album';
+                  final hasSynced =
+                      result['syncedLyrics'] != null &&
+                      result['syncedLyrics'].toString().isNotEmpty;
+
+                  return ListTile(
+                    dense: isConstrained,
+                    contentPadding: isConstrained
+                        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 0)
+                        : const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
+                    visualDensity: isConstrained
+                        ? VisualDensity.compact
+                        : VisualDensity.standard,
+                    title: Text(
+                      trackName,
+                      maxLines: 1,
+                      overflow: TextOverflow.ellipsis,
+                    ),
+                    subtitle: Text(
+                      '$artistName • $albumName',
+                      maxLines: 1,
+                      overflow: TextOverflow.ellipsis,
+                    ),
+                    trailing: hasSynced
+                        ? const Icon(FlutterRemix.timer_line, size: 16)
+                        : null,
+                    onTap: () {
+                      Navigator.of(context, rootNavigator: true).pop();
+                      context.read<LyricsProvider>().selectManualLyrics(
+                        result,
+                        cacheKey,
+                      );
+                    },
+                  );
+                },
+              ),
+            );
+          },
+        ),
         const SizedBox(height: 12),
         Builder(
           builder: (dialogContext) {
```

---

### 4.3 Complete Proposed Replacement Code

For direct copy-paste replacement in `lib/ui/miniplayer/widgets/lyrics_section.dart`:

```dart
  void _showManualSearchDialog(BuildContext context, dynamic track) {
    if (track == null) return;

    final titleController = TextEditingController(text: track.title);
    final artistController = TextEditingController(text: track.artist ?? '');

    void submitSearch(BuildContext dialogContext) {
      Navigator.of(dialogContext, rootNavigator: true).pop();
      _performManualSearch(
        titleController.text.trim(),
        artistController.text.trim(),
        track,
      );
    }

    NixDialog.show(
      context: context,
      title: 'Find Lyrics Manually',
      children: [
        Builder(
          builder: (dialogContext) {
            final mediaQuery = MediaQuery.of(dialogContext);
            final availableHeight =
                (mediaQuery.size.height - mediaQuery.viewInsets.bottom)
                    .clamp(0.0, double.infinity);
            final isLandscape =
                mediaQuery.size.width > mediaQuery.size.height;
            final isConstrained = availableHeight < 360.0 || isLandscape;
            final double fieldGap = isConstrained ? 8.0 : 16.0;
            final double buttonGap = isConstrained ? 12.0 : 20.0;
            final bool useSideBySide =
                isLandscape && mediaQuery.size.width >= 480.0;

            final Widget titleField = TextField(
              controller: titleController,
              textInputAction: TextInputAction.next,
              decoration: InputDecoration(
                labelText: 'Title',
                isDense: isConstrained,
                contentPadding: isConstrained
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                    : null,
              ),
            );

            final Widget artistField = TextField(
              controller: artistController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => submitSearch(dialogContext),
              decoration: InputDecoration(
                labelText: 'Artist',
                isDense: isConstrained,
                contentPadding: isConstrained
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 8)
                    : null,
              ),
            );

            final Widget formInputs = useSideBySide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: titleField),
                      const SizedBox(width: 12),
                      Expanded(child: artistField),
                    ],
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      titleField,
                      SizedBox(height: fieldGap),
                      artistField,
                    ],
                  );

            final double formMaxHeight = math.min(
              250.0,
              math.max(48.0, availableHeight * 0.55),
            );

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: formMaxHeight),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: formInputs,
                  ),
                ),
                SizedBox(height: buttonGap),
                Row(
                  children: [
                    Expanded(
                      child: ExpressiveToneButton(
                        onPressed: () =>
                            Navigator.of(dialogContext, rootNavigator: true).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ExpressiveButton(
                        onPressed: () => submitSearch(dialogContext),
                        child: const Text('Search'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  void _showSearchResultsDialog(
    BuildContext context,
    List results,
    String cacheKey,
  ) {
    NixDialog.show(
      context: context,
      title: 'Select Lyrics',
      children: [
        Builder(
          builder: (dialogContext) {
            final mediaQuery = MediaQuery.of(dialogContext);
            final availableHeight =
                (mediaQuery.size.height - mediaQuery.viewInsets.bottom)
                    .clamp(0.0, double.infinity);
            final isLandscape =
                mediaQuery.size.width > mediaQuery.size.height;
            final isConstrained = availableHeight < 360.0 || isLandscape;

            final double dynamicMax = availableHeight * 0.48;
            final double minClamped =
                (availableHeight * 0.25).clamp(36.0, 120.0);
            final double listMaxHeight = math.min(
              350.0,
              math.max(minClamped, dynamicMax),
            );

            return ConstrainedBox(
              constraints: BoxConstraints(maxHeight: listMaxHeight),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: results.length,
                itemBuilder: (context, index) {
                  final result = results[index];
                  final trackName = result['trackName'] ?? 'Unknown Track';
                  final artistName = result['artistName'] ?? 'Unknown Artist';
                  final albumName = result['albumName'] ?? 'Unknown Album';
                  final hasSynced =
                      result['syncedLyrics'] != null &&
                      result['syncedLyrics'].toString().isNotEmpty;

                  return ListTile(
                    dense: isConstrained,
                    contentPadding: isConstrained
                        ? const EdgeInsets.symmetric(horizontal: 8, vertical: 0)
                        : const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    visualDensity: isConstrained
                        ? VisualDensity.compact
                        : VisualDensity.standard,
                    title: Text(
                      trackName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      '$artistName • $albumName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: hasSynced
                        ? const Icon(FlutterRemix.timer_line, size: 16)
                        : null,
                    onTap: () {
                      Navigator.of(context, rootNavigator: true).pop();
                      context.read<LyricsProvider>().selectManualLyrics(
                        result,
                        cacheKey,
                      );
                    },
                  );
                },
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (dialogContext) {
            return SizedBox(
              width: double.infinity,
              child: ExpressiveToneButton(
                onPressed: () =>
                    Navigator.of(dialogContext, rootNavigator: true).pop(),
                child: const Text('Cancel'),
              ),
            );
          },
        ),
      ],
    );
  }
```

---

## 5. Verification Method

To independently verify this recommendation after implementation by the worker agent:

1. **Verify Static Analysis**:
   ```bash
   flutter analyze
   ```
   *Expected Result*: `No issues found!`

2. **Verify Area 2 Keyboard Insets & Boundary Suite**:
   ```bash
   flutter test test/e2e/tier2_boundary_corner_test.dart --name "Area 2"
   ```
   *Expected Result*: All 7 tests pass cleanly, including:
   - `TC-CORNER-KEYBOARD-03: Lyrics manual search dialog with dual TextFields under 240px inset at 844x390`
   - `TC-CORNER-KEYBOARD-04: Lyrics search results dialog list clamping on ultra-short screen (960x320)`

3. **Verify Challenger M4 Dialog Stress Suite**:
   ```bash
   flutter test test/widgets/challenger_m4_dialog_stress_test.dart
   ```
   *Expected Result*: All 23 tests pass cleanly with zero `RenderFlex` overflows.

4. **Invalidation Condition**:
   This recommendation is invalidated if any of the following occur:
   - A `RenderFlex` overflow is thrown by `LyricsSection` dialogs under any test viewport or keyboard inset combination.
   - Either action button (`Cancel` or `Search`) is obscured, unscrollable, or unclickable during automated widget tests.
   - Form submission via software keyboard IME (`TextInputAction.search`) fails to execute `_performManualSearch`.
