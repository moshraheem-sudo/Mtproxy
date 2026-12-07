import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../i18n/app_strings.dart';
import '../../models/proxy_entity.dart';
import '../../state/teleproxy_controller.dart';
import '../../theme/app_theme.dart';
import '../widgets/qr_code_dialog.dart';

class ProxiesScreen extends StatefulWidget {
  final TeleProxyController controller;
  final AppStrings strings;

  const ProxiesScreen({
    super.key,
    required this.controller,
    required this.strings,
  });

  @override
  State<ProxiesScreen> createState() => _ProxiesScreenState();
}

class _ProxiesScreenState extends State<ProxiesScreen> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final controller = widget.controller;
    final strings = widget.strings;
    final list = controller.filteredProxies;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.tealPrimary.withValues(alpha: 0.22) : AppTheme.mintSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.dns_outlined,
                      color: isDark ? AppTheme.tealBright : AppTheme.tealPrimary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          strings.connectionsHeader,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        Text(
                          strings.availableCountText(list.length),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: controller.isCheckingAll ? null : controller.checkAllProxies,
                    icon: controller.isCheckingAll
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.speed_rounded),
                    tooltip: strings.checkAllBtn,
                  ),
                  IconButton(
                    onPressed: controller.isSyncing ? null : controller.syncNow,
                    icon: const Icon(Icons.refresh_rounded),
                    tooltip: strings.refreshBtn,
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(strings.filterAll(controller.totalCount)),
                    selected: controller.filter == ProxyFilter.all,
                    onSelected: (_) => controller.setFilter(ProxyFilter.all),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(strings.filterWorking(controller.workingCount)),
                    selected: controller.filter == ProxyFilter.working,
                    onSelected: (_) => controller.setFilter(ProxyFilter.working),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(strings.filterFavorites),
                    selected: controller.filter == ProxyFilter.favorites,
                    onSelected: (_) => controller.setFilter(ProxyFilter.favorites),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.dns_outlined, size: 48, color: theme.colorScheme.outline),
                            const SizedBox(height: 12),
                            Text(
                              controller.totalCount == 0
                                  ? strings.emptyConnectionsList
                                  : strings.emptyFilteredConnections,
                              textAlign: TextAlign.center,
                            ),
                            if (controller.totalCount == 0) ...[
                              const SizedBox(height: 14),
                              FilledButton.icon(
                                onPressed: controller.syncNow,
                                icon: const Icon(Icons.cloud_download_outlined),
                                label: Text(strings.fetchNowBtn),
                              ),
                            ],
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: list.length,
                      itemBuilder: (context, index) {
                        final proxy = list[index];
                        final isSelected = controller.activeProxy?.id == proxy.id;
                        return Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                            side: isSelected
                                ? const BorderSide(color: AppTheme.tealPrimary, width: 1.5)
                                : BorderSide.none,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => controller.selectProxy(proxy),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: Icon(
                                          proxy.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                                          color: proxy.isFavorite ? Colors.amber : null,
                                        ),
                                        onPressed: () => controller.toggleFavorite(proxy),
                                      ),
                                      Expanded(
                                        child: Text(
                                          proxy.server,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontFamily: 'JetBrainsMono',
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      _LatencyBadge(proxy: proxy, label: _latencyLabel(proxy, strings)),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          'Port ${proxy.port} • ${proxy.secretType}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall,
                                        ),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(Icons.qr_code_rounded, size: 20),
                                        onPressed: () => showDialog(
                                          context: context,
                                          builder: (_) => QrCodeDialog(proxy: proxy, strings: strings),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      FilledButton.tonal(
                                        onPressed: () async {
                                          final opened = await controller.connectInTelegram(proxy);
                                          if (!opened) {
                                            await launchUrl(
                                              Uri.parse(proxy.tmeLink),
                                              mode: LaunchMode.externalApplication,
                                            );
                                          }
                                        },
                                        child: Text(strings.connectTelegramShort),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _latencyLabel(ProxyEntity proxy, AppStrings strings) {
    if (proxy.latencyMs == ProxyEntity.latencyUntested) {
      return strings.statusUntested;
    }
    if (!proxy.isReachable || proxy.latencyMs == ProxyEntity.latencyFailed) {
      return strings.statusUnreachable;
    }
    return '${proxy.latencyMs} ms';
  }
}

class _LatencyBadge extends StatelessWidget {
  final ProxyEntity proxy;
  final String label;

  const _LatencyBadge({required this.proxy, required this.label});

  @override
  Widget build(BuildContext context) {
    final Color bg;
    final Color fg;
    if (proxy.isReachable) {
      bg = AppTheme.tealPrimary.withValues(alpha: 0.14);
      fg = AppTheme.tealPrimary;
    } else if (proxy.latencyMs == ProxyEntity.latencyUntested) {
      bg = Colors.grey.withValues(alpha: 0.14);
      fg = Colors.grey;
    } else {
      bg = Colors.red.withValues(alpha: 0.14);
      fg = Colors.red;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
      child: Text(
        label,
        style: TextStyle(color: fg, fontSize: 12, fontWeight: FontWeight.bold),
      ),
    );
  }
}
