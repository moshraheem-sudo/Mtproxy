import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teleproxy_flutter/src/native/native_bridge.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('NativeBridge MethodChannel', () {
    const channel = MethodChannel('com.aistudio.teleproxy.kxqrmv/native');
    final bridge = NativeBridge();

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('detectTelegramClients returns mocked package list', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'detectTelegramClients') {
          return <String>['org.telegram.messenger'];
        }
        return null;
      });

      final clients = await bridge.detectTelegramClients();
      expect(clients, ['org.telegram.messenger']);
    });

    test('openProxyInTelegram passes tgLink and returns true', () async {
      String? receivedLink;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'openProxyInTelegram') {
          final args = call.arguments as Map<Object?, Object?>;
          receivedLink = args['tgLink'] as String?;
          return true;
        }
        return false;
      });

      final ok = await bridge.openProxyInTelegram('tg://proxy?server=1.2.3.4&port=443&secret=abc');
      expect(ok, isTrue);
      expect(receivedLink, 'tg://proxy?server=1.2.3.4&port=443&secret=abc');
    });

    test('setStabilityServiceEnabled, schedulePeriodicSync, verifyAppIntegrity', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => true);

      expect(await bridge.setStabilityServiceEnabled(true), isTrue);
      expect(await bridge.schedulePeriodicSync(true, 30), isTrue);
      expect(await bridge.verifyAppIntegrity(), isTrue);
    });

    test('saveQrImageToGallery passes PNG bytes and fileName via MethodChannel', () async {
      String? capturedName;
      int? capturedLen;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'saveQrImageToGallery') {
          final args = call.arguments as Map<Object?, Object?>;
          capturedName = args['fileName'] as String?;
          capturedLen = (args['bytes'] as Uint8List?)?.length;
          return true;
        }
        return false;
      });

      final ok = await bridge.saveQrImageToGallery(Uint8List.fromList([137, 80, 78, 71]), 'qr.png');
      expect(ok, isTrue);
      expect(capturedName, 'qr.png');
      expect(capturedLen, 4);
    });

    test('update manager lifecycle methods invoke expected MethodChannel methods', () async {
      final called = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        called.add(call.method);
        if (call.method == 'getPersistedDownloadState') {
          return <String, dynamic>{'status': 'paused', 'downloadedBytes': 1024, 'totalBytes': 4096};
        }
        return true;
      });

      final state = await bridge.getPersistedDownloadState();
      expect(state['status'], 'paused');
      expect(await bridge.pauseUpdateDownload(), isTrue);
      expect(await bridge.resumeUpdateDownload(currentVersion: '2.0.0'), isTrue);
      expect(await bridge.openDownloadFolder(), isTrue);
      expect(await bridge.installDownloadedApk(currentVersion: '2.0.0'), isTrue);
      await bridge.cancelUpdateDownload();
      expect(called, [
        'getPersistedDownloadState',
        'pauseUpdateDownload',
        'resumeUpdateDownload',
        'openDownloadFolder',
        'installDownloadedApk',
        'cancelUpdateDownload',
      ]);
    });
  });
}
