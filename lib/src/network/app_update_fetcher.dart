import 'dart:convert';

import 'package:http/http.dart' as http;

class AppUpdateInfo {
  final String latestVersion;
  final String? downloadUrl;
  final String? apkAssetUrl;
  final String? releaseNotes;
  final bool isUpdateAvailable;
  final bool checkSucceeded;
  final String? errorMessage;

  const AppUpdateInfo({
    required this.latestVersion,
    this.downloadUrl,
    this.apkAssetUrl,
    this.releaseNotes,
    this.isUpdateAvailable = false,
    this.checkSucceeded = true,
    this.errorMessage,
  });
}

/// Checks for application updates from the original Kotlin TeleProxy repository:
/// `moshraheem-sudo/Mtproxy` (GitHub Releases API + `version.json` fallback).
class AppUpdateFetcher {
  static const String releasesApiUrl =
      'https://api.github.com/repos/moshraheem-sudo/Mtproxy/releases';
  static const String rawVersionJsonUrl =
      'https://raw.githubusercontent.com/moshraheem-sudo/Mtproxy/main/version.json';
  static const String fallbackReleasesUrl =
      'https://github.com/moshraheem-sudo/Mtproxy/releases/latest';

  final http.Client _client;

  AppUpdateFetcher({http.Client? client}) : _client = client ?? http.Client();

  Future<AppUpdateInfo> checkLatestRelease({
    String currentVersion = '1.0.0',
    String apiUrl = releasesApiUrl,
    Duration timeout = const Duration(seconds: 12),
  }) async {
    String? highestVersion;
    String? bestApkUrl;
    String? bestNotes;
    var anyNetworkSuccess = false;
    String? lastError;

    try {
      final response = await _client
          .get(
            Uri.parse(apiUrl),
            headers: {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'TeleProxy-Android/$currentVersion',
            },
          )
          .timeout(timeout);

      if (response.statusCode >= 200 && response.statusCode < 300) {
        anyNetworkSuccess = true;
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          for (final item in decoded) {
            if (item is! Map) continue;
            if (item['draft'] == true || item['prerelease'] == true) continue;

            String? apkInRelease;
            final assets = item['assets'];
            if (assets is List) {
              for (final asset in assets) {
                if (asset is! Map) continue;
                final name = asset['name']?.toString() ?? '';
                if (apkInRelease == null &&
                    name.toLowerCase().endsWith('.apk')) {
                  final candidate =
                      asset['browser_download_url']?.toString() ?? '';
                  if (isTrustedHttpsUrl(candidate)) {
                    apkInRelease = candidate;
                  }
                }
              }
            }

            final cleanTag = normalizeVersion(
              item['tag_name']?.toString() ?? '',
            );
            if (cleanTag.isNotEmpty) {
              final higherThanCurrent =
                  compareSemVer(cleanTag, currentVersion) > 0;
              final higherThanBest =
                  highestVersion == null ||
                  compareSemVer(cleanTag, highestVersion) > 0;
              if (higherThanCurrent && higherThanBest) {
                highestVersion = cleanTag;
                bestApkUrl = apkInRelease;
                bestNotes = item['body']?.toString().trim();
              }
            }
          }
        }
      } else {
        lastError = 'HTTP ${response.statusCode}';
      }
    } catch (e) {
      lastError = e.toString();
    }

    if (highestVersion == null) {
      try {
        final resp = await _client
            .get(
              Uri.parse(rawVersionJsonUrl),
              headers: {'User-Agent': 'TeleProxy-Android/$currentVersion'},
            )
            .timeout(timeout);
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          anyNetworkSuccess = true;
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final remoteVer = normalizeVersion(json['version']?.toString() ?? '');
          if (remoteVer.isNotEmpty &&
              compareSemVer(remoteVer, currentVersion) > 0) {
            highestVersion = remoteVer;
            final rawApk = json['apkUrl']?.toString() ?? '';
            bestApkUrl = isTrustedHttpsUrl(rawApk) ? rawApk : null;
            bestNotes = json['notes']?.toString().trim();
          }
        }
      } catch (e) {
        lastError ??= e.toString();
      }
    }

    if (highestVersion != null) {
      return AppUpdateInfo(
        latestVersion: highestVersion,
        isUpdateAvailable: bestApkUrl != null,
        downloadUrl: bestApkUrl,
        apkAssetUrl: bestApkUrl,
        releaseNotes: bestNotes,
        checkSucceeded: true,
        errorMessage: bestApkUrl == null
            ? 'Newer release has no trusted APK asset'
            : null,
      );
    }

    return AppUpdateInfo(
      latestVersion: currentVersion,
      isUpdateAvailable: false,
      checkSucceeded: anyNetworkSuccess,
      errorMessage: anyNetworkSuccess
          ? null
          : (lastError ?? 'Update check failed'),
    );
  }

  static String normalizeVersion(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '');
    final match = RegExp(r'\d+(?:\.\d+){0,2}').firstMatch(cleaned);
    return match?.group(0) ?? '';
  }

  static int compareSemVer(String a, String b) {
    final pa = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final pb = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (var i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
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
