import '../models/proxy_entity.dart';
import '../network/proxy_connectivity_tester.dart';

enum SmartConnectPhase {
  ready,
  checking,
  selected,
  openingTelegram,
  failed,
}

/// Coordinates bounded-concurrency proxy testing, freshness filtering,
/// and fastest-proxy ranking for one-tap Smart Connect.
class SmartConnectionCoordinator {
  static const int freshnessWindowMs = 120 * 1000; // 2 minutes

  final ProxyConnectivityTester _tester;

  SmartConnectionCoordinator({ProxyConnectivityTester? tester})
      : _tester = tester ?? ProxyConnectivityTester();

  /// Returns valid proxies eligible for testing.
  static List<ProxyEntity> filterValidProxies(List<ProxyEntity> proxies) {
    return proxies.where((p) {
      return p.server.trim().isNotEmpty &&
          p.port > 0 &&
          p.port <= 65535 &&
          p.secret.trim().isNotEmpty;
    }).toList();
  }

  /// Selects the fastest reachable proxy whose check is fresh within [freshnessWindowMs].
  static ProxyEntity? pickFastestFresh(
    List<ProxyEntity> proxies, {
    int? nowMs,
  }) {
    final now = nowMs ?? DateTime.now().millisecondsSinceEpoch;
    final candidates = proxies.where((p) {
      final isFresh = p.lastCheckedAt > 0 && (now - p.lastCheckedAt) <= freshnessWindowMs;
      return p.isReachable &&
          p.latencyMs > 0 &&
          p.latencyMs < ProxyEntity.latencyFailed &&
          isFresh;
    }).toList();

    if (candidates.isEmpty) return null;

    candidates.sort((a, b) {
      final cmp = a.latencyMs.compareTo(b.latencyMs);
      if (cmp != 0) return cmp;
      if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
      return 0;
    });
    return candidates.first;
  }

  /// Tests [proxies] with bounded concurrency and returns updated list + fastest reachable proxy.
  Future<({List<ProxyEntity> updated, ProxyEntity? fastest})> findFastestReachable(
    List<ProxyEntity> proxies, {
    int maxConcurrency = 16,
    int timeoutMs = 2800,
    bool Function()? isCancelled,
    void Function(int checked, int total)? onProgress,
  }) async {
    final valid = filterValidProxies(proxies);
    if (valid.isEmpty) {
      return (updated: proxies, fastest: null);
    }

    final measurements = await _tester.testBatch(
      valid,
      maxConcurrency: maxConcurrency,
      timeoutMs: timeoutMs,
      onProgress: (checked, total) {
        if (isCancelled?.call() ?? false) return;
        onProgress?.call(checked, total);
      },
    );

    if (isCancelled?.call() ?? false) {
      return (updated: proxies, fastest: null);
    }

    final now = DateTime.now().millisecondsSinceEpoch;
    final byId = {for (final m in measurements) m.proxyId: m};

    final updated = proxies.map((p) {
      final m = byId[p.id];
      if (m == null) return p;
      return p.copyWith(
        latencyMs: m.latencyMs,
        isReachable: m.isReachable,
        lastCheckedAt: now,
      );
    }).toList();

    final fastest = pickFastestFresh(updated, nowMs: now);
    return (updated: updated, fastest: fastest);
  }
}
