import 'package:flutter_remix/flutter_remix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nix/providers/settings_provider.dart';
import 'package:nix/services/app_update_controller.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/services/snackbar_service.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutPageController extends ChangeNotifier {
  final AppUpdateController updateController;
  bool _disposed = false;

  AboutPageController({AppUpdateService? updateService})
      : updateController = AppUpdateController(updateService: updateService) {
    updateController.addListener(_onUpdateStateChanged);
  }

  void _onUpdateStateChanged() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  String get version => updateController.version;
  String? get buildNumber => updateController.buildNumber;
  bool get isCheckingForUpdate => updateController.isCheckingForUpdate;
  bool get isDownloadingUpdate => updateController.isDownloadingUpdate;
  double? get downloadProgress => updateController.downloadProgress;
  int get downloadedBytes => updateController.downloadedBytes;
  int? get totalBytes => updateController.totalBytes;
  AppUpdateCheckResult? get updateResult => updateController.updateResult;
  String? get downloadedApkPath => updateController.downloadedApkPath;
  String? get updateError => updateController.updateError;
  AppReleaseInfo? get availableUpdate => updateController.availableUpdate;
  AppReleaseAsset? get recommendedAsset => updateController.recommendedAsset;
  bool get hasDownloadedApk => updateController.hasDownloadedApk;
  String get formattedDownloadProgress =>
      updateController.formattedDownloadProgress;

  Future<void> initPackageInfo({
    String? overrideVersion,
    String? overrideBuildNumber,
  }) async {
    await updateController.initPackageInfo(
      overrideVersion: overrideVersion,
      overrideBuildNumber: overrideBuildNumber,
    );
  }

  Future<void> checkForUpdate(
    BuildContext context, {
    bool showDialogOnUpdate = true,
  }) async {
    await updateController.checkForUpdate(
      context,
      showDialogOnUpdate: showDialogOnUpdate,
    );
  }

  Future<void> openUpdateOnWeb(BuildContext context) async {
    await updateController.openUpdateOnWeb(context);
  }

  Future<void> downloadAndInstallUpdate(BuildContext context) async {
    await updateController.downloadAndInstallUpdate(context);
  }

  void cancelDownload() => updateController.cancelDownload();

  Future<void> installDownloadedUpdate(BuildContext context) async {
    await updateController.installDownloadedUpdate(context);
  }

  void showUpdateOptionsDialog(BuildContext context) {
    updateController.showUpdateOptionsDialog(context);
  }

  Future<void> launchURL(BuildContext context, String url) async {
    try {
      final Uri uri = Uri.parse(url);
      if (!await launchUrl(uri, mode: LaunchMode.platformDefault)) {
        throw 'Could not launch $url';
      }
    } catch (e) {
      if (context.mounted) {
        context.showErrorSnackBar('Error opening link: $url');
      }
    }
  }

  void showResetDialog(BuildContext context) {
    final settings = context.read<SettingsProvider>();
    NixDialog.show(
      context: context,
      title: 'Reset to Defaults',
      children: [
        NixGroupedSection(
          children: [
            buildNixCardItem(
              context,
              title: 'Reset Everything',
              icon: FlutterRemix.restart_line,
              onTap: () {
                settings.resetToDefaults();
                Navigator.of(context, rootNavigator: true).pop();
              },
            ),
          ],
        ),
      ],
    );
  }

  @override
  void dispose() {
    _disposed = true;
    updateController.removeListener(_onUpdateStateChanged);
    updateController.dispose();
    super.dispose();
  }
}
