import 'package:flutter/material.dart';

import '../../data/settings_store.dart';
import '../../i18n/app_strings.dart';
import '../../state/teleproxy_controller.dart';
import '../../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  final TeleProxyController controller;
  final AppStrings strings;

  const SettingsScreen({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  String _formatCheckTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')} $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = widget.controller;
    final strings = widget.strings;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final update = controller.availableUpdate;
    final hasUpdate = update?.isUpdateAvailable == true;
    final canDownloadUpdate = hasUpdate && update?.apkAssetUrl != null;
    final updateStatus = controller.updateStatus;
    final updateStatusText = switch (updateStatus) {
      AppUpdateStatus.idle => strings.notCheckedYet,
      AppUpdateStatus.checking => strings.checkingUpdatesText,
      AppUpdateStatus.upToDate => strings.upToDateText,
      AppUpdateStatus.updateAvailable => strings.updateAvailableText(
        update == null
            ? controller.appVersion
            : update.latestBuildNumber == null
            ? update.latestVersion
            : '${update.latestVersion}+${update.latestBuildNumber}',
      ),
      AppUpdateStatus.error => strings.updateCheckFailedText,
      AppUpdateStatus.downloading => strings.downloadingUpdateLabel,
    };

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppTheme.tealPrimary.withValues(alpha: 0.22)
                        : AppTheme.mintSoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    Icons.settings_outlined,
                    color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        strings.settingsHeader,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        strings.settingsSubtitle,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Language & Theme Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.language_rounded,
                          size: 20,
                          color: isDark
                              ? AppTheme.tealBright
                              : AppTheme.tealPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.languageSectionTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _PillSelector<AppLanguage>(
                      selected: controller.language,
                      isDark: isDark,
                      items: const [
                        _PillOption(
                          value: AppLanguage.arabic,
                          label: 'العربية',
                        ),
                        _PillOption(
                          value: AppLanguage.english,
                          label: 'English',
                        ),
                      ],
                      onSelected: controller.setLanguage,
                    ),
                    const SizedBox(height: 16),
                    Divider(
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Icon(
                          Icons.palette_outlined,
                          size: 20,
                          color: isDark
                              ? AppTheme.tealBright
                              : AppTheme.tealPrimary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            strings.themeSectionTitle,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _PillSelector<AppThemeMode>(
                      selected: controller.themeMode,
                      isDark: isDark,
                      items: [
                        _PillOption(
                          value: AppThemeMode.system,
                          label: strings.themeSystem,
                        ),
                        _PillOption(
                          value: AppThemeMode.light,
                          label: strings.themeLight,
                          icon: Icons.wb_sunny_outlined,
                        ),
                        _PillOption(
                          value: AppThemeMode.dark,
                          label: strings.themeDark,
                          icon: Icons.nightlight_outlined,
                        ),
                      ],
                      onSelected: controller.setThemeMode,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Toggles Card
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: [
                    _SettingsToggleRow(
                      icon: Icons.sync_rounded,
                      title: strings.autoSyncTitle,
                      subtitle: strings.autoSyncSubtitle,
                      value: controller.autoSync,
                      isDark: isDark,
                      onChanged: controller.setAutoSync,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.4,
                      ),
                    ),
                    _SettingsToggleRow(
                      icon: Icons.bolt_rounded,
                      title: strings.autoFailoverTitle,
                      subtitle: strings.autoFailoverSubtitle,
                      value: controller.autoFailover,
                      isDark: isDark,
                      onChanged: controller.setAutoFailover,
                    ),
                    Divider(
                      height: 1,
                      indent: 16,
                      endIndent: 16,
                      color: theme.colorScheme.outlineVariant.withValues(
                        alpha: 0.4,
                      ),
                    ),
                    _SettingsToggleRow(
                      icon: Icons.verified_user_outlined,
                      title: strings.stabilityServiceTitle,
                      subtitle: strings.stabilityServiceSubtitle,
                      value: controller.stabilityService,
                      isDark: isDark,
                      onChanged: controller.setStabilityService,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Centered Telegram Compatibility & Security Card
            Card(
              key: const ValueKey('settings_clients_card'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.tealPrimary.withValues(alpha: 0.22)
                            : AppTheme.mintSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.send_rounded,
                        color: isDark
                            ? AppTheme.tealBright
                            : AppTheme.tealPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      strings.compatibilityTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (controller.detectedClients.isEmpty)
                      Text(
                        strings.compatibilityFallbackText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: controller.detectedClients
                            .map(
                              (pkg) => Chip(
                                avatar: const Icon(
                                  Icons.check_circle_rounded,
                                  size: 16,
                                  color: AppTheme.tealPrimary,
                                ),
                                label: Text(
                                  pkg,
                                  style: const TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          controller.integrityVerified
                              ? Icons.verified_rounded
                              : Icons.warning_rounded,
                          size: 18,
                          color: controller.integrityVerified
                              ? Colors.green
                              : Colors.orange,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            controller.integrityVerified
                                ? strings.integrityOk
                                : strings.integrityWarn,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Centered App Update Card
            Card(
              key: const ValueKey('settings_update_card'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppTheme.tealPrimary.withValues(alpha: 0.22)
                            : AppTheme.mintSoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(
                        Icons.system_update_rounded,
                        color: isDark
                            ? AppTheme.tealBright
                            : AppTheme.tealPrimary,
                        size: 26,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      strings.updateCardTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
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
                    const SizedBox(height: 10),
                    Text(
                      updateStatusText,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: updateStatus == AppUpdateStatus.error
                            ? theme.colorScheme.error
                            : hasUpdate
                            ? (isDark
                                  ? AppTheme.tealBright
                                  : AppTheme.tealPrimary)
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (controller.lastSuccessfulUpdateCheckAt != null)
                      Text(
                        strings.lastSuccessfulCheckLabel(
                          _formatCheckTime(
                            controller.lastSuccessfulUpdateCheckAt!,
                          ),
                        ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall,
                      ),
                    if (controller.lastFailedUpdateAttemptAt != null)
                      Text(
                        strings.lastFailedAttemptLabel(
                          _formatCheckTime(
                            controller.lastFailedUpdateAttemptAt!,
                          ),
                        ),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    if (updateStatus == AppUpdateStatus.error) ...[
                      const SizedBox(height: 4),
                      Text(
                        strings.updateErrorText(update?.errorMessage),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    if (updateStatus == AppUpdateStatus.updateAvailable &&
                        !canDownloadUpdate) ...[
                      const SizedBox(height: 4),
                      Text(
                        strings.downloadUnavailableText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (controller.downloadStatus == 'downloading' ||
                        controller.downloadStatus == 'paused') ...[
                      Text(
                        controller.downloadStatus == 'paused'
                            ? strings.updatePausedLabel
                            : strings.downloadingUpdateLabel,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: controller.totalBytes > 0
                              ? (controller.downloadedBytes /
                                        controller.totalBytes)
                                    .clamp(0.0, 1.0)
                              : null,
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        controller.totalBytes > 0
                            ? '${(controller.downloadedBytes / (1024 * 1024)).toStringAsFixed(2)} MB / ${(controller.totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB (${((controller.downloadedBytes * 100) / controller.totalBytes).toStringAsFixed(0)}%)'
                            : '${(controller.downloadedBytes / (1024 * 1024)).toStringAsFixed(2)} MB',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'JetBrainsMono',
                          fontSize: 12,
                        ),
                      ),
                      if (controller.downloadSpeedBytesPerSecond > 0)
                        Text(
                          strings.downloadSpeedLabel(
                            '${(controller.downloadSpeedBytesPerSecond / (1024 * 1024)).toStringAsFixed(2)} MB/s',
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          if (controller.downloadStatus == 'downloading')
                            OutlinedButton.icon(
                              onPressed: controller.pauseUpdateDownload,
                              icon: const Icon(Icons.pause_rounded, size: 18),
                              label: Text(strings.pauseDownloadBtn),
                            )
                          else
                            FilledButton.tonalIcon(
                              onPressed: controller.resumeUpdateDownload,
                              icon: const Icon(
                                Icons.play_arrow_rounded,
                                size: 18,
                              ),
                              label: Text(strings.resumeDownloadBtn),
                            ),
                          TextButton.icon(
                            onPressed: controller.cancelUpdateDownload,
                            icon: const Icon(Icons.close_rounded, size: 18),
                            label: Text(strings.cancelDownloadBtn),
                          ),
                        ],
                      ),
                    ] else if (controller.canInstallDownloadedUpdate) ...[
                      Text(
                        strings.updateReadyLabel,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? AppTheme.tealBright
                              : AppTheme.tealPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          FilledButton.icon(
                            onPressed: controller.installDownloadedApk,
                            icon: const Icon(
                              Icons.install_mobile_rounded,
                              size: 18,
                            ),
                            label: Text(strings.installUpdateBtn),
                          ),
                          OutlinedButton.icon(
                            onPressed: controller.openDownloadFolder,
                            icon: const Icon(
                              Icons.folder_open_rounded,
                              size: 18,
                            ),
                            label: Text(strings.openDownloadFolderBtn),
                          ),
                        ],
                      ),
                    ] else if (controller.downloadStatus == 'ready' &&
                        !controller.canInstallDownloadedUpdate) ...[
                      Text(
                        strings.upToDateText,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ] else if (controller.downloadStatus == 'error') ...[
                      Text(
                        strings.updateErrorText(controller.downloadError),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.red,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (canDownloadUpdate)
                        TextButton.icon(
                          onPressed: controller.downloadUpdate,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: Text(strings.retryDownloadBtn),
                        ),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.autoUpdateCheckTitle,
                        style: theme.textTheme.bodyMedium,
                      ),
                      value: controller.autoUpdateCheck,
                      onChanged: controller.setAutoUpdateCheck,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.autoUpdateDownloadTitle,
                        style: theme.textTheme.bodyMedium,
                      ),
                      value: controller.autoUpdateDownload,
                      onChanged: controller.setAutoUpdateDownload,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        strings.updateWifiOnlyTitle,
                        style: theme.textTheme.bodyMedium,
                      ),
                      value: controller.updateWifiOnly,
                      onChanged: controller.setUpdateWifiOnly,
                    ),
                    if (!controller.canInstallPackages) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: controller.requestInstallPermission,
                        icon: const Icon(Icons.security_rounded, size: 18),
                        label: Text(
                          strings.installPermissionBtn,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            gradient: AppTheme.activePillGradient,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            onPressed: controller.isCheckingUpdates
                                ? null
                                : controller.checkForUpdates,
                            icon: controller.isCheckingUpdates
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.refresh_rounded, size: 18),
                            label: Text(
                              strings.checkUpdatesBtn,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                        if (canDownloadUpdate)
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            onPressed: controller.downloadUpdate,
                            icon: const Icon(Icons.download_rounded, size: 18),
                            label: Text(
                              strings.downloadUpdateBtn,
                              textAlign: TextAlign.center,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Professional Centered Footer
            Column(
              key: const ValueKey('settings_footer'),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(
                    'assets/images/ic_app_foreground_art.jpg',
                    width: 48,
                    height: 48,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  strings.appName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.6,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'v${controller.appVersion}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: 'JetBrainsMono',
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  strings.footerTagline,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PillOption<T> {
  final T value;
  final String label;
  final IconData? icon;

  const _PillOption({required this.value, required this.label, this.icon});
}

class _PillSelector<T> extends StatelessWidget {
  final T selected;
  final bool isDark;
  final List<_PillOption<T>> items;
  final ValueChanged<T> onSelected;

  const _PillSelector({
    required this.selected,
    required this.isDark,
    required this.items,
    required this.onSelected,
  });

  Widget _buildOption(BuildContext context, _PillOption<T> item) {
    final theme = Theme.of(context);
    final isActive = item.value == selected;
    return GestureDetector(
      onTap: () => onSelected(item.value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          gradient: isActive ? AppTheme.activePillGradient : null,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isActive) ...[
              const Icon(Icons.check_rounded, size: 16, color: Colors.white),
              const SizedBox(width: 4),
            ] else if (item.icon != null) ...[
              Icon(
                item.icon,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                item.label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? Colors.white : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final useWrap =
            items.length > 2 && (constraints.maxWidth < 340 || textScale > 1.2);
        return Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : const Color(0xFFF6FAFA),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
          ),
          child: useWrap
              ? Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  children: items
                      .map((item) => _buildOption(context, item))
                      .toList(),
                )
              : Row(
                  children: items
                      .map(
                        (item) => Expanded(child: _buildOption(context, item)),
                      )
                      .toList(),
                ),
        );
      },
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final bool isDark;
  final ValueChanged<bool> onChanged;

  const _SettingsToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.isDark,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isDark
                  ? AppTheme.tealPrimary.withValues(alpha: 0.22)
                  : AppTheme.mintSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 20,
              color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: value,
            activeTrackColor: AppTheme.tealPrimary,
            activeThumbColor: Colors.white,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
