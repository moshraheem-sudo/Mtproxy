import 'package:flutter/material.dart';

import '../../i18n/app_strings.dart';
import '../../state/teleproxy_controller.dart';
import '../../theme/app_theme.dart';

/// Modal update dialog that follows the download lifecycle in real time.
class UpdateDialog extends StatelessWidget {
  final TeleProxyController controller;
  final AppStrings strings;

  const UpdateDialog({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final theme = Theme.of(context);
        final update = controller.availableUpdate;
        final latestVersion = update?.latestVersion ?? controller.appVersion;
        final latestBuild =
            update?.latestBuildNumber?.toString() ?? controller.appBuildNumber;
        final status = controller.downloadStatus;
        final downloading = status == 'downloading';
        final paused = status == 'paused';
        final error = status == 'error';
        final ready = controller.canInstallDownloadedUpdate;
        final sizeBytes =
            (update?.apkSizeBytes ?? 0) > 0
                ? update!.apkSizeBytes
                : (controller.totalBytes > 0 ? controller.totalBytes : null);

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: AppTheme.activePillGradient,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.system_update_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    strings.updateDialogTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest
                          .withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      children: [
                        Text(
                          strings.installedVersionLine(
                            controller.appVersion,
                            controller.appBuildNumber,
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontFamily: 'JetBrainsMono',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          strings.newVersionLine(latestVersion, latestBuild),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontFamily: 'JetBrainsMono',
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        if (sizeBytes != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            strings.updateSizeLabel(_formatBytes(sizeBytes)),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ),
                  if ((update?.releaseNotes ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        strings.updateWhatsNewLabel,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxHeight: 120),
                      child: SingleChildScrollView(
                        child: Text(
                          update!.releaseNotes!.trim(),
                          style: theme.textTheme.bodySmall?.copyWith(
                            height: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (downloading || paused) ...[
                    const SizedBox(height: 16),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: controller.downloadProgressFraction,
                        minHeight: 8,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _progressText(controller),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'JetBrainsMono',
                        fontSize: 12,
                      ),
                    ),
                    if (downloading &&
                        controller.downloadSpeedBytesPerSecond > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        strings.downloadSpeedLabel(
                          '${_formatBytes(controller.downloadSpeedBytesPerSecond)}/s',
                        ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                  if (error) ...[
                    const SizedBox(height: 14),
                    Text(
                      strings.updateErrorText(controller.downloadError),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (downloading || paused)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        if (downloading)
                          OutlinedButton.icon(
                            onPressed: controller.pauseUpdateDownload,
                            icon: const Icon(Icons.pause_rounded, size: 18),
                            label: Text(strings.pauseDownloadBtn),
                          )
                        else
                          FilledButton.tonalIcon(
                            onPressed: controller.resumeUpdateDownload,
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: Text(strings.resumeDownloadBtn),
                          ),
                        TextButton.icon(
                          onPressed: controller.cancelUpdateDownload,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: Text(strings.cancelDownloadBtn),
                        ),
                      ],
                    )
                  else if (ready)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: () async {
                            final opened = await controller.installDownloadedApk();
                            if (opened && context.mounted) {
                              Navigator.of(context).pop();
                            }
                          },
                          icon: const Icon(Icons.install_mobile_rounded, size: 18),
                          label: Text(strings.installUpdateBtn),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(strings.laterBtn),
                        ),
                      ],
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        FilledButton.icon(
                          onPressed: controller.downloadUpdate,
                          icon: const Icon(Icons.download_rounded, size: 18),
                          label: Text(
                            error
                                ? strings.retryDownloadBtn
                                : strings.downloadUpdateBtn,
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(strings.laterBtn),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _progressText(TeleProxyController controller) {
    final downloaded = _formatBytes(controller.downloadedBytes);
    if (controller.totalBytes <= 0) return downloaded;
    final total = _formatBytes(controller.totalBytes);
    final pct = (controller.downloadedBytes * 100 / controller.totalBytes)
        .toStringAsFixed(0);
    return '$downloaded / $total ($pct%)';
  }

  static String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    if (bytes >= 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }
}
