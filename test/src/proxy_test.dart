import 'package:flutter_test/flutter_test.dart';
import 'package:teleproxy_flutter/src/models/proxy_entity.dart';
import 'package:teleproxy_flutter/src/utils/proxy_link_parser.dart';

void main() {
  group('ProxyEntity', () {
    test('classifySecret identifies Fake-TLS, Secure DD, Standard, and MTProto', () {
      expect(
        ProxyEntity.classifySecret('ee11223344556677889900112233445566'),
        'Fake-TLS',
      );
      expect(
        ProxyEntity.classifySecret('dd11223344556677889900112233445566'),
        'Secure DD',
      );
      expect(
        ProxyEntity.classifySecret('11223344556677889900112233445566'),
        'Standard',
      );
      expect(ProxyEntity.classifySecret('custom_secret'), 'MTProto');
    });

    test('buildId normalizes server case and whitespace', () {
      expect(
        ProxyEntity.buildId('  Example.COM ', 443, ' abc '),
        'example.com:443:abc',
      );
    });

    test('tgLink and tmeLink format correctly', () {
      const proxy = ProxyEntity(
        id: '1.2.3.4:443:sec',
        server: '1.2.3.4',
        port: 443,
        secret: 'sec',
      );
      expect(proxy.tgLink, 'tg://proxy?server=1.2.3.4&port=443&secret=sec');
      expect(proxy.tmeLink, 'https://t.me/proxy?server=1.2.3.4&port=443&secret=sec');
    });
  });

  group('ProxyLinkParser', () {
    test('parseSingle parses tg:// and https://t.me/proxy links', () {
      final p1 = ProxyLinkParser.parseSingle(
        'tg://proxy?server=1.2.3.4&port=443&secret=dd11223344556677889900112233445566',
      );
      expect(p1, isNotNull);
      expect(p1!.server, '1.2.3.4');
      expect(p1.port, 443);
      expect(p1.secretType, 'Secure DD');

      final p2 = ProxyLinkParser.parseSingle(
        'https://t.me/proxy?server=5.6.7.8&port=8443&secret=11223344556677889900112233445566',
      );
      expect(p2, isNotNull);
      expect(p2!.server, '5.6.7.8');
      expect(p2.port, 8443);
      expect(p2.secretType, 'Standard');
    });

    test('parseSingle rejects invalid port or missing fields', () {
      expect(ProxyLinkParser.parseSingle('tg://proxy?server=1.2.3.4&port=99999&secret=abc'), isNull);
      expect(ProxyLinkParser.parseSingle('tg://proxy?server=&port=443&secret=abc'), isNull);
      expect(ProxyLinkParser.parseSingle('https://example.com'), isNull);
    });

    test('extractFromText deduplicates extracted links', () {
      const text = '''
        tg://proxy?server=1.1.1.1&port=443&secret=abc
        https://t.me/proxy?server=1.1.1.1&port=443&secret=abc
        tg://proxy?server=2.2.2.2&port=8443&secret=def
      ''';
      final list = ProxyLinkParser.extractFromText(text);
      expect(list.length, 2);
    });
  });
}
