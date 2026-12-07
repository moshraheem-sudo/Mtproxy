import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../i18n/app_strings.dart';
import '../../models/proxy_entity.dart';
import '../../state/smart_connection_coordinator.dart';
import '../../state/teleproxy_controller.dart';
import '../../theme/app_theme.dart';
import '../../utils/share_formatter.dart';
import '../widgets/qr_code_dialog.dart';
import '../widgets/app_notification.dart';

class HomeScreen extends StatefulWidget {
  final TeleProxyController controller;
  final AppStrings strings;

  const HomeScreen({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  Future<void> _handleSmartConnectTap() async {
    final controller = widget.controller;
    final strings = widget.strings;

    String? chosenClient = controller.preferredTelegramPackage;
    if (chosenClient == null && controller.detectedClients.length > 1) {
      chosenClient = await showDialog<String>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(strings.chooseTelegramClientTitle),
          children: controller.detectedClients
              .map(
                (pkg) => SimpleDialogOption(
                  onPressed: () => Navigator.of(ctx).pop(pkg),
                  child: Text(pkg, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 13)),
                ),
              )
              .toList(),
        ),
      );
      if (chosenClient == null) return;
    }

    final outcome = await controller.smartConnect(preferredPackage: chosenClient);
    if (!mounted) return;

    if (outcome.noTelegramClient && outcome.selectedProxy != null) {
      final link = outcome.selectedProxy!.tmeLink;
      await Clipboard.setData(ClipboardData(text: link));
      if (!mounted) return;
      AppNotification.show(
        context,
        message: strings.noTelegramInstalledMsg,
        type: AppNotificationType.warning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = widget.controller;
    final strings = widget.strings;
    final displayedProxy = controller.fastestFreshProxy ?? controller.activeProxy;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final phase = controller.smartPhase;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          children: [
            // 1. Merged Hero Banner with real Flutter text overlay
            Container(
              key: const ValueKey('home_hero_banner'),
              constraints: const BoxConstraints(minHeight: 152),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.tealDark.withValues(alpha: isDark ? 0.3 : 0.12),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: Image.asset(
                        'assets/images/img_proxy_hero.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppTheme.navyDeep.withValues(alpha: 0.72),
                              AppTheme.navyDeep.withValues(alpha: 0.45),
                              AppTheme.tealDark.withValues(alpha: 0.72),
                            ],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            strings.heroTitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.titleLarge?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            strings.heroSubtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: Colors.white.withValues(alpha: 0.92),
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 2. Sync Status Card
            Card(
              key: const ValueKey('home_sync_card'),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.layers_outlined, color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary),
                            const SizedBox(width: 8),
                            Text(
                              strings.syncStatusTitle,
                              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            backgroundColor: isDark
                                ? AppTheme.tealPrimary.withValues(alpha: 0.24)
                                : AppTheme.mintSoft,
                            foregroundColor: isDark ? Colors.white : AppTheme.tealDark,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: controller.isSyncing ? null : controller.syncNow,
                          icon: controller.isSyncing
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.sync_rounded, size: 18),
                          label: FittedBox(fit: BoxFit.scaleDown, child: Text(strings.syncNowBtn, maxLines: 1)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _CenterStatItem(
                            icon: Icons.dns_outlined,
                            value: '${controller.workingCount}',
                            label: strings.workingServersCountLabel,
                            isDark: isDark,
                          ),
                        ),
                        Container(width: 1, height: 64, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                        Expanded(
                          child: _CenterStatItem(
                            icon: Icons.layers_outlined,
                            value: '${controller.totalCount}',
                            label: strings.totalSavedCountLabel,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: Container(
                        key: const ValueKey('home_autosync_badge'),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: controller.autoSync
                              ? (isDark ? AppTheme.tealPrimary.withValues(alpha: 0.22) : AppTheme.mintSoft)
                              : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              controller.autoSync ? Icons.check_circle_rounded : Icons.pause_circle_filled_rounded,
                              size: 18,
                              color: controller.autoSync
                                  ? (isDark ? AppTheme.tealBright : AppTheme.tealPrimary)
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                controller.autoSync ? strings.autoSyncOnBadge : strings.autoSyncOffBadge,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: controller.autoSync
                                      ? (isDark ? Colors.white : AppTheme.tealDark)
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            // 3. Smart Connect Card with Circular One-Tap Button
            Card(
              key: const ValueKey('home_smart_connect_card'),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      strings.smartConnectTitle,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _phaseSubtitle(phase, controller, strings),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Circular Smart Connect Button with decorative rings
                    _SmartConnectCircleButton(
                      key: const ValueKey('smart_connect_button'),
                      phase: phase,
                      label: _phaseButtonLabel(phase, strings),
                      isDark: isDark,
                      onTap: _handleSmartConnectTap,
                    ),
                    if (phase == SmartConnectPhase.failed) ...[
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _handleSmartConnectTap,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(strings.retryBtn),
                      ),
                    ],
                    const SizedBox(height: 18),
                    // Fastest available proxy summary (single best endpoint only)
                    _FastestProxyPanel(
                      proxy: displayedProxy,
                      isFresh: controller.fastestFreshProxy != null,
                      strings: strings,
                      isDark: isDark,
                    ),
                    if (displayedProxy != null) ...[
                      const SizedBox(height: 14),
                      Divider(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionItem(
                              icon: Icons.qr_code_rounded,
                              label: strings.actionQr,
                              isDark: isDark,
                              onTap: () => showDialog(
                                context: context,
                                builder: (_) => QrCodeDialog(proxy: displayedProxy, strings: strings),
                              ),
                            ),
                          ),
                          Container(width: 1, height: 24, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                          Expanded(
                            child: _QuickActionItem(
                              icon: Icons.copy_rounded,
                              label: strings.actionCopy,
                              isDark: isDark,
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: displayedProxy.tmeLink));
                                AppNotification.show(
                                  context,
                                  message: strings.copiedToClipboard,
                                  type: AppNotificationType.success,
                                );
                              },
                            ),
                          ),
                          Container(width: 1, height: 24, color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5)),
                          Expanded(
                            child: _QuickActionItem(
                              icon: Icons.share_rounded,
                              label: strings.actionShare,
                              isDark: isDark,
                              onTap: () => SharePlus.instance.share(
                                ShareParams(
                                  text: ShareFormatter.formatProxyText(
                                    displayedProxy,
                                    isArabic: strings.isArabic,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _phaseButtonLabel(SmartConnectPhase phase, AppStrings strings) {
    return switch (phase) {
      SmartConnectPhase.ready => strings.smartConnectReadyLabel,
      SmartConnectPhase.checking => strings.smartConnectChecking,
      SmartConnectPhase.selected => strings.smartConnectSelected,
      SmartConnectPhase.openingTelegram => strings.smartConnectOpeningTelegram,
      SmartConnectPhase.failed => strings.retryBtn,
    };
  }

  String _phaseSubtitle(SmartConnectPhase phase, TeleProxyController controller, AppStrings strings) {
    return switch (phase) {
      SmartConnectPhase.ready => strings.smartConnectReadyHint,
      SmartConnectPhase.checking => controller.totalToCheck > 0
          ? strings.smartConnectProgress(controller.checkedCount, controller.totalToCheck)
          : strings.smartConnectChecking,
      SmartConnectPhase.selected => strings.smartConnectSelected,
      SmartConnectPhase.openingTelegram => strings.smartConnectOpeningTelegram,
      SmartConnectPhase.failed => strings.smartConnectFailed,
    };
  }
}

class _SmartConnectCircleButton extends StatelessWidget {
  final SmartConnectPhase phase;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _SmartConnectCircleButton({
    super.key,
    required this.phase,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isBusy = phase == SmartConnectPhase.checking || phase == SmartConnectPhase.openingTelegram;
    final isFailed = phase == SmartConnectPhase.failed;
    final ringColor = isFailed
        ? Colors.red.withValues(alpha: 0.22)
        : (isDark ? AppTheme.tealBright : AppTheme.tealPrimary).withValues(alpha: 0.16);

    final iconData = switch (phase) {
      SmartConnectPhase.ready => Icons.power_settings_new_rounded,
      SmartConnectPhase.checking => Icons.radar_rounded,
      SmartConnectPhase.selected => Icons.check_rounded,
      SmartConnectPhase.openingTelegram => Icons.send_rounded,
      SmartConnectPhase.failed => Icons.error_outline_rounded,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ringColor.withValues(alpha: 0.08),
        border: Border.all(color: ringColor, width: 1.5),
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ringColor.withValues(alpha: 0.35), width: 1.5),
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: isBusy ? null : onTap,
            customBorder: const CircleBorder(),
            child: Ink(
              width: 124,
              height: 124,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: isFailed
                    ? const LinearGradient(colors: [Color(0xFFC62828), Color(0xFF8E0000)])
                    : AppTheme.activePillGradient,
                boxShadow: [
                  BoxShadow(
                    color: (isFailed ? Colors.red : AppTheme.tealDark).withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (isBusy)
                    const SizedBox(
                      width: 112,
                      height: 112,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: Colors.white70,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(iconData, color: Colors.white, size: 34),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FastestProxyPanel extends StatelessWidget {
  final ProxyEntity? proxy;
  final bool isFresh;
  final AppStrings strings;
  final bool isDark;

  const _FastestProxyPanel({
    required this.proxy,
    required this.isFresh,
    required this.strings,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (proxy == null) {
      return Text(
        strings.noServersHint,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall,
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: isDark ? Colors.black.withValues(alpha: 0.22) : const Color(0xFFF6FAFA),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            '${proxy!.server}:${proxy!.port}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'JetBrainsMono',
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [
              if (proxy!.isReachable && proxy!.latencyMs < ProxyEntity.latencyFailed)
                Chip(
                  avatar: Icon(
                    Icons.signal_cellular_alt_rounded,
                    size: 16,
                    color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary,
                  ),
                  label: Text('${proxy!.latencyMs} ms', style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 12)),
                  visualDensity: VisualDensity.compact,
                ),
              Chip(
                label: Text(
                  isFresh ? strings.freshnessValidLabel : strings.freshnessStaleLabel,
                  style: theme.textTheme.labelSmall,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isDark ? AppTheme.tealPrimary.withValues(alpha: 0.2) : AppTheme.mintSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 16, color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterStatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final bool isDark;

  const _CenterStatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isDark ? AppTheme.tealPrimary.withValues(alpha: 0.2) : AppTheme.mintSoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
