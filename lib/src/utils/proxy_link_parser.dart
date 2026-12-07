import '../models/proxy_entity.dart';

/// Parses MTProto proxy links (`tg://proxy?...` and `https://t.me/proxy?...`).
class ProxyLinkParser {
  static final RegExp _linkRegex = RegExp(
    r'(?:tg://proxy\?|https?://t\.me/proxy\?)[^\s"<>\)]+',
    caseSensitive: false,
  );

  static ProxyEntity? parseSingle(String rawLink, {int? addedAtMs}) {
    final trimmed = rawLink.trim();
    if (trimmed.isEmpty) return null;

    Uri? uri;
    try {
      uri = Uri.parse(trimmed);
    } catch (_) {
      return null;
    }

    final isTg = uri.scheme.toLowerCase() == 'tg' && uri.host.toLowerCase() == 'proxy';
    final isTme = (uri.scheme.toLowerCase() == 'https' || uri.scheme.toLowerCase() == 'http') &&
        uri.host.toLowerCase() == 't.me' &&
        uri.path.toLowerCase().startsWith('/proxy');

    if (!isTg && !isTme) return null;

    final server = uri.queryParameters['server']?.trim() ?? '';
    final portStr = uri.queryParameters['port']?.trim() ?? '';
    final secret = uri.queryParameters['secret']?.trim() ?? '';

    if (server.isEmpty || secret.isEmpty) return null;
    final port = int.tryParse(portStr);
    if (port == null || port <= 0 || port > 65535) return null;

    return ProxyEntity(
      id: ProxyEntity.buildId(server, port, secret),
      server: server,
      port: port,
      secret: secret,
      secretType: ProxyEntity.classifySecret(secret),
      addedAt: addedAtMs ?? DateTime.now().millisecondsSinceEpoch,
    );
  }

  static List<ProxyEntity> extractFromText(String text) {
    final matches = _linkRegex.allMatches(text);
    final seen = <String>{};
    final result = <ProxyEntity>[];
    final now = DateTime.now().millisecondsSinceEpoch;

    for (final m in matches) {
      final link = m.group(0);
      if (link == null) continue;
      final parsed = parseSingle(link, addedAtMs: now);
      if (parsed != null && seen.add(parsed.id)) {
        result.add(parsed);
      }
    }
    return result;
  }
}
