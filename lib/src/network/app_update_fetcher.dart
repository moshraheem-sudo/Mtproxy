import 'dart:convert';

import 'package:http/http.dart' as http;

class AppUpdateInfo {
  final String latestVersion;
  final int? latestBuildNumber;
  final String? downloadUrl;
  final String? apkAssetUrl;
  final int? apkSizeBytes;
  final String? apkSha256;
  final String? releaseNotes;
  final bool isUpdateAvailable;
  final bool checkSucceeded;
  final String? errorMessage;

  const AppUpdateInfo({
    required this.latestVersion,
    this.latestBuildNumber,
    this.downloadUrl,
    this.apkAssetUrl,
    this.apkSizeBytes,
    this.apkSha256,
    this.releaseNotes,
    this.isUpdateAvailable = false,
    this.checkSucceeded = false,
    this.errorMessage,
  });
}

class _ReleaseAsset {
  final String url;
  final int? sizeBytes;
  final String? sha256;

  const _ReleaseAsset(this.url, this.sizeBytes, this.sha256);
}

class _ParsedVersion {
  final String name;
  final List<int> components;
  final int buildNumber;

  const _ParsedVersion(this.name, this.components, this.buildNumber);
}

/// Checks the original TeleProxy GitHub release feed and its legacy fallback.
class AppUpdateFetcher {
  static const String releasesApiUrl =
      'https://api.github.com/repos/moshraheem-sudo/Mtproxy/releases';
  static const String rawVersionJsonUrl =
      'https://raw.githubusercontent.com/moshraheem-sudo/Mtproxy/main/version.json';
  static const String fallbackReleasesUrl =
      'https://github.com/moshraheem-sudo/Mtproxy/releases/latest';

  static final RegExp _versionPattern = RegExp(
    r'^[vV]?(\d+(?:\.\d+){0,2})(?:\+(\d+))?$',
  );

  final http.Client _client;

  AppUpdateFetcher({http.Client? client}) : _client = client ?? http.Client();

  Future<AppUpdateInfo> checkLatestRelease({
    String currentVersion = '1.0.0',
    String currentBuildNumber = '0',
    String apiUrl = releasesApiUrl,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    final current = _parseVersion(currentVersion, currentBuildNumber);
    if (current == null) {
      return _failed(currentVersion, 'Invalid installed version');
    }

    String? lastError;

    try {
      final response = await _client
          .get(
            Uri.parse(apiUrl),
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent':
                  'TeleProxy-Android/${current.name}+${current.buildNumber}',
            },
          )
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          _ParsedVersion? latest;
          _ReleaseAsset? latestAsset;
          String? latestNotes;

          for (final item in decoded) {
            if (item is! Map ||
                item['draft'] == true ||
                item['prerelease'] == true) {
              continue;
            }
            final tag = item['tag_name']?.toString() ?? '';
            final parsed = _parseVersion(tag, '0');
            if (parsed == null) continue;
            if (latest == null || _compareParsed(parsed, latest) > 0) {
              latest = parsed;
              latestAsset = _findTrustedApk(item['assets']);
              latestNotes = item['body']?.toString().trim();
            }
          }

          if (latest != null) {
            final comparison = _compareParsed(latest, current);
            // A published release older than the installed build is not an error:
            // it simply means the installed build is already the newest.
            return _fromVersion(
              latest,
              downloadUrl: latestAsset?.url,
              sizeBytes: latestAsset?.sizeBytes,
              sha256: latestAsset?.sha256,
              releaseNotes: latestNotes,
              comparison: comparison,
            );
          }
          lastError = 'Releases response contained no valid version tags';
        } else {
          lastError = 'Releases response was not a JSON array';
        }
      } else {
        lastError = 'Releases HTTP ${response.statusCode}';
      }
    } catch (error) {
      lastError = 'Releases request failed: $error';
    }

    // The version.json URL is retained for repositories that still publish it.
    try {
      final response = await _client
          .get(
            Uri.parse(rawVersionJsonUrl),
            headers: {
              'Accept': 'application/json',
              'User-Agent':
                  'TeleProxy-Android/${current.name}+${current.buildNumber}',
            },
          )
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is! Map) {
          return _failed(
            currentVersion,
            'version.json response was not an object',
          );
        }
        final remoteVersion = _parseVersion(
          decoded['version']?.toString() ?? '',
          decoded['buildNumber']?.toString() ?? '0',
        );
        if (remoteVersion == null) {
          return _failed(currentVersion, 'version.json has no valid version');
        }
        final comparison = _compareParsed(remoteVersion, current);
        if (comparison < 0) {
          return _failed(
            currentVersion,
            'version.json version is older than installed version',
          );
        }
        return _fromVersion(
          remoteVersion,
          downloadUrl: _trustedUrl(decoded['apkUrl']?.toString()),
          sizeBytes: int.tryParse(
            (decoded['apkSize'] ?? decoded['apkSizeBytes'])?.toString() ?? '',
          ),
          sha256: _normalizeSha256(decoded['sha256']?.toString()),
          releaseNotes: decoded['notes']?.toString().trim(),
          comparison: comparison,
        );
      }
      lastError = '$lastError; version.json HTTP ${response.statusCode}';
    } catch (error) {
      lastError = '$lastError; version.json request failed: $error';
    }

    return _failed(currentVersion, lastError);
  }

  static AppUpdateInfo _fromVersion(
    _ParsedVersion latest, {
    required String? downloadUrl,
    required String? releaseNotes,
    required int comparison,
    int? sizeBytes,
    String? sha256,
  }) {
    final available = comparison > 0;
    return AppUpdateInfo(
      latestVersion: latest.name,
      latestBuildNumber: latest.buildNumber,
      isUpdateAvailable: available,
      downloadUrl: downloadUrl,
      apkAssetUrl: downloadUrl,
      apkSizeBytes: sizeBytes,
      apkSha256: sha256,
      releaseNotes: releaseNotes,
      checkSucceeded: true,
      errorMessage: available && downloadUrl == null
          ? 'Newer release has no trusted APK asset'
          : null,
    );
  }

  static AppUpdateInfo _failed(String currentVersion, String error) =>
      AppUpdateInfo(
        latestVersion: normalizeVersion(currentVersion),
        isUpdateAvailable: false,
        checkSucceeded: false,
        errorMessage: error,
      );

  static _ReleaseAsset? _findTrustedApk(dynamic assets) {
    if (assets is! List) return null;
    for (final asset in assets) {
      if (asset is! Map) continue;
      final name = asset['name']?.toString() ?? '';
      if (!name.toLowerCase().endsWith('.apk')) continue;
      final url = _trustedUrl(asset['browser_download_url']?.toString());
      if (url == null) continue;
      return _ReleaseAsset(
        url,
        int.tryParse(asset['size']?.toString() ?? ''),
        _normalizeSha256(asset['digest']?.toString()),
      );
    }
    return null;
  }

  /// GitHub asset digests look like `sha256:<hex>`; version.json stores hex.
  static String? _normalizeSha256(String? value) {
    final raw = value?.trim().toLowerCase() ?? '';
    if (raw.isEmpty) return null;
    final hex = raw.startsWith('sha256:') ? raw.substring(7) : raw;
    final isHex = RegExp(r'^[0-9a-f]{64}$').hasMatch(hex);
    return isHex ? hex : null;
  }

  static String? _trustedUrl(String? value) {
    final url = value?.trim() ?? '';
    return isTrustedHttpsUrl(url) ? url : null;
  }

  static _ParsedVersion? _parseVersion(String raw, String buildNumber) {
    final match = _versionPattern.firstMatch(raw.trim());
    if (match == null) return null;
    final name = match.group(1)!;
    final components = name.split('.').map(int.parse).toList();
    final taggedBuild = match.group(2);
    final build = int.tryParse(taggedBuild ?? buildNumber) ?? 0;
    return _ParsedVersion(name, components, build);
  }

  static int _compareParsed(_ParsedVersion a, _ParsedVersion b) {
    final length = a.components.length > b.components.length
        ? a.components.length
        : b.components.length;
    for (var i = 0; i < length; i++) {
      final left = i < a.components.length ? a.components[i] : 0;
      final right = i < b.components.length ? b.components[i] : 0;
      if (left != right) return left.compareTo(right);
    }
    return a.buildNumber.compareTo(b.buildNumber);
  }

  static String normalizeVersion(String raw) =>
      _parseVersion(raw, '0')?.name ?? '';

  /// Compares the numeric version name only, preserving the legacy helper API.
  static int compareSemVer(String a, String b) {
    final left = _parseVersion(a, '0');
    final right = _parseVersion(b, '0');
    if (left == null || right == null) return 0;
    final leftWithoutBuild = _ParsedVersion(left.name, left.components, 0);
    final rightWithoutBuild = _ParsedVersion(right.name, right.components, 0);
    return _compareParsed(leftWithoutBuild, rightWithoutBuild);
  }

  static int compareVersionAndBuild(
    String remoteVersion,
    String remoteBuildNumber,
    String currentVersion,
    String currentBuildNumber,
  ) {
    final remote = _parseVersion(remoteVersion, remoteBuildNumber);
    final current = _parseVersion(currentVersion, currentBuildNumber);
    if (remote == null || current == null) return 0;
    return _compareParsed(remote, current);
  }

  static bool isTrustedHttpsUrl(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.toLowerCase();
    return host == 'github.com' ||
        host.endsWith('.github.com') ||
        host == 'githubusercontent.com' ||
        host.endsWith('.githubusercontent.com');
  }
}
