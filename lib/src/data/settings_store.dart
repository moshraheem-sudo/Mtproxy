import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguage { arabic, english }

enum AppThemeMode { system, light, dark }

enum SyncStateCode { idle, working, noneWorking, error }

/// Persistent user settings store (replaces `SettingsDataStore.kt`).
class SettingsStore {
  static const _kLanguage = 'app_language';
  static const _kThemeMode = 'app_theme_mode';
  static const _kAutoSync = 'auto_sync_enabled';
  static const _kSyncIntervalMinutes = 'sync_interval_minutes';
  static const _kAutoFailover = 'auto_failover_enabled';
  static const _kStabilityService = 'stability_service_enabled';
  static const _kLastSyncTimestamp = 'last_sync_timestamp';
  static const _kActiveProxyId = 'active_proxy_id';
  static const _kAutoUpdateCheck = 'auto_update_check';
  static const _kAutoUpdateDownload = 'auto_update_download';
  static const _kUpdateWifiOnly = 'update_wifi_only';
  static const _kLastSuccessfulUpdateCheck = 'last_successful_update_check_ms';
  static const _kLastFailedUpdateAttempt = 'last_failed_update_attempt_ms';

  Future<AppLanguage> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_kLanguage);
    return val == 'en' ? AppLanguage.english : AppLanguage.arabic;
  }

  Future<void> setLanguage(AppLanguage lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLanguage,
      lang == AppLanguage.english ? 'en' : 'ar',
    );
  }

  Future<AppThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final val = prefs.getString(_kThemeMode);
    switch (val) {
      case 'light':
        return AppThemeMode.light;
      case 'dark':
        return AppThemeMode.dark;
      default:
        return AppThemeMode.system;
    }
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final val = switch (mode) {
      AppThemeMode.light => 'light',
      AppThemeMode.dark => 'dark',
      AppThemeMode.system => 'system',
    };
    await prefs.setString(_kThemeMode, val);
  }

  Future<bool> getAutoSync() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoSync) ?? true;
  }

  Future<void> setAutoSync(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoSync, enabled);
  }

  Future<int> getSyncIntervalMinutes() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kSyncIntervalMinutes) ?? 30;
  }

  Future<void> setSyncIntervalMinutes(int minutes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kSyncIntervalMinutes, minutes);
  }

  Future<bool> getAutoFailover() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoFailover) ?? true;
  }

  Future<void> setAutoFailover(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoFailover, enabled);
  }

  Future<bool> getStabilityService() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kStabilityService) ?? false;
  }

  Future<void> setStabilityService(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kStabilityService, enabled);
  }

  Future<int> getLastSyncTimestamp() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastSyncTimestamp) ?? 0;
  }

  Future<void> setLastSyncTimestamp(int timestampMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastSyncTimestamp, timestampMs);
  }

  Future<String?> getActiveProxyId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kActiveProxyId);
  }

  Future<void> setActiveProxyId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(_kActiveProxyId);
    } else {
      await prefs.setString(_kActiveProxyId, id);
    }
  }

  Future<bool> getAutoUpdateCheck() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoUpdateCheck) ?? true;
  }

  Future<void> setAutoUpdateCheck(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoUpdateCheck, enabled);
  }

  Future<bool> getAutoUpdateDownload() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kAutoUpdateDownload) ?? false;
  }

  Future<void> setAutoUpdateDownload(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoUpdateDownload, enabled);
  }

  Future<bool> getUpdateWifiOnly() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_kUpdateWifiOnly) ?? true;
  }

  Future<void> setUpdateWifiOnly(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kUpdateWifiOnly, enabled);
  }

  Future<int?> getLastSuccessfulUpdateCheckMs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastSuccessfulUpdateCheck);
  }

  Future<void> setLastSuccessfulUpdateCheckMs(int timestampMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastSuccessfulUpdateCheck, timestampMs);
  }

  Future<int?> getLastFailedUpdateAttemptMs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_kLastFailedUpdateAttempt);
  }

  Future<void> setLastFailedUpdateAttemptMs(int timestampMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kLastFailedUpdateAttempt, timestampMs);
  }
}
