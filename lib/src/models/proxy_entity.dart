import 'dart:core';

/// Represents an MTProto proxy server entry.
class ProxyEntity {
  static const int latencyUntested = -1;
  static const int latencyFailed = 0x7fffffff; // Int.MAX_VALUE equivalent

  final String id;
  final String server;
  final int port;
  final String secret;
  final int latencyMs;
  final bool isReachable;
  final bool isFavorite;
  final String secretType;
  final int lastCheckedAt;
  final int addedAt;

  const ProxyEntity({
    required this.id,
    required this.server,
    required this.port,
    required this.secret,
    this.latencyMs = latencyUntested,
    this.isReachable = false,
    this.isFavorite = false,
    this.secretType = 'MTProto',
    this.lastCheckedAt = 0,
    this.addedAt = 0,
  });

  String get tgLink {
    final s = Uri.encodeComponent(server);
    final sec = Uri.encodeComponent(secret);
    return 'tg://proxy?server=$s&port=$port&secret=$sec';
  }

  String get tmeLink {
    final s = Uri.encodeComponent(server);
    final sec = Uri.encodeComponent(secret);
    return 'https://t.me/proxy?server=$s&port=$port&secret=$sec';
  }

  static String buildId(String server, int port, String secret) {
    return '${server.toLowerCase().trim()}:$port:${secret.trim()}';
  }

  static String classifySecret(String secret) {
    final clean = secret.trim().toLowerCase();
    if (clean.startsWith('ee') && clean.length > 32) {
      return 'Fake-TLS';
    } else if (clean.startsWith('dd') && clean.length == 34) {
      return 'Secure DD';
    } else if (clean.length == 32) {
      return 'Standard';
    } else {
      return 'MTProto';
    }
  }

  ProxyEntity copyWith({
    String? id,
    String? server,
    int? port,
    String? secret,
    int? latencyMs,
    bool? isReachable,
    bool? isFavorite,
    String? secretType,
    int? lastCheckedAt,
    int? addedAt,
  }) {
    return ProxyEntity(
      id: id ?? this.id,
      server: server ?? this.server,
      port: port ?? this.port,
      secret: secret ?? this.secret,
      latencyMs: latencyMs ?? this.latencyMs,
      isReachable: isReachable ?? this.isReachable,
      isFavorite: isFavorite ?? this.isFavorite,
      secretType: secretType ?? this.secretType,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'server': server,
      'port': port,
      'secret': secret,
      'latencyMs': latencyMs,
      'isReachable': isReachable ? 1 : 0,
      'isFavorite': isFavorite ? 1 : 0,
      'secretType': secretType,
      'lastCheckedAt': lastCheckedAt,
      'addedAt': addedAt,
    };
  }

  factory ProxyEntity.fromMap(Map<String, dynamic> map) {
    return ProxyEntity(
      id: map['id'] as String,
      server: map['server'] as String,
      port: map['port'] as int,
      secret: map['secret'] as String,
      latencyMs: (map['latencyMs'] as int?) ?? latencyUntested,
      isReachable: ((map['isReachable'] as int?) ?? 0) == 1,
      isFavorite: ((map['isFavorite'] as int?) ?? 0) == 1,
      secretType: (map['secretType'] as String?) ?? 'MTProto',
      lastCheckedAt: (map['lastCheckedAt'] as int?) ?? 0,
      addedAt: (map['addedAt'] as int?) ?? 0,
    );
  }
}
