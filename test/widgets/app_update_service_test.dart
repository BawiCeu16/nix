import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/ui/screens/navigation_screen.dart';
import 'package:nix/ui/screens/settings/about_page.dart';
import 'package:nix_design/nix_design.dart';

import '../e2e/e2e_test_harness.dart';

String _sampleReleasesJson({
  String tagName = 'v1.2.0',
  String name = 'Nix v1.2.0',
  int apkSize = 10,
  String? apkSha256,
  bool includeAssets = true,
  String? customBody,
}) {
  final defaultBody = '''
## Nix $tagName (Build 204)

### Downloads
- **arm64-v8a APK** (`nix-$tagName-arm64-v8a.apk`) — recommended
- **Universal APK** (`nix-$tagName-universal.apk`)

## What's Changed
* **Smooth Miniplayer** swipe gestures by @BawiCeu16 in https://github.com/BawiCeu16/nix/pull/42
* **In-App Updater** supporting GitHub Actions releases
''';
  return jsonEncode([
    {
      'tag_name': 'v9.9.9',
      'name': 'Ignored Draft',
      'draft': true,
      'prerelease': false,
      'html_url': 'https://github.com/BawiCeu16/nix/releases/tag/v9.9.9',
      'body': '',
      'assets': [],
    },
    {
      'tag_name': tagName,
      'name': name,
      'draft': false,
      'prerelease': tagName.contains('-'),
      'published_at': '2026-12-20T12:00:00Z',
      'html_url': 'https://github.com/BawiCeu16/nix/releases/tag/$tagName',
      'body': customBody ?? defaultBody,
      'assets': includeAssets
          ? [
              {
                'name': 'nix-$tagName-armeabi-v7a.apk',
                'browser_download_url':
                    'https://github.com/BawiCeu16/nix/releases/download/$tagName/nix-$tagName-armeabi-v7a.apk',
                'size': apkSize,
                if (apkSha256 != null) 'digest': 'sha256:$apkSha256',
                'content_type': 'application/vnd.android.package-archive',
              },
              {
                'name': 'nix-$tagName-arm64-v8a.apk',
                'browser_download_url':
                    'https://github.com/BawiCeu16/nix/releases/download/$tagName/nix-$tagName-arm64-v8a.apk',
                'size': apkSize,
                if (apkSha256 != null) 'digest': 'sha256:$apkSha256',
                'content_type': 'application/vnd.android.package-archive',
              },
              {
                'name': 'nix-$tagName-universal.apk',
                'browser_download_url':
                    'https://github.com/BawiCeu16/nix/releases/download/$tagName/nix-$tagName-universal.apk',
                'size': apkSize,
                if (apkSha256 != null) 'digest': 'sha256:$apkSha256',
                'content_type': 'application/vnd.android.package-archive',
              },
              {
                'name': 'SHA256SUMS.txt',
                'browser_download_url':
                    'https://github.com/BawiCeu16/nix/releases/download/$tagName/SHA256SUMS.txt',
                'size': 64,
                'content_type': 'text/plain',
              },
            ]
          : [],
    },
  ]);
}

void main() {
  group('AppVersion', () {
    test('compares semver, prereleases, and build numbers accurately', () {
      final v100 = AppVersion.tryParse('1.0.0+1')!;
      final v100NoBuild = AppVersion.tryParse('v1.0.0')!;
      final v120Beta = AppVersion.tryParse('v1.2.0-beta.1')!;
      final v120Stable = AppVersion.tryParse('v1.2.0')!;
      final v120Build15 = AppVersion.tryParse('v1.2.0+15')!;
      final v120Build10 = AppVersion.tryParse('1.2.0', fallbackBuildNumber: '10')!;

      expect(v100NoBuild.isNewerThan(v100), isFalse);
      expect(v120Beta.isNewerThan(v100), isTrue);
      expect(v120Stable.isNewerThan(v120Beta), isTrue);
      expect(v120Build15.isNewerThan(v120Build10), isTrue);
    });
  });

  group('AppReleaseInfo.selectBestApkAsset', () {
    AppReleaseAsset apk(String name) => AppReleaseAsset(
          name: name,
          downloadUrl:
              'https://github.com/BawiCeu16/nix/releases/download/v1.0.3/$name',
          sizeBytes: 100,
          contentType: 'application/vnd.android.package-archive',
        );

    final release = AppReleaseInfo(
      tagName: 'v1.0.3',
      name: 'Nix v1.0.3',
      buildNumber: '1000304',
      htmlUrl: 'https://github.com/BawiCeu16/nix/releases/tag/v1.0.3',
      body: '',
      isPrerelease: false,
      publishedAt: null,
      parsedVersion: const AppVersion(major: 1, minor: 0, patch: 3),
      assets: [
        apk('nix-v1.0.3-arm64-v8a.apk'),
        apk('nix-v1.0.3-armeabi-v7a.apk'),
        apk('nix-v1.0.3-universal.apk'),
        apk('nix-v1.0.3-x86_64.apk'),
      ],
    );

    test('matches exact ABI names and avoids substring false matches', () {
      expect(
        release.selectBestApkAsset(['arm64-v8a'])?.name,
        'nix-v1.0.3-arm64-v8a.apk',
      );
      expect(
        release.selectBestApkAsset(['armeabi-v7a'])?.name,
        'nix-v1.0.3-armeabi-v7a.apk',
      );
      expect(
        release.selectBestApkAsset(['x86_64'])?.name,
        'nix-v1.0.3-x86_64.apk',
      );
      expect(
        release.selectBestApkAsset(['x86'])?.name,
        'nix-v1.0.3-universal.apk',
      );
      expect(
        release.selectBestApkAsset(['armeabi'])?.name,
        'nix-v1.0.3-universal.apk',
      );
      expect(
        release.selectBestApkAsset(['arm64'])?.name,
        'nix-v1.0.3-universal.apk',
      );
      expect(
        release.selectBestApkAsset(['x86', 'arm64-v8a'])?.name,
        'nix-v1.0.3-arm64-v8a.apk',
      );
    });
  });

  group('AppUpdateService', () {
    test('parses GitHub Actions releases, ABI APK priority, and changelog', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), AppUpdateService.releasesApiUrl);
        return http.Response(
          _sampleReleasesJson(),
          200,
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final service = AppUpdateService(
        client: client,
        supportedAbisProvider: () async => ['arm64-v8a', 'armeabi-v7a'],
      );

      final result = await service.checkForUpdates(
        currentVersion: '1.0.0',
        currentBuildNumber: '1',
      );

      expect(result.hasUpdate, isTrue);
      expect(result.latestRelease, isNotNull);
      expect(result.latestRelease!.tagName, 'v1.2.0');
      expect(result.latestRelease!.buildNumber, '204');
      expect(
        result.recommendedAsset?.name,
        'nix-v1.2.0-arm64-v8a.apk',
      );
      expect(result.latestRelease!.changelogHighlights, [
        'Smooth Miniplayer swipe gestures by @BawiCeu16',
        'In-App Updater supporting GitHub Actions releases',
      ]);

      // Parses structured updates.md format without capping items.
      final structuredRelease = AppReleaseInfo.fromJson({
        'tag_name': 'v1.2.1-beta.1',
        'name': 'Nix v1.2.1-beta.1',
        'draft': false,
        'prerelease': true,
        'html_url': 'https://github.com/BawiCeu16/nix/releases/tag/v1.2.1-beta.1',
        'body': '''
## Nix v1.2.1-beta.1 (Build 301)

### Downloads
- **arm64-v8a APK** (`nix-v1.2.1-beta.1-arm64-v8a.apk`) — recommended

Update Name: 1.2.1-beta.1 - Smooth Updater Polish
Message: Adds full structured release notes and fixes list motion.

New:
- In-app GitHub Actions updater dialog and About screen card
- Startup silent version check
- Support for pre-release version comparison
- [Nix design] Expressive spring list transition presets

Changes:
- Moved APK download storage to app cache directory
- [Nix design] Updated card outer radius tokens
- Streamlined About update action buttons

Fixes:
- Fixed system back order across dialogs and NowPlaying
- Fixed CD split animation curve
- Fixed lyrics auto-scroll offset
- [Nix design] Fixed swipe cancel snap-back threshold
''',
        'assets': const [],
      })!;

      expect(structuredRelease.displayTitle, '1.2.1-beta.1 - Smooth Updater Polish');
      expect(
        structuredRelease.parsedNotes.message,
        'Adds full structured release notes and fixes list motion.',
      );
      expect(structuredRelease.parsedNotes.sections.map((s) => s.title), [
        'New',
        'Changes',
        'Fixes',
      ]);
      // No cap (all 11 items across 3 sections preserved; empty Removed section omitted).
      expect(structuredRelease.changelogHighlights.length, 11);
      expect(
        structuredRelease.changelogHighlights,
        contains('[Nix design] Expressive spring list transition presets'),
      );

      // Falls back to universal APK when device ABI is uncommon.
      expect(
        result.latestRelease!.selectBestApkAsset(const ['riscv64'])?.name,
        'nix-v1.2.0-universal.apk',
      );
    });

    test('surfaces clear error on GitHub API rate limit', () async {
      final client = MockClient((request) async {
        return http.Response('{"message":"API rate limit exceeded"}', 403);
      });

      final service = AppUpdateService(
        client: client,
        supportedAbisProvider: () async => const [],
      );

      await expectLater(
        () => service.checkForUpdates(currentVersion: '1.0.0'),
        throwsA(
          isA<AppUpdateException>().having(
            (e) => e.message,
            'message',
            contains('rate limit'),
          ),
        ),
      );
    });

    test('streams APK download with progress updates and cleans up on cancel', () async {
      final tempDir = await Directory.systemTemp.createTemp('nix_updater_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final payload = List<int>.generate(10, (i) => i);
      final payloadDigest = sha256.convert(payload).toString();
      final client = MockClient.streaming((request, bodyStream) async {
        final stream = Stream<List<int>>.fromIterable([
          payload.sublist(0, 4),
          payload.sublist(4, 10),
        ]);
        return http.StreamedResponse(stream, 200, contentLength: payload.length);
      });

      final service = AppUpdateService(
        client: client,
        tempDirectoryProvider: () async => tempDir,
      );

      final asset = AppReleaseAsset(
        name: 'nix-v1.2.0-arm64-v8a.apk',
        downloadUrl:
            'https://github.com/BawiCeu16/nix/releases/download/v1.2.0/nix-v1.2.0-arm64-v8a.apk',
        sizeBytes: 10,
        contentType: 'application/vnd.android.package-archive',
        sha256Digest: payloadDigest,
      );

      final recordedProgress = <double?>[];
      final filePath = await service.downloadApk(
        asset,
        onProgress: (progress, received, total) {
          recordedProgress.add(progress);
        },
      );

      expect(filePath, endsWith('nix_updates${Platform.pathSeparator}nix-v1.2.0-arm64-v8a.apk'));
      expect(await File(filePath).readAsBytes(), payload);
      expect(recordedProgress, [0.0, 0.4, 1.0]);

      // Cancellation removes incomplete .part files.
      var cancelled = false;
      final cancelClient = MockClient.streaming((request, bodyStream) async {
        final controller = StreamController<List<int>>();
        controller.add([1, 2, 3]);
        scheduleMicrotask(() {
          cancelled = true;
          controller.add([4, 5, 6]);
          controller.close();
        });
        return http.StreamedResponse(
          controller.stream,
          200,
          contentLength: 10,
        );
      });
      final cancelService = AppUpdateService(
        client: cancelClient,
        tempDirectoryProvider: () async => tempDir,
      );

      await expectLater(
        () => cancelService.downloadApk(
          asset,
          onProgress: (_, _, _) {},
          isCancelled: () => cancelled,
        ),
        throwsA(isA<AppUpdateCancelledException>()),
      );

      final partFile = File('$filePath.part');
      expect(await partFile.exists(), isFalse);
    });

    test('resolves SHA256SUMS.txt fallback and blocks untrusted URLs or tampered APKs', () async {
      final tempDir = await Directory.systemTemp.createTemp('nix_sec_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final validBytes = List<int>.generate(12, (i) => i + 5);
      final validSha = sha256.convert(validBytes).toString();
      final client = MockClient((request) async {
        if (request.url.toString() == AppUpdateService.releasesApiUrl) {
          return http.Response(
            _sampleReleasesJson(apkSize: validBytes.length),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (request.url.path.endsWith('SHA256SUMS.txt')) {
          return http.Response(
            '$validSha  nix-v1.2.0-arm64-v8a.apk\n',
            200,
          );
        }
        return http.Response('unexpected', 404);
      });

      final service = AppUpdateService(
        client: client,
        supportedAbisProvider: () async => const ['arm64-v8a'],
        tempDirectoryProvider: () async => tempDir,
      );

      // Resolves digest automatically from SHA256SUMS.txt when asset.digest omitted.
      final check = await service.checkForUpdates(currentVersion: '1.0.0');
      expect(check.recommendedAsset?.sha256Digest, validSha);

      // Untrusted browser or download URLs are blocked.
      expect(
        await service.openReleaseInBrowser('http://github.com/BawiCeu16/nix/releases'),
        isFalse,
      );
      expect(
        await service.openReleaseInBrowser('https://evil.example/nix/releases'),
        isFalse,
      );
      await expectLater(
        () => service.downloadApk(
          AppReleaseAsset(
            name: 'nix-v1.2.0-arm64-v8a.apk',
            downloadUrl: 'https://evil.example/nix.apk',
            sizeBytes: 12,
            contentType: 'application/vnd.android.package-archive',
            sha256Digest: validSha,
          ),
          onProgress: (_, _, _) {},
        ),
        throwsA(
          isA<AppUpdateException>().having(
            (e) => e.message,
            'message',
            contains('untrusted APK download URL'),
          ),
        ),
      );

      // Missing SHA-256 digest is refused.
      await expectLater(
        () => service.downloadApk(
          const AppReleaseAsset(
            name: 'nix-v1.2.0-arm64-v8a.apk',
            downloadUrl:
                'https://github.com/BawiCeu16/nix/releases/download/v1.2.0/nix-v1.2.0-arm64-v8a.apk',
            sizeBytes: 12,
            contentType: 'application/vnd.android.package-archive',
          ),
          onProgress: (_, _, _) {},
        ),
        throwsA(
          isA<AppUpdateException>().having(
            (e) => e.message,
            'message',
            contains('missing a SHA-256 checksum'),
          ),
        ),
      );

      // Corrupted/tampered stream bytes fail checksum verification & remove files.
      final tamperedClient = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(
          Stream.value(List<int>.filled(validBytes.length, 0xFF)),
          200,
          contentLength: validBytes.length,
        );
      });
      final tamperedService = AppUpdateService(
        client: tamperedClient,
        tempDirectoryProvider: () async => tempDir,
      );

      await expectLater(
        () => tamperedService.downloadApk(
          check.recommendedAsset!,
          onProgress: (_, _, _) {},
        ),
        throwsA(
          isA<AppUpdateException>().having(
            (e) => e.message,
            'message',
            contains('checksum mismatch'),
          ),
        ),
      );

      final updatesDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}nix_updates',
      );
      expect(await updatesDir.list().isEmpty, isTrue);
    });
  });

  group('AboutPage update options UI', () {
    late E2ETestContext e2eCtx;

    setUp(() async {
      e2eCtx = await setUpE2ETest(initialTracks: E2EFixtures.createTrackList(2));
    });

    tearDown(() async {
      await tearDownE2ETest(e2eCtx);
    });

    testWidgets(
      'offers Go to Web and Download in App when a newer GitHub Actions release exists',
      (tester) async {
        tester.setPortrait(E2EResolutions.phonePortrait);

        final tempDir = Directory.systemTemp.createTempSync('nix_about_test_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final apkBytes = List<int>.generate(12, (i) => i + 1);
        final apkSha = sha256.convert(apkBytes).toString();
        final launchedUrls = <Uri>[];
        final installedApkPaths = <String>[];

        final client = MockClient.streaming((request, bodyStream) async {
          if (request.url.toString() == AppUpdateService.releasesApiUrl) {
            final jsonBytes = utf8.encode(
              _sampleReleasesJson(
                apkSize: apkBytes.length,
                apkSha256: apkSha,
              ),
            );
            return http.StreamedResponse(
              Stream.value(jsonBytes),
              200,
              contentLength: jsonBytes.length,
            );
          }
          return http.StreamedResponse(
            Stream.value(apkBytes),
            200,
            contentLength: apkBytes.length,
          );
        });

        final service = AppUpdateService(
          client: client,
          supportedAbisProvider: () async => const ['arm64-v8a'],
          tempDirectoryProvider: () async => tempDir,
          urlLauncher: (uri) async {
            launchedUrls.add(uri);
            return true;
          },
          apkInstaller: (path) async {
            installedApkPaths.add(path);
            return ApkInstallOutcome.launched;
          },
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            AboutPage(
              updateService: service,
              currentVersion: '1.0.0',
              currentBuildNumber: '1',
            ),
            e2eCtx,
          ),
        );
        await tester.pump();

        expect(find.text('Check for update'), findsOneWidget);
        await tester.tap(find.text('Check for update'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // Update dialog offers both Download in App and Go to Web.
        expect(find.text('Update Available'), findsWidgets);
        expect(find.text('Download in App'), findsWidgets);
        expect(find.text('Go to Web'), findsWidgets);

        // Dismiss dialog with "Later" so inline NixExpandable.update card is interactive.
        await tester.tap(find.text('Later'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Inline NixExpandable.update card shows changelog + both action options.
        expect(
          find.byWidgetPredicate((w) => w is NixExpandable && w.isUpdateTile),
          findsOneWidget,
        );
        expect(find.text('Go to Web'), findsOneWidget);
        expect(find.text('Download in App'), findsOneWidget);

        // Scroll action row into view before tapping.
        await tester.ensureVisible(find.text('Go to Web'));
        await tester.pump();

        // 1. Test "Go to Web" option.
        await tester.tap(find.text('Go to Web'));
        await tester.pump();
        expect(
          launchedUrls,
          [Uri.parse('https://github.com/BawiCeu16/nix/releases/tag/v1.2.0')],
        );

        // 2. Test "Download in App" option (file I/O runs cleanly under runAsync).
        await tester.ensureVisible(find.text('Download in App'));
        await tester.pump();
        await tester.runAsync(() async {
          await tester.tap(find.text('Download in App'));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(installedApkPaths.length, 1);
        expect(
          File(installedApkPaths.single).readAsBytesSync(),
          apkBytes,
        );
        expect(find.text('Install APK'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'shows up-to-date status when installed version matches latest release',
      (tester) async {
        tester.setPortrait(E2EResolutions.phonePortrait);

        final client = MockClient((request) async {
          return http.Response(
            _sampleReleasesJson(tagName: 'v1.0.0'),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final service = AppUpdateService(
          client: client,
          supportedAbisProvider: () async => const ['arm64-v8a'],
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            AboutPage(
              updateService: service,
              currentVersion: '1.0.0',
              currentBuildNumber: '204',
            ),
            e2eCtx,
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Check for update'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.text('You are already on the latest version.'), findsOneWidget);
        expect(find.byType(NixExpandable), findsNothing);

        // Advance past SnackBarService auto-dismiss duration so no timers remain pending.
        await tester.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'renders structured Update Name, Message, and uncapped sections without overflow',
      (tester) async {
        tester.setPortrait(E2EResolutions.phonePortrait);

        const structuredBody = '''
## Nix v1.0.1-beta.1 (Build 1010002)

Update Name: v1.0.1-beta.1 - Smooth Updater Flow
Message: Adds structured update notes and refines Nix design list physics.

New:
- Automatic startup update check
- In-app APK downloader with progress bar
- [Nix design] Expressive spring list transition presets

Changes:
- Moved update downloads into app cache
- [Nix design] Unified segmented item radius

Fixes:
- Fixed system back ordering on second pages
- Fixed CD split animation smoothness
- Fixed swipe cancel snap-back behavior
- Fixed 10+ bullet truncation on update dialog
''';

        final client = MockClient((request) async {
          return http.Response(
            _sampleReleasesJson(
              tagName: 'v1.0.1-beta.1',
              customBody: structuredBody,
            ),
            200,
            headers: const {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final service = AppUpdateService(
          client: client,
          supportedAbisProvider: () async => const ['arm64-v8a'],
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            AboutPage(
              updateService: service,
              currentVersion: '1.0.0',
              currentBuildNumber: '1000001',
            ),
            e2eCtx,
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Check for update'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        expect(find.text('Update Available'), findsOneWidget);
        expect(find.text('v1.0.1-beta.1 - Smooth Updater Flow'), findsWidgets);
        expect(
          find.text('Adds structured update notes and refines Nix design list physics.'),
          findsWidgets,
        );
        expect(
          find.text('Fixed 10+ bullet truncation on update dialog'),
          findsWidgets,
        );

        await tester.tap(find.text('Later'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.text('v1.0.1-beta.1 - Smooth Updater Flow'), findsOneWidget);
        expect(find.text('Fixed 10+ bullet truncation on update dialog'), findsOneWidget);
        expect(find.text('Removed'), findsNothing);

        // Toggle the Fixes section closed and open again via its expandable header.
        await tester.ensureVisible(find.text('Fixes'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fixes'));
        await tester.pumpAndSettle();
        expect(find.text('Fixed 10+ bullet truncation on update dialog'), findsNothing);

        await tester.tap(find.text('Fixes'));
        await tester.pumpAndSettle();
        expect(find.text('Fixed 10+ bullet truncation on update dialog'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('NavigationScreen startup update check', () {
    late E2ETestContext e2eCtx;

    setUp(() async {
      e2eCtx = await setUpE2ETest(initialTracks: E2EFixtures.createTrackList(2));
    });

    tearDown(() async {
      await tearDownE2ETest(e2eCtx);
    });

    testWidgets(
      'automatically displays Update Available dialog with changelog, Download in App, and Go to Web',
      (tester) async {
        tester.setPortrait(E2EResolutions.phonePortrait);

        final tempDir = Directory.systemTemp.createTempSync(
          'nix_startup_update_test_',
        );
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final apkBytes = List<int>.generate(16, (i) => i + 10);
        final apkSha = sha256.convert(apkBytes).toString();
        final launchedUrls = <Uri>[];
        final installedPaths = <String>[];

        final client = MockClient.streaming((request, bodyStream) async {
          if (request.url.toString() == AppUpdateService.releasesApiUrl) {
            final jsonBytes = utf8.encode(
              _sampleReleasesJson(
                apkSize: apkBytes.length,
                apkSha256: apkSha,
              ),
            );
            return http.StreamedResponse(
              Stream.value(jsonBytes),
              200,
              contentLength: jsonBytes.length,
            );
          }
          return http.StreamedResponse(
            Stream.value(apkBytes),
            200,
            contentLength: apkBytes.length,
          );
        });

        final service = AppUpdateService(
          client: client,
          supportedAbisProvider: () async => const ['arm64-v8a'],
          tempDirectoryProvider: () async => tempDir,
          urlLauncher: (uri) async {
            launchedUrls.add(uri);
            return true;
          },
          apkInstaller: (path) async {
            installedPaths.add(path);
            return ApkInstallOutcome.launched;
          },
        );

        await tester.pumpWidget(
          wrapWithE2EProviders(
            NavigationScreen(
              updateService: service,
              currentVersionOverride: '1.0.0',
              currentBuildNumberOverride: '1',
            ),
            e2eCtx,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Startup check automatically presents the update dialog with changelog & options.
        expect(find.text('Update Available'), findsOneWidget);
        expect(
          find.text('Smooth Miniplayer swipe gestures by @BawiCeu16'),
          findsOneWidget,
        );
        expect(find.text('Download in App'), findsOneWidget);
        expect(find.text('Go to Web'), findsOneWidget);

        // Selecting Download in App inside startup dialog downloads and launches installer.
        await tester.runAsync(() async {
          await tester.tap(find.text('Download in App'));
          await Future<void>.delayed(const Duration(milliseconds: 50));
        });
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));

        expect(installedPaths.length, 1);
        expect(
          File(installedPaths.single).readAsBytesSync(),
          apkBytes,
        );
        expect(find.text('Install APK Now'), findsOneWidget);

        // Selecting Go to Web dismisses dialog and launches GitHub Release page.
        await tester.tap(find.text('Go to Web'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(
          launchedUrls,
          [Uri.parse('https://github.com/BawiCeu16/nix/releases/tag/v1.2.0')],
        );
        expect(find.text('Update Available'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
