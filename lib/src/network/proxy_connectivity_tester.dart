import 'dart:async';
import 'dart:io';

import '../models/proxy_entity.dart';

class PingMeasurement {
  final String proxyId;
  final int latencyMs;
  final bool isReachable;

  const PingMeasurement({
    required this.proxyId,
    required this.latencyMs,
    required this.isReachable,
  });
}

/// Tests TCP reachability and latency of MTProto proxies.
/// Note: TCP reachability confirms the server/port accepts TCP connections,
/// not full MTProto handshake completion inside Telegram.
class ProxyConnectivityTester {
  Future<PingMeasurement> testSingleProxy(
    ProxyEntity proxy, {
    int timeoutMs = 3500,
  }) async {
    final stopwatch = Stopwatch()..start();
    Socket? socket;
    try {
      socket = await Socket.connect(
        proxy.server,
        proxy.port,
        timeout: Duration(milliseconds: timeoutMs),
      );
      stopwatch.stop();
      final elapsed = stopwatch.elapsedMilliseconds < 1 ? 1 : stopwatch.elapsedMilliseconds;
      return PingMeasurement(
        proxyId: proxy.id,
        latencyMs: elapsed,
        isReachable: true,
      );
    } catch (_) {
      return PingMeasurement(
        proxyId: proxy.id,
        latencyMs: ProxyEntity.latencyFailed,
        isReachable: false,
      );
    } finally {
      try {
        await socket?.close();
      } catch (_) {}
    }
  }

  Future<List<PingMeasurement>> testBatch(
    List<ProxyEntity> proxies, {
    int maxConcurrency = 24,
    int timeoutMs = 2800,
    void Function(int checkedCount, int total)? onProgress,
  }) async {
    if (proxies.isEmpty) return const [];

    final results = <PingMeasurement>[];
    var completed = 0;
    final total = proxies.length;
    var index = 0;

    Future<void> worker() async {
      while (true) {
        final currentIdx = index;
        if (currentIdx >= total) break;
        index++;

        final result = await testSingleProxy(proxies[currentIdx], timeoutMs: timeoutMs);
        results.add(result);
        completed++;
        onProgress?.call(completed, total);
      }
    }

    final workerCount = total < maxConcurrency ? total : maxConcurrency;
    await Future.wait(List.generate(workerCount, (_) => worker()));
    return results;
  }
}
