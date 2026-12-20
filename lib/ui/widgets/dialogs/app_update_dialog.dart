import 'package:flutter_remix/flutter_remix.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nix/services/app_update_controller.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/ui/widgets/dialogs/nix_dialog.dart';
import 'package:nix_design/nix_design.dart' hide NixDialog;

/// Shared structured release notes view used by both [showAppUpdateDialog]
/// and `AboutPage`, preserving all `New`, `Changes`, `Fixes`, and `Removed`
/// entries without truncating items.
class AppReleaseNotesView extends StatelessWidget {
  final AppReleaseNotes notes;

  const AppReleaseNotesView({
    super.key,
    required this.notes,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (notes.message != null && notes.message!.isNotEmpty) ...[
          Text(
            notes.message!,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w500,
              height: 1.35,
            ),
          ),
          if (notes.sections.isNotEmpty) const SizedBox(height: 10),
        ],
        for (var i = 0; i < notes.sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          Text(
            notes.sections[i].title,
            style: textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
          const SizedBox(height: 4),
          for (final item in notes.sections[i].items)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      item,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

/// Displays the GitHub Actions release update dialog offering both
/// in-app APK download/install and external browser handoff.
Future<void> showAppUpdateDialog(
  BuildContext hostContext, {
  required AppUpdateController controller,
}) async {
  final release = controller.availableUpdate;
  if (release == null || !hostContext.mounted) return;

  final asset = controller.recommendedAsset;
  final subtitleParts = <String>[
    'Latest v${release.version}',
    'Installed v${controller.version}',
    if (asset != null) asset.formattedSize,
  ];

  await NixDialog.show(
    context: hostContext,
    title: 'Update Available',
    subtitle: subtitleParts.join(' • '),
    children: [
      _AppUpdateDialogBody(
        hostContext: hostContext,
        controller: controller,
      ),
    ],
  );
}

class _AppUpdateDialogBody extends StatelessWidget {
  final BuildContext hostContext;
  final AppUpdateController controller;

  const _AppUpdateDialogBody({
    required this.hostContext,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: controller,
      builder: (dialogContext, _) {
        final release = controller.availableUpdate;
        if (release == null) return const SizedBox.shrink();

        final asset = controller.recommendedAsset;
        final notes = release.parsedNotes;
        final hasDisplayName = release.displayTitle != 'v${release.version}' &&
            release.displayTitle != 'Nix v${release.version}';

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasDisplayName) ...[
              Text(
                release.displayTitle,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
            ],
            if (asset != null) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    FlutterRemix.android_line,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      asset.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (!notes.isEmpty) ...[
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.45,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: AppReleaseNotesView(notes: notes),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (controller.isDownloadingUpdate) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: controller.downloadProgress,
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                controller.formattedDownloadProgress,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
            ] else if (controller.hasDownloadedApk) ...[
              Text(
                'APK downloaded and ready to install.',
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 10),
            ] else if (controller.updateError != null) ...[
              Text(
                controller.updateError!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 10),
            ],
            if (controller.isDownloadingUpdate)
              NixButton.tonal(
                onPressed: controller.cancelDownload,
                isExpanded: true,
                icon: const Icon(FlutterRemix.close_line, size: 18),
                child: const Text('Cancel Download'),
              )
            else
              NixButton.filled(
                onPressed: () =>
                    controller.downloadAndInstallUpdate(hostContext),
                isExpanded: true,
                icon: Icon(
                  controller.hasDownloadedApk
                      ? FlutterRemix.install_line
                      : FlutterRemix.download_2_line,
                  size: 18,
                ),
                child: Text(
                  controller.hasDownloadedApk
                      ? 'Install APK Now'
                      : 'Download in App',
                ),
              ),
            const SizedBox(height: 10),
            NixButton.tonal(
              onPressed: () {
                Navigator.of(dialogContext, rootNavigator: true).pop();
                controller.openUpdateOnWeb(hostContext);
              },
              isExpanded: true,
              icon: const Icon(FlutterRemix.external_link_line, size: 18),
              child: const Text('Go to Web'),
            ),
            const SizedBox(height: 6),
            NixButton.text(
              onPressed: () =>
                  Navigator.of(dialogContext, rootNavigator: true).pop(),
              isExpanded: true,
              child: Text(controller.isDownloadingUpdate ? 'Hide' : 'Later'),
            ),
          ],
        );
      },
    );
  }
}
