import 'package:material_ui/material_ui.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/widgets/dialogs/app_update_dialog.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Manages checking GitHub Actions releases, streaming APK downloads,
/// launching Android's installer, or opening the GitHub release page.
class AppUpdateController extends ChangeNotifier {
  final AppUpdateService _updateService;
  final bool _ownsUpdateService;

  String version = '1.0.0';
  String? buildNumber;
  bool isCheckingForUpdate = false;
  bool isDownloadingUpdate = false;
  double? downloadProgress;
  int downloadedBytes = 0;
  int? totalBytes;
  AppUpdateCheckResult? updateResult;
  String? downloadedApkPath;
  String? updateError;

  bool _downloadCancelled = false;
  bool _isDialogOpen = false;
  bool _disposed = false;
  DateTime _lastProgressNotify = DateTime.fromMillisecondsSinceEpoch(0);

  AppUpdateController({AppUpdateService? updateService})
      : _updateService = updateService ?? AppUpdateService(),
        _ownsUpdateService = updateService == null;

  AppReleaseInfo? get availableUpdate =>
      (updateResult?.hasUpdate ?? false) ? updateResult?.latestRelease : null;

  AppReleaseAsset? get recommendedAsset => updateResult?.recommendedAsset;

  bool get hasDownloadedApk => downloadedApkPath != null;

  String get formattedDownloadProgress {
    final downloadedLabel = formatBytes(downloadedBytes);
    final total = totalBytes;
    if (total != null && total > 0) {
      final percent = ((downloadedBytes / total) * 100)
          .clamp(0, 100)
          .toStringAsFixed(0);
      return '$percent% • $downloadedLabel / ${formatBytes(total)}';
    }
    if (downloadedBytes > 0) {
      return 'Downloading • $downloadedLabel';
    }
    return 'Starting download...';
  }

  /// Initializes [version] and [buildNumber] from overrides or platform info.
  ///
  /// Returns `true` if version info came from an override or `PackageInfo`, or
  /// `false` if `PackageInfo.fromPlatform()` was unavailable (for instance in
  /// unit tests that do not mock platform channels).
  Future<bool> initPackageInfo({
    String? overrideVersion,
    String? overrideBuildNumber,
  }) async {
    if (overrideVersion != null && overrideVersion.isNotEmpty) {
      version = overrideVersion;
      buildNumber = overrideBuildNumber;
      _safeNotify();
      return true;
    }

    try {
      final info = await PackageInfo.fromPlatform();
      if (_disposed) return false;
      version = info.version;
      buildNumber = info.buildNumber.isNotEmpty ? info.buildNumber : null;
      _safeNotify();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<AppUpdateCheckResult?> checkForUpdate(
    BuildContext context, {
    bool silent = false,
    bool showDialogOnUpdate = true,
  }) async {
    if (isCheckingForUpdate || isDownloadingUpdate) return null;

    isCheckingForUpdate = true;
    updateError = null;
    _safeNotify();

    try {
      final result = await _updateService.checkForUpdates(
        currentVersion: version,
        currentBuildNumber: buildNumber,
      );
      if (_disposed) return null;

      final previousTag = updateResult?.latestRelease?.tagName;
      updateResult = result;
      if (previousTag != result.latestRelease?.tagName) {
        downloadedApkPath = null;
      }

      if (result.hasUpdate && result.latestRelease != null) {
        isCheckingForUpdate = false;
        _safeNotify();
        final isRouteCurrent =
            !silent || (context.mounted && (ModalRoute.of(context)?.isCurrent ?? true));
        if (showDialogOnUpdate && context.mounted && isRouteCurrent) {
          await showUpdateOptionsDialog(context);
        }
      } else if (!silent && context.mounted) {
        if (result.latestRelease == null) {
          context.showInfoSnackBar('No published releases found on GitHub yet.');
        } else {
          context.showSuccessSnackBar('You are already on the latest version.');
        }
      }
      return result;
    } on AppUpdateException catch (e) {
      updateError = e.message;
      if (!silent && context.mounted) {
        context.showErrorSnackBar(e.message);
      }
    } catch (_) {
      updateError = 'Unable to check for updates right now.';
      if (!silent && context.mounted) {
        context.showErrorSnackBar(updateError!);
      }
    } finally {
      isCheckingForUpdate = false;
      _safeNotify();
    }
    return null;
  }

  Future<void> showUpdateOptionsDialog(BuildContext context) async {
    if (_isDialogOpen || availableUpdate == null || !context.mounted) return;
    _isDialogOpen = true;
    try {
      await showAppUpdateDialog(context, controller: this);
    } finally {
      _isDialogOpen = false;
    }
  }

  Future<void> openUpdateOnWeb(BuildContext context) async {
    final targetUrl =
        availableUpdate?.htmlUrl ?? AppUpdateService.releasesWebUrl;
    try {
      final opened = await _updateService.openReleaseInBrowser(targetUrl);
      if (!opened && context.mounted) {
        context.showErrorSnackBar('Could not open GitHub release page.');
      }
    } catch (_) {
      if (context.mounted) {
        context.showErrorSnackBar('Could not open GitHub release page.');
      }
    }
  }

  Future<void> downloadAndInstallUpdate(BuildContext context) async {
    if (isDownloadingUpdate) return;
    if (downloadedApkPath != null) {
      await installDownloadedUpdate(context);
      return;
    }

    final asset = recommendedAsset;
    if (asset == null) {
      if (context.mounted) {
        context.showInfoSnackBar(
          'No APK binary found on this release. Opening GitHub Releases...',
        );
        await openUpdateOnWeb(context);
      }
      return;
    }

    isDownloadingUpdate = true;
    _downloadCancelled = false;
    downloadProgress = asset.sizeBytes > 0 ? 0.0 : null;
    downloadedBytes = 0;
    totalBytes = asset.sizeBytes > 0 ? asset.sizeBytes : null;
    updateError = null;
    _lastProgressNotify = DateTime.fromMillisecondsSinceEpoch(0);
    _safeNotify();

    try {
      final filePath = await _updateService.downloadApk(
        asset,
        onProgress: (progress, received, total) {
          if (_disposed) return;
          downloadProgress = progress;
          downloadedBytes = received;
          totalBytes = total;

          final now = DateTime.now();
          if (received == 0 ||
              (total != null && received >= total) ||
              now.difference(_lastProgressNotify).inMilliseconds >= 80) {
            _lastProgressNotify = now;
            _safeNotify();
          }
        },
        isCancelled: () => _downloadCancelled || _disposed,
      );

      if (_disposed) return;
      downloadedApkPath = filePath;
      downloadProgress = 1.0;
      isDownloadingUpdate = false;
      _safeNotify();

      if (context.mounted) {
        await installDownloadedUpdate(context);
      }
    } on AppUpdateCancelledException {
      isDownloadingUpdate = false;
      downloadProgress = null;
      downloadedBytes = 0;
      totalBytes = null;
      _safeNotify();
      if (context.mounted) {
        context.showInfoSnackBar('Update download cancelled.');
      }
    } on AppUpdateException catch (e) {
      isDownloadingUpdate = false;
      downloadProgress = null;
      updateError = e.message;
      _safeNotify();
      if (context.mounted) {
        context.showErrorSnackBar(
          e.message,
          actionLabel: 'Go to Web',
          onAction: () => openUpdateOnWeb(context),
        );
      }
    } catch (_) {
      isDownloadingUpdate = false;
      downloadProgress = null;
      updateError = 'Failed to download APK update.';
      _safeNotify();
      if (context.mounted) {
        context.showErrorSnackBar(
          updateError!,
          actionLabel: 'Go to Web',
          onAction: () => openUpdateOnWeb(context),
        );
      }
    }
  }

  void cancelDownload() {
    if (!isDownloadingUpdate) return;
    _downloadCancelled = true;
    _safeNotify();
  }

  Future<void> installDownloadedUpdate(BuildContext context) async {
    final path = downloadedApkPath;
    if (path == null) return;

    try {
      final outcome = await _updateService.installApk(path);
      if (!context.mounted) return;
      if (outcome == ApkInstallOutcome.permissionRequired) {
        context.showInfoSnackBar(
          'Allow "Install unknown apps" for nix in Settings, then tap Install APK.',
        );
      }
    } on AppUpdateException catch (e) {
      if (context.mounted) {
        context.showErrorSnackBar(e.message);
      }
    } catch (_) {
      if (context.mounted) {
        context.showErrorSnackBar('Unable to start Android package installer.');
      }
    }
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const units = ['B', 'KB', 'MB', 'GB'];
    var value = bytes.toDouble();
    var idx = 0;
    while (value >= 1024 && idx < units.length - 1) {
      value /= 1024;
      idx++;
    }
    return '${value.toStringAsFixed(idx >= 2 ? 1 : 0)} ${units[idx]}';
  }

  void _safeNotify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _downloadCancelled = true;
    if (_ownsUpdateService) {
      _updateService.dispose();
    }
    super.dispose();
  }
}

