import 'package:flutter/services.dart';

/// Platform channel bridge to Android native services:
/// - Telegram client detection & proxy intent launch
/// - Foreground stability service
/// - WorkManager periodic sync
/// - SecurityGuard APK integrity check
/// - AppUpdateDownloader APK download & install
class NativeBridge {
  static const MethodChannel _channel = MethodChannel('com.aistudio.teleproxy.kxqrmv/native');
  static const EventChannel _updateProgressChannel =
      EventChannel('com.aistudio.teleproxy.kxqrmv/update_progress');

  Stream<Map<dynamic, dynamic>> get updateProgressStream =>
      _updateProgressChannel.receiveBroadcastStream().cast<Map<dynamic, dynamic>>();

  Future<List<String>> detectTelegramClients() async {
    try {
      final result = await _channel.invokeListMethod<String>('detectTelegramClients');
      return result ?? const [];
    } on PlatformException {
      return const [];
    } on MissingPluginException {
      return const [];
    }
  }

  Future<bool> openProxyInTelegram(String tgLink, {String? preferredPackage}) async {
    try {
      final result = await _channel.invokeMethod<bool>('openProxyInTelegram', {
        'tgLink': tgLink,
        'preferredPackage': preferredPackage,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> setStabilityServiceEnabled(bool enabled) async {
    try {
      final result = await _channel.invokeMethod<bool>('setStabilityServiceEnabled', {
        'enabled': enabled,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> schedulePeriodicSync(bool enabled, int intervalMinutes) async {
    try {
      final result = await _channel.invokeMethod<bool>('schedulePeriodicSync', {
        'enabled': enabled,
        'intervalMinutes': intervalMinutes,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> verifyAppIntegrity() async {
    try {
      final result = await _channel.invokeMethod<bool>('verifyAppIntegrity');
      return result ?? true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<bool> downloadAndInstallUpdate(
    String apkUrl, {
    String currentVersion = '1.0.0',
    String? versionLabel,
    String? expectedSha256,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>('downloadAndInstallUpdate', {
        'url': apkUrl,
        'currentVersion': currentVersion,
        'version': versionLabel ?? currentVersion,
        'sha256': expectedSha256,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Posts a single system notification for a newly detected update.
  Future<bool> notifyUpdateAvailable(String versionLabel) async {
    try {
      return await _channel.invokeMethod<bool>('notifyUpdateAvailable', {
            'version': versionLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// Clears a finished download when its target build is already installed.
  Future<bool> clearUpdateStateIfInstalled(String installedLabel) async {
    try {
      return await _channel.invokeMethod<bool>('clearUpdateStateIfInstalled', {
            'installedLabel': installedLabel,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    try {
      final result = await _channel.invokeMethod<bool>('canRequestPackageInstalls');
      return result ?? true;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<bool> openInstallPermissionSettings() async {
    try {
      final result = await _channel.invokeMethod<bool>('openInstallPermissionSettings');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> cancelUpdateDownload() async {
    try {
      await _channel.invokeMethod<bool>('cancelUpdateDownload');
    } catch (_) {}
  }

  Future<bool> pauseUpdateDownload() async {
    try {
      return await _channel.invokeMethod<bool>('pauseUpdateDownload') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> resumeUpdateDownload({String currentVersion = '2.0.0'}) async {
    try {
      return await _channel.invokeMethod<bool>('resumeUpdateDownload', {
        'currentVersion': currentVersion,
      }) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>> getPersistedDownloadState() async {
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>('getPersistedDownloadState');
      return map ?? const {};
    } catch (_) {
      return const {};
    }
  }

  Future<bool> openDownloadFolder() async {
    try {
      return await _channel.invokeMethod<bool>('openDownloadFolder') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> installDownloadedApk({String currentVersion = '2.0.0'}) async {
    try {
      return await _channel.invokeMethod<bool>('installDownloadedApk', {
        'currentVersion': currentVersion,
      }) ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> saveQrImageToGallery(Uint8List pngBytes, String fileName) async {
    try {
      final result = await _channel.invokeMethod<bool>('saveQrImageToGallery', {
        'bytes': pngBytes,
        'fileName': fileName,
      });
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
