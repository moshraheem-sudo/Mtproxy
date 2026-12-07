import '../models/proxy_entity.dart';

class QrPayloadResult {
  final bool isValid;
  final String? payload;
  final String? errorReason;

  const QrPayloadResult._({
    required this.isValid,
    this.payload,
    this.errorReason,
  });

  factory QrPayloadResult.valid(String payload) =>
      QrPayloadResult._(isValid: true, payload: payload);

  factory QrPayloadResult.invalid(String reason) =>
      QrPayloadResult._(isValid: false, errorReason: reason);
}

/// Validates a [ProxyEntity] and produces its scannable MTProto QR payload.
class QrPayloadValidator {
  static QrPayloadResult buildAndValidate(ProxyEntity? proxy) {
    if (proxy == null) {
      return QrPayloadResult.invalid('No proxy selected');
    }
    final server = proxy.server.trim();
    final secret = proxy.secret.trim();
    if (server.isEmpty) {
      return QrPayloadResult.invalid('Missing server address');
    }
    if (proxy.port <= 0 || proxy.port > 65535) {
      return QrPayloadResult.invalid('Invalid port number');
    }
    if (secret.isEmpty) {
      return QrPayloadResult.invalid('Missing proxy secret');
    }
    final link = proxy.tmeLink;
    final parsed = Uri.tryParse(link);
    if (parsed == null ||
        parsed.queryParameters['server'] != server ||
        parsed.queryParameters['port'] != '${proxy.port}' ||
        parsed.queryParameters['secret'] != secret) {
      return QrPayloadResult.invalid('Link verification mismatch');
    }
    return QrPayloadResult.valid(link);
  }
}
