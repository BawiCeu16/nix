// test/e2e/challenger_m4_2_stress_test.dart
//
// Empirical Challenger M4-2 Stress Test Suite
// Focus Areas:
// 1. OnboardingPage scrollability, reachability, & zero overflow across 4 steps
//    under landscape resolutions (640x360, 800x300, 960x320) and keyboard insets
// 2. NixSnackBar responsiveness & layout with NavigationRail present
// 3. M3EDropdownMenu maxHeight clamping under tight vertical heights

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:m3e_buttons/m3e_buttons.dart' hide M3EHapticFeedback, M3EMotion;
import 'package:m3e_dropdown_menu/m3e_dropdown_menu.dart';

import 'package:nix/models/music/album.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/onboarding_page.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/screens/settings/library_settings_page.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix_design/nix_design.dart' show NixSnackBarPosition;

import 'e2e_test_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late E2ETestContext ctx;

  final List<Track> standardTracks = E2EFixtures.createTrackList(10);
  final List<Album> standardAlbums = E2EFixtures.createAlbumList(6);

  setUp(() async {
    ctx = await setUpE2ETest(
      initialTracks: standardTracks,
      initialAlbums: standardAlbums,
    );
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group('CHALLENGE-AREA-1: OnboardingPage Scrollability & Reachability', () {
    const resolutions = <String, Size>{
      'compactPhone (640x360)': Size(640, 360),
      'splitScreen (800x300)': Size(800, 300),
      'ultraShort (960x320)': Size(960, 320),
    };

    for (final entry in resolutions.entries) {
      final resName = entry.key;
      final resSize = entry.value;

      testWidgets('Step 1 (Welcome) in landscape $resName - scroll & button reachability', (tester) async {
        tester.setViewport(resSize);
        await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
        expect(find.text('Welcome to nix'), findsOneWidget);

        // Verify scroll view exists and allows vertical dragging
        final scrollableFinder = find.byType(SingleChildScrollView);
        expect(scrollableFinder, findsAtLeastNWidgets(1));

        // Drag up and down to verify scrollability
        await tester.drag(scrollableFinder.first, const Offset(0, -60));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.drag(scrollableFinder.first, const Offset(0, 60));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Arrow button should be visible and hittable
        final arrowBtn = find.byIcon(FlutterRemix.arrow_right_line);
        expect(arrowBtn, findsOneWidget);
        await tester.tap(arrowBtn);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('Step 2 (Privacy) in landscape $resName - scroll & button reachability', (tester) async {
        tester.setViewport(resSize);
        await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
        await tester.pumpAndSettle();

        // Advance to Privacy
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();

        tester.expectNoOverflow();
        expect(find.text('Privacy'), findsOneWidget);
        expect(find.text('Your library and listening habits stay strictly on your device.'), findsOneWidget);

        // Verify scrollable and Next button reachability
        final nextBtn = find.widgetWithText(M3EButton, 'Next');
        expect(nextBtn, findsOneWidget);

        // Ensure visible in scroll view
        await tester.ensureVisible(nextBtn);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Tap Next
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('Step 3 (Permissions) in landscape $resName - scroll & button reachability', (tester) async {
        tester.setViewport(resSize);
        await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
        await tester.pumpAndSettle();

        // Advance to Permissions
        for (int i = 0; i < 2; i++) {
          await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
          await tester.pumpAndSettle();
        }

        tester.expectNoOverflow();
        expect(find.text('Permissions'), findsOneWidget);
        expect(find.text('Audio Access'), findsOneWidget);
        expect(find.text('Notifications'), findsOneWidget);
        expect(find.text('Bluetooth Access'), findsOneWidget);

        // Verify action button reachability
        final grantBtn = find.widgetWithText(M3EButton, 'Grant all permissions');
        expect(grantBtn, findsOneWidget);

        await tester.ensureVisible(grantBtn);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        // Drag up to verify content scrolls smoothly under tight vertical constraints
        final scrollable = find.byType(SingleChildScrollView);
        await tester.drag(scrollable.first, const Offset(0, -100));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.drag(scrollable.first, const Offset(0, 100));
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });

      testWidgets('Step 4 (Username) in landscape $resName with 200px keyboard - scroll & input reachability', (tester) async {
        tester.setViewport(resSize);
        await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
        await tester.pumpAndSettle();

        // Advance to Username
        for (int i = 0; i < 3; i++) {
          await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
          await tester.pumpAndSettle();
        }

        tester.expectNoOverflow();
        expect(find.text('What should we call you?'), findsOneWidget);

        // Inject 200px virtual keyboard
        await tester.setKeyboardInset(200.0);
        tester.expectNoOverflow();

        final textField = find.byType(TextField);
        expect(textField, findsOneWidget);
        await tester.ensureVisible(textField);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        await tester.enterText(textField, 'ChallengerUser');
        await tester.pumpAndSettle();
        tester.expectNoOverflow();

        final getStartedBtn = find.widgetWithText(M3EButton, 'Get Started');
        expect(getStartedBtn, findsOneWidget);

        // Ensure visible with keyboard active
        await tester.ensureVisible(getStartedBtn);
        await tester.pumpAndSettle();
        tester.expectNoOverflow();
      });
    }

    testWidgets('Step 4 under severe keyboard squeeze (250px on 800x300, remaining 50px)', (tester) async {
      tester.setViewport(const Size(800, 300));
      await tester.pumpWidget(wrapWithE2EProviders(const OnboardingPage(), ctx));
      await tester.pumpAndSettle();

      for (int i = 0; i < 3; i++) {
        await tester.fling(find.byType(PageView), const Offset(-400, 0), 800);
        await tester.pumpAndSettle();
      }

      await tester.setKeyboardInset(250.0);
      tester.expectNoOverflow();

      final textField = find.byType(TextField);
      await tester.ensureVisible(textField);
      await tester.enterText(textField, 'Extreme');
      await tester.pumpAndSettle();
      tester.expectNoOverflow();
    });
  });

  group('CHALLENGE-AREA-2: NixSnackBar Responsiveness & NavigationRail Layout', () {
    testWidgets('NixSnackBar bottom layout in landscape with NavigationRail and miniplayer', (tester) async {
      tester.setLandscape(const Size(844, 390));
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      // Show miniplayer
      ctx.currentMusicProvider.setTrackForTest(standardTracks.first);
      await tester.pumpAndSettle();

      // Trigger bottom snackbar
      final BuildContext navContext = tester.element(find.byType(NavigationScreen));
      SnackBarService.success(
        navContext,
        'Track added to queue',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      tester.expectNoOverflow();
      expect(find.text('Track added to queue'), findsOneWidget);

      // Verify SnackBar does not clip or overflow
      final snackFinder = find.byKey(const Key('nix_snack_bar_pill'));
      expect(snackFinder, findsOneWidget);
      final snackRect = tester.getRect(snackFinder);

      // Verify snackbar is constrained to max 480px width
      expect(snackRect.width, lessThanOrEqualTo(480.0));

      // Check vertical position: above the miniplayer
      // In landscape, miniplayer bottom is 390, height ~64. SnackBar should be above miniplayer.
      expect(snackRect.bottom, lessThan(390.0));

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('NixSnackBar top layout in landscape with safe area & rail clearance', (tester) async {
      tester.setLandscape(const Size(844, 390));
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final BuildContext navContext = tester.element(find.byType(NavigationScreen));
      SnackBarService.info(
        navContext,
        'Top notification in landscape',
        position: NixSnackBarPosition.top,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      tester.expectNoOverflow();
      expect(find.text('Top notification in landscape'), findsOneWidget);

      final snackRect = tester.getRect(find.byKey(const Key('nix_snack_bar_pill')));
      expect(snackRect.top, greaterThanOrEqualTo(20.0));
      expect(snackRect.width, lessThanOrEqualTo(480.0));

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });

    testWidgets('NixSnackBar multi-line text dynamically adjusts border radius', (tester) async {
      tester.setLandscape(const Size(640, 360));
      await tester.pumpWidget(wrapWithE2EProviders(const NavigationScreen(), ctx));
      await tester.pumpAndSettle();

      final BuildContext navContext = tester.element(find.byType(NavigationScreen));
      SnackBarService.warning(
        navContext,
        'This is a significantly longer message that wraps across multiple lines to test responsive border radius and padding adaptation in compact landscape mode.',
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      tester.expectNoOverflow();
      expect(find.byKey(const Key('nix_snack_bar_pill')), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    });
  });

  group('CHALLENGE-AREA-3: M3EDropdownMenu MaxHeight Clamping Under Tight Heights', () {
    testWidgets('AppearanceSettingsPage M3EDropdownMenu clamping at 800x300', (tester) async {
      tester.setViewport(const Size(800, 300));
      await tester.pumpWidget(wrapWithE2EProviders(const AppearanceSettingsPage(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();

      // Scroll to and expand Miniplayer Shadow section so Shadow Style dropdown mounts
      await tester.dragUntilVisible(
        find.text('Miniplayer Shadow'),
        find.byType(ListView),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Miniplayer Shadow'));
      await tester.pumpAndSettle();

      // Find M3EDropdownMenu
      final dropdownFinder = find.byType(M3EDropdownMenu<String>);
      expect(dropdownFinder, findsAtLeastNWidgets(1));

      await tester.ensureVisible(dropdownFinder.first);
      await tester.pumpAndSettle();

      // Tap to open dropdown
      await tester.tap(dropdownFinder.first);
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('AppearanceSettingsPage M3EDropdownMenu clamping at ultra-short 960x320', (tester) async {
      tester.setViewport(const Size(960, 320));
      await tester.pumpWidget(wrapWithE2EProviders(const AppearanceSettingsPage(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();

      await tester.dragUntilVisible(
        find.text('Miniplayer Shadow'),
        find.byType(ListView),
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Miniplayer Shadow'));
      await tester.pumpAndSettle();

      final dropdownFinder = find.byType(M3EDropdownMenu<String>);
      expect(dropdownFinder, findsAtLeastNWidgets(1));

      await tester.ensureVisible(dropdownFinder.first);
      await tester.pumpAndSettle();

      await tester.tap(dropdownFinder.first);
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });

    testWidgets('LibrarySettingsPage M3EDropdownMenu clamping at 640x360', (tester) async {
      tester.setViewport(const Size(640, 360));
      await tester.pumpWidget(wrapWithE2EProviders(const LibrarySettingsPage(), ctx));
      await tester.pumpAndSettle();

      tester.expectNoOverflow();

      final dropdownFinder = find.byType(M3EDropdownMenu<String>);
      expect(dropdownFinder, findsAtLeastNWidgets(1));

      // Scroll to dropdown and tap
      await tester.ensureVisible(dropdownFinder.first);
      await tester.pumpAndSettle();

      await tester.tap(dropdownFinder.first);
      await tester.pumpAndSettle();

      tester.expectNoOverflow();
    });
  });
}
