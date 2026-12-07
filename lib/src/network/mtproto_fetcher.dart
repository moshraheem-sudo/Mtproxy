import 'package:http/http.dart' as http;

import '../models/proxy_entity.dart';
import '../utils/proxy_link_parser.dart';

/// Fetches MTProto proxy lists from the original Kotlin `SoliSpirit/mtproto` sources.
class MtprotoFetcher {
  static const List<String> defaultSources = [
    'https://raw.githubusercontent.com/SoliSpirit/mtproto/master/all_proxies.txt',
    'https://raw.githubusercontent.com/SoliSpirit/mtproto/main/all_proxies.txt',
    'https://cdn.jsdelivr.net/gh/SoliSpirit/mtproto@master/all_proxies.txt',
    'https://raw.githubusercontent.com/SoliSpirit/mtproto/master/README.md',
  ];

  final http.Client _client;

  MtprotoFetcher({http.Client? client}) : _client = client ?? http.Client();

  Future<List<ProxyEntity>> fetchFromSources({
    List<String> sources = defaultSources,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final url in sources) {
      if (!_isTrustedHttpsUrl(url)) continue;
      try {
        final response = await _client.get(
          Uri.parse(url),
          headers: {
            'User-Agent': 'TeleProxy-Android/1.0',
            'Cache-Control': 'no-cache',
          },
        ).timeout(timeout);

        if (response.statusCode < 200 || response.statusCode >= 300) continue;
        final body = response.body.trim();
        if (body.isEmpty) continue;

        final parsed = parseProxies(body, addedAtMs: now);
        if (parsed.isNotEmpty) {
          return parsed;
        }
      } catch (_) {
        // Fallback to next endpoint on failure.
      }
    }

    return const [];
  }

  static List<ProxyEntity> parseProxies(String rawText, {int? addedAtMs}) {
    final seen = <String>{};
    final result = <ProxyEntity>[];
    final now = addedAtMs ?? DateTime.now().millisecondsSinceEpoch;

    for (final proxy in ProxyLinkParser.extractFromText(rawText)) {
      if (seen.add(proxy.id)) {
        result.add(proxy);
      }
    }

    if (result.isEmpty) {
      for (final rawLine in rawText.split('\n')) {
        final clean = rawLine.trim();
        if (clean.isEmpty || clean.startsWith('#')) continue;
        final parts = clean.split(':');
        if (parts.length >= 3) {
          final server = parts[0].trim();
          final port = int.tryParse(parts[1].trim());
          final secret = parts[2].trim();
          if (server.isNotEmpty && port != null && port > 0 && port <= 65535 && secret.isNotEmpty) {
            final id = ProxyEntity.buildId(server, port, secret);
            if (seen.add(id)) {
              result.add(ProxyEntity(
                id: id,
                server: server,
                port: port,
                secret: secret,
                secretType: ProxyEntity.classifySecret(secret),
                addedAt: now,
              ));
            }
          }
        }
      }
    }

    return result;
  }

  static bool _isTrustedHttpsUrl(String url) {
    final uri = Uri.tryParse(url);
    return uri != null && uri.scheme.toLowerCase() == 'https' && uri.host.isNotEmpty;
  }
}
