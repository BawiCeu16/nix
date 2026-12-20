import 'package:material_ui/material_ui.dart';
import 'package:nix/ui/controllers/padding_controller.dart';
import 'package:flutter_remix/flutter_remix.dart';
import 'package:nix/services/app_update_service.dart';
import 'package:nix/ui/widgets/common/nix_list_helpers.dart';
import 'package:nix/ui/widgets/common/nix_section_header.dart';
import 'package:nix/ui/widgets/common/nix_bottom_spacer.dart';
import 'package:nix/ui/widgets/dialogs/app_update_dialog.dart';
import 'package:nix/ui/screens/settings/controllers/about_controller.dart';
import 'package:nix_design/nix_design.dart';

class AboutPage extends StatefulWidget {
  final AppUpdateService? updateService;
  final String? currentVersion;
  final String? currentBuildNumber;

  const AboutPage({
    super.key,
    this.updateService,
    this.currentVersion,
    this.currentBuildNumber,
  });

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  late final AboutPageController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AboutPageController(updateService: widget.updateService)
      ..initPackageInfo(
        overrideVersion: widget.currentVersion,
        overrideBuildNumber: widget.currentBuildNumber,
      );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: colorScheme.surfaceContainer,
          appBar: AppBar(
            title: const Text('About'),
            centerTitle: true,
            scrolledUnderElevation: 0,
            backgroundColor: colorScheme.surfaceContainer,
            elevation: 0,
          ),
          body: PaddingController.centeredResponsiveBody(
            top: 8.0,
            bottom: 8.0,
            builder: (context, padding) => ListView(
              padding: padding,
            physics: const BouncingScrollPhysics(),
            children: [
              Center(
                child: Column(
                  children: [
                    const SizedBox(height: 24),
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(100),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Image.asset(
                            'assets/logo.png',
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              FlutterRemix.music_2_fill,
                              size: 50,
                              color: colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'nix',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                    ),
                    const SizedBox(height: 0),
                    Text(
                      'Version ${_controller.version}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: NixButton.filled(
                  onPressed: _controller.isCheckingForUpdate ||
                          _controller.isDownloadingUpdate
                      ? null
                      : () => _controller.checkForUpdate(context),
                  isLoading: _controller.isCheckingForUpdate,
                  isExpanded: true,
                  icon: _controller.isCheckingForUpdate
                      ? null
                      : const Icon(FlutterRemix.refresh_line, size: 18),
                  child: Text(
                    _controller.isCheckingForUpdate
                        ? 'Checking GitHub releases...'
                        : 'Check for update',
                  ),
                ),
              ),

              if (_controller.availableUpdate case final release?) ...[
                const SizedBox(height: 16),
                _buildUpdateCard(context, colorScheme, release),
              ],

              const SizedBox(height: 24),

              const NixSectionHeader(title: 'Developer', topPadding: 24),
              NixGroupedSection(
                children: [
                  buildNixCardItem(
                    context,
                    title: 'Bawiceu',
                    subtitle: 'Developer & Designer',
                    icon: FlutterRemix.user_4_line,
                    onTap: () => _controller.launchURL(
                      context,
                      'https://bawiceu16.github.io/bawiceu.dev/',
                    ),
                  ),
                ],
              ),

              const NixSectionHeader(
                title: 'Support & Community',
                topPadding: 24,
              ),
              NixGroupedSection(
                children: [
                  buildNixCardItem(
                    context,
                    title: 'Source Code',
                    icon: FlutterRemix.code_line,
                    onTap: () => _controller.launchURL(
                      context,
                      'https://github.com/BawiCeu16/nix',
                    ),
                  ),
                  buildNixCardItem(
                    context,
                    title: 'Telegram',
                    icon: FlutterRemix.telegram_line,
                    onTap: () => _controller.launchURL(
                      context,
                      'https://t.me/bawiceuapp',
                    ),
                  ),
                  buildNixCardItem(
                    context,
                    title: 'Report a Bug',
                    icon: FlutterRemix.bug_2_line,
                    onTap: () => _controller.launchURL(
                      context,
                      'mailto:bawiceu1428@gmail.com',
                    ),
                  ),
                ],
              ),

              const NixSectionHeader(title: 'Legal & Tools', topPadding: 24),
              NixGroupedSection(
                children: [
                  buildNixCardItem(
                    context,
                    title: 'Licenses',
                    icon: FlutterRemix.scales_3_line,
                    onTap: () => showLicensePage(
                      context: context,
                      applicationName: 'nix',
                      applicationVersion: _controller.version,
                    ),
                  ),
                  buildNixCardItem(
                    context,
                    title: 'Reset to Defaults',
                    icon: FlutterRemix.refresh_line,
                    onTap: () => _controller.showResetDialog(context),
                  ),
                ],
              ),

              const NixBottomSpacer(),
            ],
          ),
          ),
        );
      },
    );
  }

  Widget _buildUpdateCard(
    BuildContext context,
    ColorScheme colorScheme,
    AppReleaseInfo release,
  ) {
    final asset = _controller.recommendedAsset;
    final notes = release.parsedNotes;

    return NixExpandable.update(
      initiallyExpanded: true,
      title: Text(
        release.displayTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitleText: asset != null ? asset.name : release.name,
      version: 'v${release.version}',
      currentVersion: 'v${_controller.version}',
      buildNumber: release.buildNumber,
      releaseDate: release.formattedReleaseDate,
      fileSize: asset?.formattedSize,
      badgeText: release.isPrerelease ? 'Beta' : 'New',
      isUpdating: _controller.isDownloadingUpdate,
      progress: _controller.downloadProgress,
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_controller.isDownloadingUpdate) ...[
            Text(
              _controller.formattedDownloadProgress,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
          ] else if (_controller.hasDownloadedApk) ...[
            Text(
              'APK downloaded and ready to install.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_controller.isDownloadingUpdate) ...[
            NixButton.tonal(
              size: NixSize.small,
              isExpanded: true,
              icon: const Icon(FlutterRemix.close_line, size: 16),
              onPressed: _controller.cancelDownload,
              child: const Text('Cancel Download'),
            ),
          ] else ...[
            NixButton.filled(
              size: NixSize.small,
              isExpanded: true,
              icon: Icon(
                _controller.hasDownloadedApk
                    ? FlutterRemix.install_line
                    : FlutterRemix.download_2_line,
                size: 16,
              ),
              onPressed: () => _controller.downloadAndInstallUpdate(context),
              child: Text(
                _controller.hasDownloadedApk
                    ? 'Install APK'
                    : 'Download in App',
              ),
            ),
          ],
          const SizedBox(height: 8),
          NixButton.outlined(
            size: NixSize.small,
            isExpanded: true,
            icon: const Icon(FlutterRemix.external_link_line, size: 16),
            onPressed: () => _controller.openUpdateOnWeb(context),
            child: const Text('Go to Web'),
          ),
        ],
      ),
      children: [
        if (!notes.isEmpty) AppReleaseNotesView(notes: notes),
      ],
    );
  }
}
