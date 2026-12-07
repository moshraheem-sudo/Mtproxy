import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teleproxy_flutter/src/data/proxy_database.dart';
import 'package:teleproxy_flutter/src/data/settings_store.dart';
import 'package:teleproxy_flutter/src/i18n/app_strings.dart';
import 'package:teleproxy_flutter/src/models/proxy_entity.dart';
import 'package:teleproxy_flutter/src/native/native_bridge.dart';
import 'package:teleproxy_flutter/src/network/app_update_fetcher.dart';
import 'package:teleproxy_flutter/src/state/teleproxy_controller.dart';
import 'package:teleproxy_flutter/src/ui/screens/settings_screen.dart';

Map<String, dynamic> _release(
  String tag, {
  List<Map<String, Object?>> assets = const [],
}) => {'tag_name': tag, 'draft': false, 'prerelease': false, 'assets': assets};

Map<String, Object?> _apk(String url) => {
  'name': 'TeleProxy.apk',
  'browser_download_url': url,
};

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'TeleProxy',
      packageName: 'com.aistudio.teleproxy.kxqrmv',
      version: '2.0.0',
      buildNumber: '20000',
      buildSignature: '',
    );
  });

  group('AppUpdateFetcher (moshraheem-sudo/Mtproxy)', () {
    test('normalizes numeric names and compares Android build numbers', () {
      expect(AppUpdateFetcher.normalizeVersion('v1.2.3'), '1.2.3');
      expect(AppUpdateFetcher.normalizeVersion('2.0.0+20000'), '2.0.0');
      expect(AppUpdateFetcher.compareSemVer('1.2.0', '1.0.0'), greaterThan(0));
      expect(AppUpdateFetcher.compareSemVer('1.0.0', '1.0.0'), 0);
      expect(
        AppUpdateFetcher.compareVersionAndBuild(
          '2.0.0+20001',
          '0',
          '2.0.0',
          '20000',
        ),
        greaterThan(0),
      );
      expect(
        AppUpdateFetcher.compareVersionAndBuild(
          '2.0.0+20000',
          '0',
          '2.0.0',
          '20000',
        ),
        0,
      );
      expect(
        AppUpdateFetcher.isTrustedHttpsUrl(
          'https://github.com/moshraheem-sudo/Mtproxy/releases',
        ),
        isTrue,
      );
      expect(
        AppUpdateFetcher.isTrustedHttpsUrl('http://github.com/example.apk'),
        isFalse,
      );
      expect(
        AppUpdateFetcher.isTrustedHttpsUrl('https://evil.example.com/app.apk'),
        isFalse,
      );
    });

    test('valid current release tag confirms up to date without fallback 404', () async {
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.toString(), AppUpdateFetcher.releasesApiUrl);
        return http.Response(
          '[${jsonEncode(_release('2.0.0+20000', assets: [_apk('https://github.com/moshraheem-sudo/Mtproxy/releases/download/2.0.0%2B20000/app-release.apk')]))}]',
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final info = await AppUpdateFetcher(client: client).checkLatestRelease(
        currentVersion: '2.0.0',
        currentBuildNumber: '20000',
      );

      expect(requests, 1);
      expect(info.checkSucceeded, isTrue);
      expect(info.isUpdateAvailable, isFalse);
      expect(info.latestVersion, '2.0.0');
      expect(info.latestBuildNumber, 20000);
    });

    test(
      'higher build with the same version name is an available update',
      () async {
        final client = MockClient(
          (_) async => http.Response(
            jsonEncode([
              _release(
                '2.0.0+20001',
                assets: [
                  _apk(
                    'https://github.com/moshraheem-sudo/Mtproxy/releases/download/2.0.0%2B20001/app-release.apk',
                  ),
                ],
              ),
            ]),
            200,
          ),
        );

        final info = await AppUpdateFetcher(client: client).checkLatestRelease(
          currentVersion: '2.0.0',
          currentBuildNumber: '20000',
        );

        expect(info.checkSucceeded, isTrue);
        expect(info.isUpdateAvailable, isTrue);
        expect(info.latestVersion, '2.0.0');
        expect(info.latestBuildNumber, 20001);
        expect(info.apkAssetUrl, contains('app-release.apk'));
      },
    );

    test(
      'newer release remains UpdateAvailable when it has no trusted APK',
      () async {
        final client = MockClient(
          (_) async =>
              http.Response(jsonEncode([_release('2.1.0+21000')]), 200),
        );
        final info = await AppUpdateFetcher(client: client).checkLatestRelease(
          currentVersion: '2.0.0',
          currentBuildNumber: '20000',
        );

        expect(info.checkSucceeded, isTrue);
        expect(info.isUpdateAvailable, isTrue);
        expect(info.apkAssetUrl, isNull);
        expect(info.errorMessage, contains('no trusted APK'));
      },
    );

    test(
      'malformed successful HTTP response and missing fallback are Error',
      () async {
        final client = MockClient((request) async {
          if (request.url.toString() == AppUpdateFetcher.releasesApiUrl) {
            return http.Response('{"releases":[]}', 200);
          }
          return http.Response('Not Found', 404);
        });
        final info = await AppUpdateFetcher(client: client).checkLatestRelease(
          currentVersion: '2.0.0',
          currentBuildNumber: '20000',
        );

        expect(info.checkSucceeded, isFalse);
        expect(info.isUpdateAvailable, isFalse);
        expect(info.errorMessage, contains('HTTP 404'));
      },
    );

    test('release asset exposes published size and sha256 digest', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode([
            {
              'tag_name': '2.0.1+20003',
              'draft': false,
              'prerelease': false,
              'assets': [
                {
                  'name': 'TeleProxy-2.0.1+20003.apk',
                  'size': 53100000,
                  'digest': 'sha256:${'a' * 64}',
                  'browser_download_url':
                      'https://github.com/moshraheem-sudo/Mtproxy/releases/download/2.0.1%2B20003/TeleProxy-2.0.1%2B20003.apk',
                },
              ],
            },
          ]),
          200,
        ),
      );
      final info = await AppUpdateFetcher(client: client).checkLatestRelease(
        currentVersion: '2.0.1',
        currentBuildNumber: '20002',
      );

      expect(info.isUpdateAvailable, isTrue);
      expect(info.latestBuildNumber, 20003);
      expect(info.apkSizeBytes, 53100000);
      expect(info.apkSha256, 'a' * 64);
    });

    test('valid version.json fallback handles a newer named version', () async {
      final client = MockClient((request) async {
        if (request.url.toString() == AppUpdateFetcher.releasesApiUrl) {
          return http.Response('rate limited', 403);
        }
        return http.Response(
          jsonEncode({
            'version': '2.1.0',
            'buildNumber': 21000,
            'apkUrl': 'https://github.com/moshraheem-sudo/Mtproxy/app.apk',
            'apkSize': 52000000,
            'sha256': 'b' * 64,
          }),
          200,
        );
      });
      final info = await AppUpdateFetcher(client: client).checkLatestRelease(
        currentVersion: '2.0.0',
        currentBuildNumber: '20000',
      );

      expect(info.checkSucceeded, isTrue);
      expect(info.isUpdateAvailable, isTrue);
      expect(info.latestBuildNumber, 21000);
      expect(info.apkSizeBytes, 52000000);
      expect(info.apkSha256, 'b' * 64);
    });

    test(
      'offline check is Error and a later manual retry can succeed',
      () async {
        var requests = 0;
        final client = MockClient((request) async {
          requests++;
          if (requests < 3) throw const SocketException('No network');
          return http.Response(jsonEncode([_release('2.0.0+20000')]), 200);
        });
        final fetcher = AppUpdateFetcher(client: client);
        final failed = await fetcher.checkLatestRelease(
          currentVersion: '2.0.0',
          currentBuildNumber: '20000',
        );
        final retried = await fetcher.checkLatestRelease(
          currentVersion: '2.0.0',
          currentBuildNumber: '20000',
        );

        expect(failed.checkSucceeded, isFalse);
        expect(retried.checkSucceeded, isTrue);
        expect(retried.isUpdateAvailable, isFalse);
      },
    );
  });

  group('TeleProxyController update state', () {
    test(
      'manual check exposes Checking then UpToDate and stores success time',
      () async {
        final pending = Completer<AppUpdateInfo>();
        final fetcher = _QueuedUpdateFetcher([() => pending.future]);
        final controller = _TestController(fetcher);
        addTearDown(controller.dispose);

        final check = controller.checkForUpdates();
        expect(controller.updateStatus, AppUpdateStatus.checking);
        pending.complete(
          const AppUpdateInfo(latestVersion: '1.0.0', checkSucceeded: true),
        );
        await check;

        expect(controller.updateStatus, AppUpdateStatus.upToDate);
        expect(controller.lastSuccessfulUpdateCheckAt, isNotNull);
        expect(controller.lastFailedUpdateAttemptAt, isNull);
      },
    );

    test('startup automatic check runs when enabled', () async {
      final fetcher = _QueuedUpdateFetcher([
        () async =>
            const AppUpdateInfo(latestVersion: '1.0.0', checkSucceeded: true),
      ]);
      final controller = _TestController(fetcher);
      addTearDown(controller.dispose);

      await controller.initialize();
      await fetcher.firstCall.future.timeout(const Duration(seconds: 2));
      await Future<void>.delayed(Duration.zero);

      expect(fetcher.calls, 1);
      expect(controller.updateStatus, AppUpdateStatus.upToDate);
    });

    test(
      'failed retry never replaces last successful time or claims up to date',
      () async {
        final fetcher = _QueuedUpdateFetcher([
          () async =>
              const AppUpdateInfo(latestVersion: '1.0.0', checkSucceeded: true),
          () async => const AppUpdateInfo(
            latestVersion: '1.0.0',
            checkSucceeded: false,
            errorMessage: 'offline',
          ),
        ]);
        final controller = _TestController(fetcher);
        addTearDown(controller.dispose);

        await controller.checkForUpdates();
        final successfulAt = controller.lastSuccessfulUpdateCheckAt;
        await controller.checkForUpdates();

        expect(controller.updateStatus, AppUpdateStatus.error);
        expect(controller.availableUpdate!.checkSucceeded, isFalse);
        expect(controller.lastSuccessfulUpdateCheckAt, successfulAt);
        expect(controller.lastFailedUpdateAttemptAt, isNotNull);
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getInt('last_successful_update_check_ms'), isNotNull);
        expect(prefs.getInt('last_failed_update_attempt_ms'), isNotNull);
      },
    );

    test('newer release without APK is still UpdateAvailable', () async {
      final fetcher = _QueuedUpdateFetcher([
        () async => const AppUpdateInfo(
          latestVersion: '2.1.0',
          isUpdateAvailable: true,
          checkSucceeded: true,
          errorMessage: 'Newer release has no trusted APK asset',
        ),
      ]);
      final controller = _TestController(fetcher);
      addTearDown(controller.dispose);

      await controller.checkForUpdates();

      expect(controller.updateStatus, AppUpdateStatus.updateAvailable);
      expect(await controller.downloadUpdate(), isFalse);
    });

    test('download lifecycle has its own Downloading state', () async {
      final fetcher = _QueuedUpdateFetcher([
        () async => const AppUpdateInfo(
          latestVersion: '2.1.0',
          isUpdateAvailable: true,
          checkSucceeded: true,
          apkAssetUrl: 'https://github.com/moshraheem-sudo/Mtproxy/app.apk',
        ),
      ]);
      final controller = _TestController(fetcher);
      addTearDown(controller.dispose);

      await controller.checkForUpdates();
      expect(controller.updateStatus, AppUpdateStatus.updateAvailable);
      expect(await controller.downloadUpdate(), isTrue);
      expect(controller.updateStatus, AppUpdateStatus.downloading);
    });

    test('update prompt shows once and is dismissed for that build', () async {
      final fetcher = _QueuedUpdateFetcher([
        () async => const AppUpdateInfo(
          latestVersion: '2.0.1',
          latestBuildNumber: 20003,
          isUpdateAvailable: true,
          checkSucceeded: true,
          apkAssetUrl: 'https://github.com/moshraheem-sudo/Mtproxy/app.apk',
        ),
      ]);
      final controller = _TestController(fetcher);
      addTearDown(controller.dispose);

      expect(controller.shouldPromptForUpdate, isFalse);
      await controller.checkForUpdates();
      expect(controller.latestUpdateLabel, '2.0.1+20003');
      expect(controller.shouldPromptForUpdate, isTrue);

      controller.dismissUpdatePrompt();
      expect(controller.shouldPromptForUpdate, isFalse);
    });

    test('native error keys are translated, never shown raw', () {
      final ar = AppStrings.of(AppLanguage.arabic);
      final en = AppStrings.of(AppLanguage.english);
      expect(ar.updateErrorText('apk_downgrade_blocked'), isNot(contains('apk_')));
      expect(ar.updateErrorText('apk_already_installed'), contains('مثبت'));
      expect(ar.updateErrorText('http_404'), contains('404'));
      expect(en.updateErrorText('apk_hash_mismatch'), contains('checksum'));
      expect(ar.updateErrorText('apk_signature_mismatch'), contains('توقيع'));
    });

    test('ready download without a target label is never installable', () {
      final controller = _TestController(
        _QueuedUpdateFetcher([]),
        forcedDownloadStatus: 'ready',
        forcedFileExists: true,
      );
      addTearDown(controller.dispose);

      expect(controller.canInstallDownloadedUpdate, isFalse);
    });

    test('ready download for the installed build is not installable', () async {
      final fetcher = _QueuedUpdateFetcher([
        () async => const AppUpdateInfo(
          latestVersion: '2.0.1',
          latestBuildNumber: 20002,
          isUpdateAvailable: true,
          checkSucceeded: true,
          apkAssetUrl: 'https://github.com/moshraheem-sudo/Mtproxy/app.apk',
        ),
      ]);
      final controller = _TestController(
        fetcher,
        forcedDownloadStatus: 'ready',
        forcedFileExists: true,
        forcedUpdateLabel: '2.0.0+20000',
      );
      addTearDown(controller.dispose);

      await controller.checkForUpdates();

      expect(controller.canInstallDownloadedUpdate, isFalse);
    });

    testWidgets(
      'persisted download failure is not labeled as update-check failure',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 1200);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final fetcher = _QueuedUpdateFetcher([
          () async =>
              const AppUpdateInfo(latestVersion: '1.0.0', checkSucceeded: true),
        ]);
        final controller = _TestController(
          fetcher,
          forcedDownloadStatus: 'error',
        );
        addTearDown(controller.dispose);

        await controller.checkForUpdates();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SettingsScreen(
                controller: controller,
                strings: AppStrings.of(AppLanguage.arabic),
              ),
            ),
          ),
        );
        await tester.pump();

        expect(controller.updateStatus, AppUpdateStatus.upToDate);
        expect(find.text('التطبيق محدّث إلى آخر إصدار'), findsOneWidget);
        expect(find.text('تعذر تنزيل التحديث'), findsOneWidget);
        expect(
          find.text('تعذر التحقق من التحديثات، تحقق من الاتصال'),
          findsNothing,
        );
      },
    );
  });
}

class _QueuedUpdateFetcher extends AppUpdateFetcher {
  _QueuedUpdateFetcher(this.responses)
    : super(
        client: MockClient((_) async {
          throw StateError(
            'The injected response queue should handle all calls.',
          );
        }),
      );
  final List<Future<AppUpdateInfo> Function()> responses;
  final Completer<void> firstCall = Completer<void>();
  var calls = 0;

  @override
  Future<AppUpdateInfo> checkLatestRelease({
    String currentVersion = '1.0.0',
    String currentBuildNumber = '0',
    String apiUrl = AppUpdateFetcher.releasesApiUrl,
    Duration timeout = const Duration(seconds: 12),
  }) {
    calls++;
    if (!firstCall.isCompleted) firstCall.complete();
    return responses.removeAt(0)();
  }
}

class _EmptyProxyDatabase extends ProxyDatabase {
  @override
  Future<List<ProxyEntity>> getAllProxies() async => [];
}

class _TestController extends TeleProxyController {
  _TestController(
    AppUpdateFetcher fetcher, {
    NativeBridge? nativeBridge,
    this.forcedDownloadStatus,
    this.forcedFileExists,
    this.forcedUpdateLabel,
  }) : super(
         db: _EmptyProxyDatabase(),
         updateFetcher: fetcher,
         nativeBridge: nativeBridge ?? _FakeNativeBridge(),
       );

  final String? forcedDownloadStatus;
  final bool? forcedFileExists;
  final String? forcedUpdateLabel;

  @override
  String get downloadStatus => forcedDownloadStatus ?? super.downloadStatus;

  @override
  bool get downloadedFileExists => forcedFileExists ?? super.downloadedFileExists;

  @override
  String? get downloadedUpdateLabel =>
      forcedUpdateLabel ?? super.downloadedUpdateLabel;

  @override
  Future<void> syncNow() async {}
}

class _FakeNativeBridge extends NativeBridge {
  @override
  Future<List<String>> detectTelegramClients() async => [];

  @override
  Future<bool> verifyAppIntegrity() async => true;

  @override
  Future<bool> canRequestPackageInstalls() async => true;

  @override
  Future<Map<String, dynamic>> getPersistedDownloadState() async => const {};

  @override
  Stream<Map<dynamic, dynamic>> get updateProgressStream =>
      const Stream.empty();

  @override
  Future<bool> downloadAndInstallUpdate(
    String apkUrl, {
    String currentVersion = '1.0.0',
    String? versionLabel,
    String? expectedSha256,
  }) async => true;

  @override
  Future<bool> notifyUpdateAvailable(String versionLabel) async => true;

  @override
  Future<bool> clearUpdateStateIfInstalled(String installedLabel) async => true;
}
