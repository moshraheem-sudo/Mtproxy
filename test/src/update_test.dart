import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teleproxy_flutter/src/network/app_update_fetcher.dart';

void main() {
  group('AppUpdateFetcher (moshraheem-sudo/Mtproxy)', () {
    test('SemVer normalization, comparison, and trusted HTTPS validation', () {
      expect(AppUpdateFetcher.normalizeVersion('v1.2.3'), '1.2.3');
      expect(AppUpdateFetcher.compareSemVer('1.2.0', '1.0.0'), greaterThan(0));
      expect(AppUpdateFetcher.compareSemVer('1.0.0', '1.0.0'), 0);
      expect(AppUpdateFetcher.compareSemVer('0.9.0', '1.0.0'), lessThan(0));

      expect(
        AppUpdateFetcher.isTrustedHttpsUrl(
          'https://github.com/moshraheem-sudo/Mtproxy/releases',
        ),
        isTrue,
      );
      expect(
        AppUpdateFetcher.isTrustedHttpsUrl(
          'http://github.com/moshraheem-sudo/Mtproxy/releases',
        ),
        isFalse,
      );
      expect(
        AppUpdateFetcher.isTrustedHttpsUrl('https://evil.example.com/app.apk'),
        isFalse,
      );
    });

    test('checkLatestRelease detects newer release with trusted APK asset and ignores older', () async {
      final client = MockClient((request) async {
        if (request.url.toString() == AppUpdateFetcher.releasesApiUrl) {
          return http.Response(
            jsonEncode([
              {
                'tag_name': 'v1.2.0',
                'draft': false,
                'prerelease': false,
                'html_url': 'https://github.com/moshraheem-sudo/Mtproxy/releases/tag/v1.2.0',
                'assets': [
                  {
                    'name': 'TeleProxy-1.2.0.apk',
                    'browser_download_url': 'https://github.com/moshraheem-sudo/Mtproxy/releases/download/v1.2.0/TeleProxy-1.2.0.apk',
                  },
                ],
              },
              {'tag_name': 'v0.9.0', 'draft': false, 'prerelease': false},
            ]),
            200,
          );
        }
        return http.Response('Not found', 404);
      });

      final fetcher = AppUpdateFetcher(client: client);
      final info = await fetcher.checkLatestRelease(currentVersion: '1.0.0');
      expect(info.checkSucceeded, isTrue);
      expect(info.isUpdateAvailable, isTrue);
      expect(info.latestVersion, '1.2.0');
      expect(
        info.apkAssetUrl,
        'https://github.com/moshraheem-sudo/Mtproxy/releases/download/v1.2.0/TeleProxy-1.2.0.apk',
      );
    });

    test(
      'checkLatestRelease reports failure cleanly on network error',
      () async {
        final client = MockClient((_) async => throw Exception('No internet'));
        final fetcher = AppUpdateFetcher(client: client);
        final info = await fetcher.checkLatestRelease(currentVersion: '1.0.0');
        expect(info.checkSucceeded, isFalse);
        expect(info.isUpdateAvailable, isFalse);
        expect(info.errorMessage, isNotNull);
      },
    );

    test('newer tag without an APK cannot be downloaded', () async {
      final client = MockClient((request) async {
        if (request.url.toString() == AppUpdateFetcher.releasesApiUrl) {
          return http.Response(
            jsonEncode([
              {
                'tag_name': 'v2.1.0',
                'html_url': 'https://github.com/moshraheem-sudo/Mtproxy/releases/tag/v2.1.0',
                'assets': [],
              },
            ]),
            200,
          );
        }
        return http.Response('Not found', 404);
      });
      final info = await AppUpdateFetcher(client: client)
          .checkLatestRelease(currentVersion: '2.0.0');
      expect(info.latestVersion, '2.1.0');
      expect(info.isUpdateAvailable, isFalse);
      expect(info.downloadUrl, isNull);
      expect(info.errorMessage, contains('no trusted APK'));
    });
  });
}
