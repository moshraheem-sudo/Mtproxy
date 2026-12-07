import 'package:flutter_test/flutter_test.dart';
import 'package:teleproxy_flutter/src/models/proxy_entity.dart';
import 'package:teleproxy_flutter/src/network/proxy_connectivity_tester.dart';
import 'package:teleproxy_flutter/src/state/smart_connection_coordinator.dart';

class _FakeTester extends ProxyConnectivityTester {
  final Map<String, PingMeasurement> responses;

  _FakeTester(this.responses);

  @override
  Future<PingMeasurement> testSingleProxy(ProxyEntity proxy, {int timeoutMs = 3500}) async {
    return responses[proxy.id] ??
        PingMeasurement(proxyId: proxy.id, latencyMs: ProxyEntity.latencyFailed, isReachable: false);
  }
}

void main() {
  group('SmartConnectionCoordinator', () {
    test('filterValidProxies excludes invalid entries', () {
      const list = [
        ProxyEntity(id: 'ok', server: '1.1.1.1', port: 443, secret: 'sec'),
        ProxyEntity(id: 'bad_port', server: '1.1.1.2', port: 70000, secret: 'sec'),
        ProxyEntity(id: 'empty_srv', server: '', port: 443, secret: 'sec'),
        ProxyEntity(id: 'empty_sec', server: '1.1.1.3', port: 443, secret: ''),
      ];
      final valid = SmartConnectionCoordinator.filterValidProxies(list);
      expect(valid.length, 1);
      expect(valid.first.id, 'ok');
    });

    test('pickFastestFresh ignores stale or failed results and picks fastest fresh', () {
      final now = DateTime.now().millisecondsSinceEpoch;
      final stale = ProxyEntity(
        id: 'stale',
        server: '1.1.1.1',
        port: 443,
        secret: 's1',
        isReachable: true,
        latencyMs: 12,
        lastCheckedAt: now - (SmartConnectionCoordinator.freshnessWindowMs + 10000),
      );
      final failed = ProxyEntity(
        id: 'failed',
        server: '2.2.2.2',
        port: 443,
        secret: 's2',
        isReachable: false,
        latencyMs: 5,
        lastCheckedAt: now,
      );
      final slowFresh = ProxyEntity(
        id: 'slow',
        server: '3.3.3.3',
        port: 443,
        secret: 's3',
        isReachable: true,
        latencyMs: 150,
        lastCheckedAt: now,
      );
      final fastFresh = ProxyEntity(
        id: 'fast',
        server: '4.4.4.4',
        port: 443,
        secret: 's4',
        isReachable: true,
        latencyMs: 42,
        lastCheckedAt: now,
      );

      final picked = SmartConnectionCoordinator.pickFastestFresh(
        [stale, failed, slowFresh, fastFresh],
        nowMs: now,
      );
      expect(picked, isNotNull);
      expect(picked!.id, 'fast');
    });

    test('findFastestReachable tests valid proxies and selects fastest reachable', () async {
      const p1 = ProxyEntity(id: 'p1', server: '1.1.1.1', port: 443, secret: 's1');
      const p2 = ProxyEntity(id: 'p2', server: '2.2.2.2', port: 443, secret: 's2');
      const p3 = ProxyEntity(id: 'p3', server: '3.3.3.3', port: 443, secret: 's3');

      final coordinator = SmartConnectionCoordinator(
        tester: _FakeTester({
          'p1': const PingMeasurement(proxyId: 'p1', latencyMs: ProxyEntity.latencyFailed, isReachable: false),
          'p2': const PingMeasurement(proxyId: 'p2', latencyMs: 88, isReachable: true),
          'p3': const PingMeasurement(proxyId: 'p3', latencyMs: 35, isReachable: true),
        }),
      );

      final res = await coordinator.findFastestReachable([p1, p2, p3]);
      expect(res.fastest, isNotNull);
      expect(res.fastest!.id, 'p3');
      expect(res.fastest!.latencyMs, 35);
    });
  });
}
