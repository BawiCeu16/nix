import 'package:flutter/services.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nix/models/music/track.dart';
import 'package:nix/ui/miniplayer/widgets/queue_view.dart';
import 'package:nix/ui/screens/main/home_page.dart';
import 'package:nix/ui/screens/main/library_page.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/settings/appearance_settings_page.dart';
import 'package:nix/ui/screens/settings/settings_page.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';

import '../e2e/e2e_test_harness.dart';

Future<bool> _sendPredictiveBackGesture(WidgetTester tester) async {
  bool? startHandled;
  final ByteData startMessage = const StandardMethodCodec().encodeMethodCall(
    const MethodCall('startBackGesture', <String, dynamic>{
      'touchOffset': <double>[5.0, 300.0],
      'progress': 0.0,
      'swipeEdge': 0,
    }),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    startMessage,
    (ByteData? reply) {
      if (reply != null) {
        startHandled = const StandardMethodCodec().decodeEnvelope(reply) as bool?;
      }
    },
  );
  await tester.pump();

  final ByteData updateMessage = const StandardMethodCodec().encodeMethodCall(
    const MethodCall('updateBackGestureProgress', <String, dynamic>{
      'x': 120.0,
      'y': 300.0,
      'progress': 0.4,
      'swipeEdge': 0,
    }),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    updateMessage,
    (ByteData? _) {},
  );
  await tester.pump();

  final ByteData commitMessage = const StandardMethodCodec().encodeMethodCall(
    const MethodCall('commitBackGesture'),
  );
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    commitMessage,
    (ByteData? _) {},
  );
  await tester.pumpAndSettle();
  return startHandled ?? false;
}

Future<void> _pushSecondPageOnTab(
  WidgetTester tester,
  Finder anchorFinder, {
  String label = 'SecondPageDetail',
}) async {
  final BuildContext context = tester.element(anchorFinder);
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        body: Center(child: Text(label)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late E2ETestContext ctx;
  late List<Track> tracks;

  setUp(() async {
    tracks = E2EFixtures.createTrackList(3);
    ctx = await setUpE2ETest(initialTracks: List.of(tracks));
  });

  tearDown(() async {
    await tearDownE2ETest(ctx);
  });

  group(
    'Back navigation arbitration across second pages, NowPlaying, and dialogs',
    () {
      testWidgets(
        'Predictive back gesture dismisses NixDialog on second page before popping second page',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'HomeSecondPage',
          );
          expect(find.text('HomeSecondPage'), findsOneWidget);

          NixDialog.show(
            context: tester.element(find.text('HomeSecondPage')),
            title: 'SecondPageDialog',
            children: const [Text('DialogBody')],
          );
          await tester.pumpAndSettle();
          expect(find.text('SecondPageDialog'), findsOneWidget);

          // 1st back gesture must dismiss the dialog ONLY; second page stays open.
          final bool handledByPageDuringDialog =
              await _sendPredictiveBackGesture(tester);
          expect(handledByPageDuringDialog, isFalse);
          expect(find.text('SecondPageDialog'), findsNothing);
          expect(find.text('HomeSecondPage'), findsOneWidget);

          // 2nd back gesture now pops the second page with predictive back.
          final bool handledBySecondPage =
              await _sendPredictiveBackGesture(tester);
          expect(handledBySecondPage, isTrue);
          expect(find.text('HomeSecondPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );

      testWidgets(
        'System back button dismisses NixDialog on second page before popping second page',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          // Switch to Settings -> AppearanceSettingsPage -> Dialog
          await tester.tap(find.byIcon(FlutterRemix.settings_3_line));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Appearance'));
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsPage), findsOneWidget);

          NixDialog.show(
            context: tester.element(find.byType(AppearanceSettingsPage)),
            title: 'SettingsSecondPageDialog',
            children: const [Text('DialogContent')],
          );
          await tester.pumpAndSettle();
          expect(find.text('SettingsSecondPageDialog'), findsOneWidget);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('SettingsSecondPageDialog'), findsNothing);
          expect(find.byType(AppearanceSettingsPage), findsOneWidget);

          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsPage), findsNothing);
          expect(find.byType(SettingsPage), findsOneWidget);
        },
      );

      testWidgets(
        'Predictive back gesture closes Queue -> Lyrics -> NowPlaying before popping second page',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          ctx.currentMusicProvider.setTrackForTest(tracks.first);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'HomeDetailPage',
          );
          expect(find.text('HomeDetailPage'), findsOneWidget);

          // Expand NowPlaying from Miniplayer
          await tester.tap(find.text(tracks.first.title).first);
          await tester.pumpAndSettle();
          expect(ctx.willPopProvider.handler, isNotNull);

          // Open Lyrics inside NowPlaying
          await tester.tap(find.byTooltip('Show Lyrics').first);
          await tester.pumpAndSettle();
          expect(find.byTooltip('Hide Lyrics'), findsOneWidget);

          // Swipe up to open Queue above NowPlaying (while Lyrics stay active underneath)
          await tester.flingFrom(
            const Offset(195, 500),
            const Offset(0, -500),
            1500,
          );
          await tester.pumpAndSettle();
          expect(
            tester.widget<QueueView>(find.byType(QueueView)).queueProgressValue,
            greaterThan(0.9),
          );

          // 1st back gesture closes Queue -> Lyrics & NowPlaying & DetailPage stay open
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(
            tester.widget<QueueView>(find.byType(QueueView)).queueProgressValue,
            lessThan(0.05),
          );
          expect(find.byTooltip('Hide Lyrics'), findsOneWidget);
          expect(find.text('HomeDetailPage'), findsOneWidget);

          // 2nd back gesture closes Lyrics -> NowPlaying & DetailPage stay open
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(find.byTooltip('Show Lyrics'), findsOneWidget);
          expect(find.text('HomeDetailPage'), findsOneWidget);

          // 3rd back gesture collapses NowPlaying -> DetailPage STILL open
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(find.text('HomeDetailPage'), findsOneWidget);

          // 4th back gesture pops DetailPage -> back to HomePage
          expect(await _sendPredictiveBackGesture(tester), isTrue);
          expect(find.text('HomeDetailPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );

      testWidgets(
        'System back unwinds NixDialog -> NowPlaying -> SecondPage in strict visual stacking order',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          ctx.currentMusicProvider.setTrackForTest(tracks.first);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'StackedSecondPage',
          );
          expect(find.text('StackedSecondPage'), findsOneWidget);

          // Expand NowPlaying
          await tester.tap(find.text(tracks.first.title).first);
          await tester.pumpAndSettle();
          expect(find.byTooltip('Show Lyrics'), findsOneWidget);

          // Open a NixDialog over NowPlaying
          NixDialog.show(
            context: tester.element(find.byTooltip('Show Lyrics').first),
            title: 'StackedPlayerDialog',
            children: const [Text('Sleep timer body')],
          );
          await tester.pumpAndSettle();
          expect(find.text('StackedPlayerDialog'), findsOneWidget);

          // 1st back: closes Dialog ONLY
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(find.text('StackedPlayerDialog'), findsNothing);
          expect(find.byTooltip('Show Lyrics'), findsOneWidget);
          expect(find.text('StackedSecondPage'), findsOneWidget);

          // 2nd back: closes NowPlaying ONLY
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(find.text('StackedSecondPage'), findsOneWidget);

          // 3rd back: pops SecondPage
          expect(await _sendPredictiveBackGesture(tester), isTrue);
          expect(find.text('StackedSecondPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );

      testWidgets(
        'Collapsing NowPlaying with Lyrics toggled ON does not consume next back on SecondPage',
        (tester) async {
          tester.setLandscape(E2EResolutions.phoneLandscapeStandard);
          ctx.currentMusicProvider.setTrackForTest(tracks.first);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'LandscapeSecondPage',
          );

          // Expand NowPlaying and turn Lyrics ON
          await tester.tap(find.text(tracks.first.title).first);
          await tester.pumpAndSettle();
          await tester.tap(find.byTooltip('Show Lyrics').first);
          await tester.pumpAndSettle();
          expect(find.byTooltip('Hide Lyrics'), findsOneWidget);

          // Simulate closing NowPlaying via drag down to miniplayer without closing Lyrics first
          await tester.fling(
            find.text(tracks.first.title).last,
            const Offset(0, 600),
            1200,
          );
          await tester.pumpAndSettle();

          // System back should pop LandscapeSecondPage directly (not toggle hidden Lyrics)
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          expect(find.text('LandscapeSecondPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
      );

      testWidgets(
        'Predictive back on non-Home root returns to Home without popping Home nested page',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'HiddenTabSecondPage',
          );
          expect(find.text('HiddenTabSecondPage'), findsOneWidget);

          // Switch to Library tab (index 2)
          await tester.tap(find.byIcon(FlutterRemix.music_2_line));
          await tester.pumpAndSettle();
          expect(find.byType(LibraryPage), findsOneWidget);

          // Predictive back on active Library root returns to Home without
          // popping Home's hidden second page.
          expect(await _sendPredictiveBackGesture(tester), isFalse);
          expect(find.byIcon(FlutterRemix.home_fill), findsOneWidget);
          expect(find.text('HiddenTabSecondPage'), findsOneWidget);

          // Next predictive back pops Home's second page.
          expect(await _sendPredictiveBackGesture(tester), isTrue);
          expect(find.text('HiddenTabSecondPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );

      testWidgets(
        'System back from Settings, Library, and Search roots returns to Home tab',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          int systemPopCalls = 0;
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            SystemChannels.platform,
            (MethodCall call) async {
              if (call.method == 'SystemNavigator.pop') {
                systemPopCalls++;
              }
              return null;
            },
          );
          addTearDown(() {
            tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
              SystemChannels.platform,
              null,
            );
          });

          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          final Finder navBar = find.byType(NavigationBar);

          // Navigate to Settings -> Appearance -> back -> Settings -> back -> Home
          await tester.tap(
            find.descendant(
              of: navBar,
              matching: find.byIcon(FlutterRemix.settings_3_line),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Appearance'));
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsPage), findsOneWidget);

          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byType(AppearanceSettingsPage), findsNothing);
          expect(find.byType(SettingsPage), findsOneWidget);
          expect(find.byIcon(FlutterRemix.settings_3_fill), findsOneWidget);
          expect(systemPopCalls, 0);

          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.home_fill), findsOneWidget);
          expect(systemPopCalls, 0);

          // Library -> back -> Home
          await tester.tap(
            find.descendant(
              of: navBar,
              matching: find.byIcon(FlutterRemix.music_2_line),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.music_2_fill), findsOneWidget);

          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.home_fill), findsOneWidget);
          expect(systemPopCalls, 0);

          // Search -> back -> Home
          await tester.tap(
            find.descendant(
              of: navBar,
              matching: find.byIcon(FlutterRemix.search_line),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.search_fill), findsOneWidget);

          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.home_fill), findsOneWidget);
          expect(systemPopCalls, 0);

          // Home root -> PopScope allows system back to exit app
          final PopScope<dynamic> homePopScope = tester.widget<PopScope<dynamic>>(
            find.byType(PopScope<dynamic>).first,
          );
          expect(homePopScope.canPop, isTrue);
          expect(await tester.binding.handlePopRoute(), isFalse);
        },
      );

      testWidgets(
        'System back closes NowPlaying before returning from Settings to Home tab',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          ctx.currentMusicProvider.setTrackForTest(tracks.first);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          // Switch to Settings tab and expand NowPlaying
          await tester.tap(find.byIcon(FlutterRemix.settings_3_line));
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.settings_3_fill), findsOneWidget);

          await tester.tap(find.text(tracks.first.title).first);
          await tester.pumpAndSettle();
          expect(find.byTooltip('Show Lyrics'), findsOneWidget);

          // 1st back collapses NowPlaying and stays on Settings
          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.settings_3_fill), findsOneWidget);

          // 2nd back returns from Settings to Home
          expect(await tester.binding.handlePopRoute(), isTrue);
          await tester.pumpAndSettle();
          expect(find.byIcon(FlutterRemix.home_fill), findsOneWidget);
        },
      );

      testWidgets(
        'Stopping playback unregisters NowPlaying popper cleanly without blocking second page back',
        (tester) async {
          tester.setPortrait(E2EResolutions.phonePortrait);
          ctx.currentMusicProvider.setTrackForTest(tracks.first);
          await tester.pumpWidget(
            wrapWithE2EProviders(const NavigationScreen(), ctx),
          );
          await tester.pumpAndSettle();

          await _pushSecondPageOnTab(
            tester,
            find.byType(HomePage),
            label: 'PostStopSecondPage',
          );

          // Expand NowPlaying, then clear current track externally
          await tester.tap(find.text(tracks.first.title).first);
          await tester.pumpAndSettle();
          expect(ctx.willPopProvider.handler, isNotNull);

          ctx.currentMusicProvider.setTrackForTest(null);
          await tester.pumpAndSettle();
          expect(ctx.willPopProvider.handler, isNull);

          // Back gesture now pops PostStopSecondPage cleanly with zero errors
          expect(await _sendPredictiveBackGesture(tester), isTrue);
          expect(find.text('PostStopSecondPage'), findsNothing);
          expect(find.byType(HomePage), findsOneWidget);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.android),
      );
    },
  );
}
