import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Semantic version parser and comparator supporting tags like `v1.2.3+14`
/// or `1.2.0-beta.1`.
class AppVersion implements Comparable<AppVersion> {
  final int major;
  final int minor;
  final int patch;
  final List<String> preRelease;
  final int? buildNumber;

  const AppVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.preRelease = const [],
    this.buildNumber,
  });

  String get displayVersion {
    final base = '$major.$minor.$patch';
    if (preRelease.isEmpty) return base;
    return '$base-${preRelease.join('.')}';
  }

  static AppVersion? tryParse(
    String raw, {
    String? fallbackBuildNumber,
  }) {
    var normalized = raw.trim();
    if (normalized.isEmpty) return null;
    if (normalized.startsWith('v') || normalized.startsWith('V')) {
      normalized = normalized.substring(1).trim();
    }
    if (normalized.isEmpty) return null;

    int? parsedBuild;
    final plusIndex = normalized.indexOf('+');
    if (plusIndex != -1) {
      final buildPart = normalized.substring(plusIndex + 1).trim();
      parsedBuild = int.tryParse(buildPart);
      normalized = normalized.substring(0, plusIndex);
    } else if (fallbackBuildNumber != null &&
        fallbackBuildNumber.trim().isNotEmpty) {
      parsedBuild = int.tryParse(fallbackBuildNumber.trim());
    }

    var preRelease = const <String>[];
    final dashIndex = normalized.indexOf('-');
    if (dashIndex != -1) {
      final prePart = normalized.substring(dashIndex + 1).trim();
      if (prePart.isNotEmpty) {
        preRelease = prePart
            .split('.')
            .where((segment) => segment.isNotEmpty)
            .toList(growable: false);
      }
      normalized = normalized.substring(0, dashIndex);
    }

    final segments = normalized.split('.');
    if (segments.isEmpty || segments.length > 3) return null;

    final major = int.tryParse(segments[0]);
    final minor = segments.length > 1 ? int.tryParse(segments[1]) : 0;
    final patch = segments.length > 2 ? int.tryParse(segments[2]) : 0;
    if (major == null || minor == null || patch == null) return null;
    if (major < 0 || minor < 0 || patch < 0) return null;

    return AppVersion(
      major: major,
      minor: minor,
      patch: patch,
      preRelease: preRelease,
      buildNumber: parsedBuild,
    );
  }

  bool isNewerThan(AppVersion other) => compareTo(other) > 0;

  @override
  int compareTo(AppVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    if (patch != other.patch) return patch.compareTo(other.patch);

    if (preRelease.isEmpty && other.preRelease.isNotEmpty) return 1;
    if (preRelease.isNotEmpty && other.preRelease.isEmpty) return -1;

    final len = preRelease.length < other.preRelease.length
        ? preRelease.length
        : other.preRelease.length;
    for (var i = 0; i < len; i++) {
      final a = preRelease[i];
      final b = other.preRelease[i];
      if (a == b) continue;

      final aNum = int.tryParse(a);
      final bNum = int.tryParse(b);
      if (aNum != null && bNum != null) {
        return aNum.compareTo(bNum);
      }
      if (aNum != null && bNum == null) return -1;
      if (aNum == null && bNum != null) return 1;
      return a.compareTo(b);
    }

    if (preRelease.length != other.preRelease.length) {
      return preRelease.length.compareTo(other.preRelease.length);
    }

    if (buildNumber != null && other.buildNumber != null) {
      return buildNumber!.compareTo(other.buildNumber!);
    }

    return 0;
  }

  @override
  bool operator ==(Object other) {
    return other is AppVersion && compareTo(other) == 0;
  }

  @override
  int get hashCode => Object.hash(
        major,
        minor,
        patch,
        Object.hashAll(preRelease),
        buildNumber,
      );
}

/// Downloadable asset attached to a GitHub Release.
class AppReleaseAsset {
  final String name;
  final String downloadUrl;
  final int sizeBytes;
  final String contentType;
  final String? sha256Digest;

  const AppReleaseAsset({
    required this.name,
    required this.downloadUrl,
    required this.sizeBytes,
    required this.contentType,
    this.sha256Digest,
  });

  static final RegExp _sha256Pattern = RegExp(
    r'^(?:sha256:)?([0-9a-fA-F]{64})$',
  );

  static String? normalizeSha256(String? raw) {
    if (raw == null) return null;
    final match = _sha256Pattern.firstMatch(raw.trim());
    return match?.group(1)?.toLowerCase();
  }

  AppReleaseAsset copyWith({String? sha256Digest}) {
    return AppReleaseAsset(
      name: name,
      downloadUrl: downloadUrl,
      sizeBytes: sizeBytes,
      contentType: contentType,
      sha256Digest: sha256Digest ?? this.sha256Digest,
    );
  }

  factory AppReleaseAsset.fromJson(Map<String, dynamic> json) {
    return AppReleaseAsset(
      name: (json['name'] as String?) ?? '',
      downloadUrl: (json['browser_download_url'] as String?) ?? '',
      sizeBytes: (json['size'] as num?)?.toInt() ?? 0,
      contentType: (json['content_type'] as String?) ?? '',
      sha256Digest: normalizeSha256(json['digest'] as String?),
    );
  }

  bool get isApk {
    final lowerName = name.toLowerCase();
    return lowerName.endsWith('.apk') ||
        contentType == 'application/vnd.android.package-archive';
  }

  bool get isUniversalApk =>
      isApk && name.toLowerCase().contains('universal');

  String get formattedSize {
    if (sizeBytes <= 0) return 'Unknown size';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = sizeBytes.toDouble();
    var unitIndex = 0;
    while (value >= 1024 && unitIndex < units.length - 1) {
      value /= 1024;
      unitIndex++;
    }
    final formatted = unitIndex >= 2
        ? value.toStringAsFixed(1)
        : value.toStringAsFixed(0);
    return '$formatted ${units[unitIndex]}';
  }
}

/// Categorized section inside structured release notes (e.g. `New`, `Fixes`).
class AppReleaseNoteSection {
  final String title;
  final List<String> items;

  const AppReleaseNoteSection({
    required this.title,
    required this.items,
  });
}

/// Structured changelog matching the Nix release notes format (`Update Name`,
/// `Message`, and uncapped `New` / `Changes` / `Fixes` / `Removed` sections),
/// with clean fallback to GitHub auto-generated release bullets.
class AppReleaseNotes {
  final String? updateName;
  final String? message;
  final List<AppReleaseNoteSection> sections;

  const AppReleaseNotes({
    this.updateName,
    this.message,
    this.sections = const [],
  });

  bool get isEmpty =>
      (message == null || message!.isEmpty) && sections.isEmpty;

  List<String> get allItems => [
    for (final section in sections) ...section.items,
  ];

  static final RegExp _updateNamePattern = RegExp(
    r'^(?:\*\*)?Update Name(?:\*\*)?\s*:\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _messagePattern = RegExp(
    r'^(?:\*\*)?Message(?:\*\*)?\s*:\s*(.+)$',
    caseSensitive: false,
  );
  static final RegExp _structuredSectionPattern = RegExp(
    r'^(?:#+\s*)?(?:\*\*)?(New|Changes|Fixes|Removed)(?:\*\*)?\s*:?\s*$',
    caseSensitive: false,
  );
  static final RegExp _downloadLinePattern = RegExp(
    r'\.(apk|aab)\b|SHA256SUMS\.txt',
    caseSensitive: false,
  );

  static String _cleanLine(String input) {
    var line = input.trim();
    line = line.replaceAllMapped(
      RegExp(r'\*\*([^*]+)\*\*'),
      (match) => match.group(1) ?? '',
    );
    line = line.replaceAll('`', '');
    // Strip trailing PR / commit URL noise like "by @user in https://..."
    line = line.replaceAll(RegExp(r'\s+in\s+https?://\S+$'), '');
    return line.trim();
  }

  static String _normalizeSectionTitle(String raw) {
    switch (raw.toLowerCase()) {
      case 'new':
        return 'New';
      case 'changes':
        return 'Changes';
      case 'fixes':
        return 'Fixes';
      case 'removed':
        return 'Removed';
      default:
        return raw;
    }
  }

  static AppReleaseNotes parse(String body) {
    if (body.trim().isEmpty) return const AppReleaseNotes();

    String? updateName;
    String? message;
    final structuredBuckets = <String, List<String>>{};
    final fallbackBullets = <String>[];
    final fallbackTextLines = <String>[];

    String? activeSection;
    var inDownloadsSection = false;
    final lines = body.replaceAll('\r\n', '\n').split('\n');

    for (final rawLine in lines) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;

      final strippedLine = _cleanLine(trimmed);

      final nameMatch = _updateNamePattern.firstMatch(strippedLine);
      if (nameMatch != null) {
        inDownloadsSection = false;
        activeSection = null;
        final parsed = _cleanLine(nameMatch.group(1) ?? '');
        if (parsed.isNotEmpty) updateName = parsed;
        continue;
      }

      final msgMatch = _messagePattern.firstMatch(strippedLine);
      if (msgMatch != null) {
        inDownloadsSection = false;
        activeSection = null;
        final parsed = _cleanLine(msgMatch.group(1) ?? '');
        if (parsed.isNotEmpty) message = parsed;
        continue;
      }

      final sectionMatch = _structuredSectionPattern.firstMatch(strippedLine);
      if (sectionMatch != null) {
        inDownloadsSection = false;
        activeSection = _normalizeSectionTitle(sectionMatch.group(1) ?? '');
        structuredBuckets.putIfAbsent(activeSection, () => <String>[]);
        continue;
      }

      if (trimmed.startsWith('#')) {
        final heading = _cleanLine(trimmed.replaceFirst(RegExp(r'^#+\s*'), ''));
        inDownloadsSection = heading.toLowerCase() == 'downloads';
        activeSection = null;
        continue;
      }

      if (inDownloadsSection) continue;

      if (trimmed.startsWith('- ') || trimmed.startsWith('* ')) {
        final cleanedBullet = _cleanLine(trimmed.substring(2));
        if (cleanedBullet.isEmpty || _downloadLinePattern.hasMatch(cleanedBullet)) {
          continue;
        }
        if (activeSection != null) {
          structuredBuckets
              .putIfAbsent(activeSection, () => <String>[])
              .add(cleanedBullet);
        } else {
          fallbackBullets.add(cleanedBullet);
        }
        continue;
      }

      if (!_downloadLinePattern.hasMatch(strippedLine) &&
          !strippedLine.startsWith('http')) {
        fallbackTextLines.add(strippedLine);
      }
    }

    const canonicalOrder = ['New', 'Changes', 'Fixes', 'Removed'];
    final sections = <AppReleaseNoteSection>[
      for (final title in canonicalOrder)
        if ((structuredBuckets[title]?.isNotEmpty ?? false))
          AppReleaseNoteSection(
            title: title,
            items: List<String>.unmodifiable(structuredBuckets[title]!),
          ),
    ];

    if (sections.isEmpty && fallbackBullets.isNotEmpty) {
      sections.add(
        AppReleaseNoteSection(
          title: "What's New",
          items: List<String>.unmodifiable(fallbackBullets),
        ),
      );
    } else if (sections.isEmpty &&
        fallbackTextLines.isNotEmpty &&
        (message == null || message.isEmpty)) {
      sections.add(
        AppReleaseNoteSection(
          title: 'Release Notes',
          items: List<String>.unmodifiable(fallbackTextLines),
        ),
      );
    }

    return AppReleaseNotes(
      updateName: updateName,
      message: message,
      sections: List<AppReleaseNoteSection>.unmodifiable(sections),
    );
  }
}

/// Parsed GitHub Release metadata published by GitHub Actions.
class AppReleaseInfo {
  final String tagName;
  final String name;
  final String? buildNumber;
  final String htmlUrl;
  final String body;
  final bool isPrerelease;
  final DateTime? publishedAt;
  final List<AppReleaseAsset> assets;
  final AppVersion parsedVersion;
  final AppReleaseNotes? _parsedNotes;

  const AppReleaseInfo({
    required this.tagName,
    required this.name,
    required this.buildNumber,
    required this.htmlUrl,
    required this.body,
    required this.isPrerelease,
    required this.publishedAt,
    required this.assets,
    required this.parsedVersion,
    AppReleaseNotes? parsedNotes,
  }) : _parsedNotes = parsedNotes;

  String get version => parsedVersion.displayVersion;

  AppReleaseNotes get parsedNotes => _parsedNotes ?? AppReleaseNotes.parse(body);

  String get displayTitle {
    final customName = parsedNotes.updateName;
    if (customName != null && customName.isNotEmpty) return customName;
    return name;
  }

  static final RegExp _bodyBuildPattern = RegExp(
    r'\(Build\s+(\d+)\)',
    caseSensitive: false,
  );

  static AppReleaseInfo? fromJson(Map<String, dynamic> json) {
    if (json['draft'] == true) return null;

    final tagName = (json['tag_name'] as String?)?.trim() ?? '';
    final htmlUrl = (json['html_url'] as String?)?.trim() ?? '';
    final body = (json['body'] as String?) ?? '';
    if (tagName.isEmpty || htmlUrl.isEmpty) return null;

    String? bodyBuild;
    final buildMatch = _bodyBuildPattern.firstMatch(body);
    if (buildMatch != null) {
      bodyBuild = buildMatch.group(1);
    }

    final parsedVersion = AppVersion.tryParse(
      tagName,
      fallbackBuildNumber: bodyBuild,
    );
    if (parsedVersion == null) return null;

    final rawAssets = (json['assets'] as List<dynamic>?) ?? const [];
    final assets = rawAssets
        .whereType<Map<String, dynamic>>()
        .map(AppReleaseAsset.fromJson)
        .where((asset) => asset.name.isNotEmpty && asset.downloadUrl.isNotEmpty)
        .toList(growable: false);

    final publishedRaw = json['published_at'] as String?;
    final parsedNotes = AppReleaseNotes.parse(body);

    return AppReleaseInfo(
      tagName: tagName,
      name: ((json['name'] as String?)?.trim().isNotEmpty ?? false)
          ? (json['name'] as String).trim()
          : tagName,
      buildNumber: parsedVersion.buildNumber?.toString() ?? bodyBuild,
      htmlUrl: htmlUrl,
      body: body,
      isPrerelease: json['prerelease'] == true,
      publishedAt: publishedRaw != null ? DateTime.tryParse(publishedRaw) : null,
      assets: assets,
      parsedVersion: parsedVersion,
      parsedNotes: parsedNotes,
    );
  }

  /// Selects the most appropriate Android APK for the current device ABIs.
  AppReleaseAsset? selectBestApkAsset(List<String> deviceAbis) {
    final apks = assets.where((asset) => asset.isApk).toList(growable: false);
    if (apks.isEmpty) return null;

    for (final abi in deviceAbis) {
      final token = abi.trim().toLowerCase();
      if (token.isEmpty) continue;
      final tokenPattern = RegExp(
        '(^|[-_.])${RegExp.escape(token)}\\.apk\$',
      );
      for (final asset in apks) {
        if (tokenPattern.hasMatch(asset.name.toLowerCase())) {
          return asset;
        }
      }
    }

    for (final asset in apks) {
      if (asset.isUniversalApk) return asset;
    }

    return apks.first;
  }

  String? get formattedReleaseDate {
    final date = publishedAt?.toLocal();
    if (date == null) return null;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  /// Returns all changelog items cleanly in order without truncating entries.
  List<String> get changelogHighlights => parsedNotes.allItems;
}

class AppUpdateCheckResult {
  final AppReleaseInfo? latestRelease;
  final AppReleaseAsset? recommendedAsset;
  final bool hasUpdate;
  final String currentVersion;
  final String? currentBuildNumber;

  const AppUpdateCheckResult({
    required this.latestRelease,
    required this.recommendedAsset,
    required this.hasUpdate,
    required this.currentVersion,
    this.currentBuildNumber,
  });
}

enum ApkInstallOutcome { launched, permissionRequired }

class AppUpdateCancelledException implements Exception {
  const AppUpdateCancelledException();
}

class AppUpdateException implements Exception {
  final String message;

  const AppUpdateException(this.message);

  @override
  String toString() => message;
}

/// Checks GitHub Actions releases for `BawiCeu16/nix`, downloads matching APKs
/// in-app with streaming progress, or hands off to the web release page.
class AppUpdateService {
  static const String repoOwner = 'BawiCeu16';
  static const String repoName = 'nix';
  static const String releasesApiUrl =
      'https://api.github.com/repos/$repoOwner/$repoName/releases?per_page=10';
  static const String releasesWebUrl =
      'https://github.com/$repoOwner/$repoName/releases';

  static const MethodChannel _channel = MethodChannel('com.c.nix/app_updater');
  static const Set<String> _trustedDownloadHosts = {
    'github.com',
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
    'github-releases.githubusercontent.com',
  };

  final http.Client _client;
  final bool _ownsClient;
  final Future<List<String>> Function()? _supportedAbisProvider;
  final Future<Directory> Function()? _tempDirectoryProvider;
  final Future<ApkInstallOutcome> Function(String filePath)? _apkInstaller;
  final Future<bool> Function(Uri uri)? _urlLauncher;

  AppUpdateService({
    http.Client? client,
    Future<List<String>> Function()? supportedAbisProvider,
    Future<Directory> Function()? tempDirectoryProvider,
    Future<ApkInstallOutcome> Function(String filePath)? apkInstaller,
    Future<bool> Function(Uri uri)? urlLauncher,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _supportedAbisProvider = supportedAbisProvider,
        _tempDirectoryProvider = tempDirectoryProvider,
        _apkInstaller = apkInstaller,
        _urlLauncher = urlLauncher;

  static bool isTrustedGitHubWebUrl(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    if (uri.host.toLowerCase() != 'github.com') return false;
    const prefix = '/$repoOwner/$repoName';
    return uri.path == prefix || uri.path.startsWith('$prefix/');
  }

  static bool isTrustedDownloadUrl(Uri uri) {
    if (uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.toLowerCase();
    if (!_trustedDownloadHosts.contains(host)) return false;
    if (host == 'github.com') {
      return uri.path.startsWith('/$repoOwner/$repoName/releases/');
    }
    return true;
  }

  static Map<String, String> parseSha256Sums(String body) {
    final map = <String, String>{};
    final linePattern = RegExp(r'^([0-9a-fA-F]{64})\s+\*?(.+)$');
    for (final rawLine in body.replaceAll('\r\n', '\n').split('\n')) {
      final match = linePattern.firstMatch(rawLine.trim());
      if (match == null) continue;
      final digest = match.group(1)!.toLowerCase();
      final fileName = match.group(2)!.trim();
      if (fileName.isNotEmpty) {
        map[fileName] = digest;
      }
    }
    return map;
  }

  Future<String?> _resolveChecksumFromSumsAsset(
    AppReleaseInfo release,
    AppReleaseAsset targetAsset,
  ) async {
    AppReleaseAsset? sumsAsset;
    for (final asset in release.assets) {
      if (asset.name == 'SHA256SUMS.txt') {
        sumsAsset = asset;
        break;
      }
    }
    if (sumsAsset == null) return null;

    final sumsUri = Uri.tryParse(sumsAsset.downloadUrl);
    if (sumsUri == null || !isTrustedDownloadUrl(sumsUri)) return null;

    try {
      final sumsResp = await _client
          .get(
            sumsUri,
            headers: const {'User-Agent': 'nix-app-updater'},
          )
          .timeout(const Duration(seconds: 10));
      if (sumsResp.statusCode >= 200 && sumsResp.statusCode < 300) {
        final checksums = parseSha256Sums(utf8.decode(sumsResp.bodyBytes));
        return checksums[targetAsset.name];
      }
    } catch (_) {
      // Ignore fallback checksum fetch failures; download will enforce requirements.
    }
    return null;
  }

  Future<List<String>> getSupportedAbis() async {
    if (_supportedAbisProvider != null) {
      return _supportedAbisProvider();
    }
    if (kIsWeb || !Platform.isAndroid) {
      return const [];
    }
    try {
      final result = await _channel.invokeListMethod<String>('getSupportedAbis');
      return result ?? const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<AppUpdateCheckResult> checkForUpdates({
    required String currentVersion,
    String? currentBuildNumber,
    bool includePrereleases = true,
  }) async {
    final currentParsed = AppVersion.tryParse(
      currentVersion,
      fallbackBuildNumber: currentBuildNumber,
    );
    if (currentParsed == null) {
      throw AppUpdateException('Invalid current version format: $currentVersion');
    }

    late final http.Response response;
    try {
      response = await _client
          .get(
            Uri.parse(releasesApiUrl),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'X-GitHub-Api-Version': '2022-11-28',
              'User-Agent': 'nix-app-updater',
            },
          )
          .timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const AppUpdateException(
        'Timed out while checking GitHub releases.',
      );
    } on SocketException {
      throw const AppUpdateException(
        'Unable to reach GitHub. Check your internet connection.',
      );
    } on http.ClientException catch (e) {
      throw AppUpdateException('Network error: ${e.message}');
    }

    if (response.statusCode == 403 || response.statusCode == 429) {
      throw const AppUpdateException(
        'GitHub API rate limit reached. Try again later or open Releases on the web.',
      );
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AppUpdateException(
        'GitHub returned HTTP ${response.statusCode} while checking updates.',
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List<dynamic>) {
      throw const AppUpdateException('Unexpected response from GitHub releases API.');
    }

    final releases = decoded
        .whereType<Map<String, dynamic>>()
        .map(AppReleaseInfo.fromJson)
        .whereType<AppReleaseInfo>()
        .where((release) => includePrereleases || !release.isPrerelease)
        .toList()
      ..sort((a, b) => b.parsedVersion.compareTo(a.parsedVersion));

    if (releases.isEmpty) {
      return AppUpdateCheckResult(
        latestRelease: null,
        recommendedAsset: null,
        hasUpdate: false,
        currentVersion: currentVersion,
        currentBuildNumber: currentBuildNumber,
      );
    }

    final latest = releases.first;
    final hasUpdate = latest.parsedVersion.isNewerThan(currentParsed);
    final abis = await getSupportedAbis();
    var recommendedAsset = latest.selectBestApkAsset(abis);
    if (hasUpdate &&
        recommendedAsset != null &&
        recommendedAsset.sha256Digest == null) {
      final resolvedDigest = await _resolveChecksumFromSumsAsset(
        latest,
        recommendedAsset,
      );
      if (resolvedDigest != null) {
        recommendedAsset = recommendedAsset.copyWith(
          sha256Digest: resolvedDigest,
        );
      }
    }

    return AppUpdateCheckResult(
      latestRelease: latest,
      recommendedAsset: recommendedAsset,
      hasUpdate: hasUpdate,
      currentVersion: currentVersion,
      currentBuildNumber: currentBuildNumber,
    );
  }

  /// Downloads [asset] into `<cache>/nix_updates/<asset.name>` while streaming
  /// byte progress to [onProgress] and verifying HTTPS origin + SHA-256 hash.
  Future<String> downloadApk(
    AppReleaseAsset asset, {
    required void Function(double? progress, int receivedBytes, int? totalBytes)
        onProgress,
    bool Function()? isCancelled,
  }) async {
    final downloadUri = Uri.tryParse(asset.downloadUrl);
    if (downloadUri == null || !isTrustedDownloadUrl(downloadUri)) {
      throw const AppUpdateException(
        'Security check failed: untrusted APK download URL.',
      );
    }

    final expectedSha256 = AppReleaseAsset.normalizeSha256(asset.sha256Digest);
    if (expectedSha256 == null) {
      throw const AppUpdateException(
        'Security check failed: release asset is missing a SHA-256 checksum.',
      );
    }

    final tempRoot = _tempDirectoryProvider != null
        ? await _tempDirectoryProvider()
        : await getTemporaryDirectory();
    final updatesDir = Directory(
      '${tempRoot.path}${Platform.pathSeparator}nix_updates',
    );
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }

    // Remove stale previous installers/partial files to avoid cache bloat.
    await for (final entity in updatesDir.list()) {
      if (entity is File) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }

    final rawBaseName = asset.name.split(RegExp(r'[\\/]')).last;
    final safeFileName = rawBaseName.replaceAll(RegExp(r'[^\w.\-]'), '_');
    if (safeFileName.isEmpty ||
        safeFileName == '.' ||
        safeFileName == '..' ||
        !safeFileName.toLowerCase().endsWith('.apk')) {
      throw const AppUpdateException('Invalid release APK filename.');
    }
    final targetFile = File(
      '${updatesDir.path}${Platform.pathSeparator}$safeFileName',
    );
    final partFile = File('${targetFile.path}.part');

    if (await partFile.exists()) {
      await partFile.delete();
    }

    final request = http.Request('GET', downloadUri)
      ..headers.addAll(const {
        'Accept': 'application/octet-stream',
        'User-Agent': 'nix-app-updater',
      });

    late final http.StreamedResponse streamedResponse;
    try {
      streamedResponse = await _client
          .send(request)
          .timeout(const Duration(seconds: 30));
    } on TimeoutException {
      throw const AppUpdateException('Download connection timed out.');
    } on SocketException {
      throw const AppUpdateException(
        'Network connection lost while starting APK download.',
      );
    } on http.ClientException catch (e) {
      throw AppUpdateException('Download failed: ${e.message}');
    }

    final finalUri = streamedResponse.request?.url;
    if (finalUri != null && !isTrustedDownloadUrl(finalUri)) {
      throw const AppUpdateException(
        'Security check failed: redirect pointed to an untrusted host.',
      );
    }

    if (streamedResponse.statusCode < 200 || streamedResponse.statusCode >= 300) {
      throw AppUpdateException(
        'Failed to download APK (HTTP ${streamedResponse.statusCode}).',
      );
    }

    final headerTotal = streamedResponse.contentLength;
    final totalBytes = (headerTotal != null && headerTotal > 0)
        ? headerTotal
        : (asset.sizeBytes > 0 ? asset.sizeBytes : null);

    var receivedBytes = 0;
    final sink = partFile.openWrite();
    final digestAccumulator = _DigestAccumulator();
    final hashSink = sha256.startChunkedConversion(digestAccumulator);
    var keepPartFile = false;

    try {
      onProgress(totalBytes != null ? 0.0 : null, 0, totalBytes);
      await for (final chunk in streamedResponse.stream) {
        if (isCancelled?.call() ?? false) {
          throw const AppUpdateCancelledException();
        }
        sink.add(chunk);
        hashSink.add(chunk);
        receivedBytes += chunk.length;
        final progress = (totalBytes != null && totalBytes > 0)
            ? (receivedBytes / totalBytes).clamp(0.0, 1.0)
            : null;
        onProgress(progress, receivedBytes, totalBytes);
      }

      if (isCancelled?.call() ?? false) {
        throw const AppUpdateCancelledException();
      }

      hashSink.close();
      await sink.flush();
      await sink.close();

      if (receivedBytes <= 0) {
        throw const AppUpdateException('Downloaded APK file was empty.');
      }

      if (asset.sizeBytes > 0 && receivedBytes != asset.sizeBytes) {
        throw AppUpdateException(
          'Incomplete APK download ($receivedBytes of ${asset.sizeBytes} bytes).',
        );
      }

      final computedSha256 = digestAccumulator.value?.toString().toLowerCase();
      if (computedSha256 == null || computedSha256 != expectedSha256) {
        throw const AppUpdateException(
          'Security check failed: downloaded APK checksum mismatch.',
        );
      }

      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await partFile.rename(targetFile.path);
      keepPartFile = true;
      return targetFile.path;
    } catch (e) {
      try {
        await sink.close();
      } catch (_) {}
      if (!keepPartFile && await partFile.exists()) {
        await partFile.delete();
      }
      rethrow;
    }
  }

  Future<ApkInstallOutcome> installApk(String filePath) async {
    if (_apkInstaller != null) {
      return _apkInstaller(filePath);
    }
    if (kIsWeb || !Platform.isAndroid) {
      throw const AppUpdateException(
        'Direct APK installation is only supported on Android.',
      );
    }

    try {
      final result = await _channel.invokeMethod<String>(
        'installApk',
        {'path': filePath},
      );
      if (result == 'permission_required') {
        return ApkInstallOutcome.permissionRequired;
      }
      return ApkInstallOutcome.launched;
    } on PlatformException catch (e) {
      throw AppUpdateException(
        e.message ?? 'Unable to open Android package installer.',
      );
    } on MissingPluginException {
      throw const AppUpdateException(
        'Native APK installer is unavailable on this build.',
      );
    }
  }

  Future<bool> openReleaseInBrowser(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !isTrustedGitHubWebUrl(uri)) {
      return false;
    }

    if (_urlLauncher != null) {
      return _urlLauncher(uri);
    }

    final launchedExternal = await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
    if (launchedExternal) return true;
    return launchUrl(uri, mode: LaunchMode.platformDefault);
  }

  void dispose() {
    if (_ownsClient) {
      _client.close();
    }
  }
}

class _DigestAccumulator implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}
