import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/proxy_database.dart';
import '../data/settings_store.dart';
import '../models/proxy_entity.dart';
import '../native/native_bridge.dart';
import '../network/app_update_fetcher.dart';
import '../network/mtproto_fetcher.dart';
import '../network/proxy_connectivity_tester.dart';
import 'smart_connection_coordinator.dart';

enum AppUpdateStatus {
  idle,
  checking,
  upToDate,
  updateAvailable,
  error,
  downloading,
}

enum ProxyFilter { all, working, favorites }

class TeleProxyController extends ChangeNotifier {
  final ProxyDatabase _db;
  final SettingsStore _settings;
  final MtprotoFetcher _fetcher;
  final ProxyConnectivityTester _tester;
  final AppUpdateFetcher _updateFetcher;
  final NativeBridge _nativeBridge;
  final SmartConnectionCoordinator _smartCoordinator;

  List<ProxyEntity> _proxies = [];
  ProxyEntity? _activeProxy;
  ProxyFilter _filter = ProxyFilter.all;

  AppLanguage _language = AppLanguage.arabic;
  AppThemeMode _themeMode = AppThemeMode.system;
  bool _autoSync = true;
  int _syncIntervalMinutes = 30;
  bool _autoFailover = true;
  bool _stabilityService = false;
  int _lastSyncTimestamp = 0;

  bool _isSyncing = false;
  bool _isCheckingAll = false;
  int _checkedCount = 0;
  int _totalToCheck = 0;
  SyncStateCode _syncState = SyncStateCode.idle;
  String? _syncError;

  List<String> _detectedClients = [];
  AppUpdateInfo? _availableUpdate;
  bool _integrityVerified = true;
  String _appVersion = '1.0.0';
  String _appBuildNumber = '0';
  DateTime? _lastSuccessfulUpdateCheckAt;
  DateTime? _lastFailedUpdateAttemptAt;
  bool _isCheckingUpdates = false;
  AppUpdateStatus _updateStatus = AppUpdateStatus.idle;
  bool _autoUpdateCheck = true;
  bool _autoUpdateDownload = false;
  bool _updateWifiOnly = true;
  bool _canInstallPackages = true;
  bool _downloadedFileExists = false;
  String _downloadStatus = 'idle';
  int _downloadedBytes = 0;
  int _totalBytes = 0;
  String? _downloadError;
  String? _downloadedUpdateLabel;
  int _downloadSpeedBytesPerSecond = 0;
  int _lastSpeedSampleBytes = 0;
  int _lastSpeedSampleMs = 0;
  Timer? _updateCheckTimer;
  String? _dismissedUpdateLabel;
  StreamSubscription<Map<dynamic, dynamic>>? _updateProgressSub;
  SmartConnectPhase _smartPhase = SmartConnectPhase.ready;
  bool _smartCancelled = false;
  String? _preferredTelegramPackage;

  TeleProxyController({
    ProxyDatabase? db,
    SettingsStore? settings,
    MtprotoFetcher? fetcher,
    ProxyConnectivityTester? tester,
    AppUpdateFetcher? updateFetcher,
    NativeBridge? nativeBridge,
    SmartConnectionCoordinator? smartCoordinator,
  }) : _db = db ?? ProxyDatabase(),
       _settings = settings ?? SettingsStore(),
       _fetcher = fetcher ?? MtprotoFetcher(),
       _tester = tester ?? ProxyConnectivityTester(),
       _updateFetcher = updateFetcher ?? AppUpdateFetcher(),
       _nativeBridge = nativeBridge ?? NativeBridge(),
       _smartCoordinator =
           smartCoordinator ?? SmartConnectionCoordinator(tester: tester);

  List<ProxyEntity> get proxies => _proxies;
  ProxyEntity? get activeProxy => _activeProxy;
  ProxyFilter get filter => _filter;
  AppLanguage get language => _language;
  AppThemeMode get themeMode => _themeMode;
  bool get autoSync => _autoSync;
  int get syncIntervalMinutes => _syncIntervalMinutes;
  bool get autoFailover => _autoFailover;
  bool get stabilityService => _stabilityService;
  int get lastSyncTimestamp => _lastSyncTimestamp;
  bool get isSyncing => _isSyncing;
  bool get isCheckingAll => _isCheckingAll;
  int get checkedCount => _checkedCount;
  int get totalToCheck => _totalToCheck;
  SyncStateCode get syncState => _syncState;
  String? get syncError => _syncError;
  List<String> get detectedClients => _detectedClients;
  AppUpdateInfo? get availableUpdate => _availableUpdate;
  bool get integrityVerified => _integrityVerified;
  String get appVersion => _appVersion;
  String get appBuildNumber => _appBuildNumber;
  DateTime? get lastSuccessfulUpdateCheckAt => _lastSuccessfulUpdateCheckAt;
  DateTime? get lastFailedUpdateAttemptAt => _lastFailedUpdateAttemptAt;
  DateTime? get lastUpdateCheckAt => _lastSuccessfulUpdateCheckAt;
  bool get isCheckingUpdates => _isCheckingUpdates;
  AppUpdateStatus get updateStatus => _isCheckingUpdates
      ? AppUpdateStatus.checking
      : _downloadStatus == 'downloading'
      ? AppUpdateStatus.downloading
      : _updateStatus;
  bool get autoUpdateCheck => _autoUpdateCheck;
  bool get autoUpdateDownload => _autoUpdateDownload;
  bool get updateWifiOnly => _updateWifiOnly;
  bool get canInstallPackages => _canInstallPackages;
  bool get downloadedFileExists => _downloadedFileExists;
  String get downloadStatus => _downloadStatus;
  String? get downloadedUpdateLabel => _downloadedUpdateLabel;
  int get downloadedBytes => _downloadedBytes;
  int get totalBytes => _totalBytes;
  String? get downloadError => _downloadError;
  int get downloadSpeedBytesPerSecond => _downloadSpeedBytesPerSecond;
  double? get downloadProgressFraction =>
      _totalBytes > 0 ? (_downloadedBytes / _totalBytes).clamp(0.0, 1.0) : null;

  /// `version+build` of the newest published release, when known.
  String? get latestUpdateLabel => _labelFor(_availableUpdate);

  /// True when the automatic update dialog should be on screen.
  bool get shouldPromptForUpdate {
    if (_availableUpdate?.isUpdateAvailable != true) return false;
    final label = latestUpdateLabel;
    if (label == null || label == _dismissedUpdateLabel) return false;
    if (_downloadStatus == 'ready' && !canInstallDownloadedUpdate) return false;
    return true;
  }

  /// "Later": hides the dialog until the next detected version or app launch.
  void dismissUpdatePrompt() {
    final label = latestUpdateLabel;
    if (label != null) _dismissedUpdateLabel = label;
    notifyListeners();
  }

  /// True only when a verified APK for a known, newer build is ready.
  bool get canInstallDownloadedUpdate {
    final label = _downloadedUpdateLabel;
    // Without a target label the file cannot be proven newer; never offer it.
    if (label == null) return false;
    if (_downloadStatus != 'ready' || !_downloadedFileExists) return false;
    return _compareLabelToInstalled(label) > 0;
  }
  SmartConnectPhase get smartPhase => _smartPhase;
  String? get preferredTelegramPackage => _preferredTelegramPackage;
  ProxyEntity? get fastestFreshProxy =>
      SmartConnectionCoordinator.pickFastestFresh(_proxies);

  int get workingCount => _proxies.where((p) => p.isReachable).length;
  int get totalCount => _proxies.length;

  List<ProxyEntity> get filteredProxies {
    switch (_filter) {
      case ProxyFilter.all:
        return _proxies;
      case ProxyFilter.working:
        return _proxies.where((p) => p.isReachable).toList();
      case ProxyFilter.favorites:
        return _proxies.where((p) => p.isFavorite).toList();
    }
  }

  Future<void> initialize() async {
    // Phase 1: Parallel load of essential UI preferences and cached proxies
    final prefsFuture = Future.wait([
      _settings.getLanguage(),
      _settings.getThemeMode(),
      _settings.getAutoSync(),
      _settings.getSyncIntervalMinutes(),
      _settings.getAutoFailover(),
      _settings.getStabilityService(),
      _settings.getLastSyncTimestamp(),
      _settings.getActiveProxyId(),
      _settings.getAutoUpdateCheck(),
      _settings.getAutoUpdateDownload(),
      _settings.getUpdateWifiOnly(),
      _settings.getLastSuccessfulUpdateCheckMs(),
      _settings.getLastFailedUpdateAttemptMs(),
    ]);
    final proxiesFuture = _db.getAllProxies();

    final prefsResults = await prefsFuture;
    _language = prefsResults[0] as AppLanguage;
    _themeMode = prefsResults[1] as AppThemeMode;
    _autoSync = prefsResults[2] as bool;
    _syncIntervalMinutes = prefsResults[3] as int;
    _autoFailover = prefsResults[4] as bool;
    _stabilityService = prefsResults[5] as bool;
    _lastSyncTimestamp = prefsResults[6] as int;
    final savedActiveId = prefsResults[7] as String?;
    _autoUpdateCheck = prefsResults[8] as bool;
    _autoUpdateDownload = prefsResults[9] as bool;
    _updateWifiOnly = prefsResults[10] as bool;
    final successfulCheckMs = prefsResults[11] as int?;
    final failedAttemptMs = prefsResults[12] as int?;
    _lastSuccessfulUpdateCheckAt = successfulCheckMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(successfulCheckMs);
    _lastFailedUpdateAttemptAt = failedAttemptMs == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(failedAttemptMs);

    _proxies = await proxiesFuture;
    _selectSmartActiveProxy(preferredId: savedActiveId);
    notifyListeners();

    // Phase 2: Defer platform/package/network checks after first frame
    unawaited(_initializeDeferred());
  }

  Future<void> _initializeDeferred() async {
    try {
      final results = await Future.wait([
        _nativeBridge.detectTelegramClients(),
        _nativeBridge.verifyAppIntegrity(),
        _nativeBridge.canRequestPackageInstalls(),
        _nativeBridge.getPersistedDownloadState(),
      ]);
      _detectedClients = results[0] as List<String>;
      _integrityVerified = results[1] as bool;
      _canInstallPackages = results[2] as bool;
      final dlState = results[3] as Map<String, dynamic>;
      if (dlState.isNotEmpty) {
        _downloadStatus = dlState['status']?.toString() ?? 'idle';
        _downloadedBytes = (dlState['downloadedBytes'] as int?) ?? 0;
        _totalBytes = (dlState['totalBytes'] as int?) ?? 0;
        _downloadedFileExists = (dlState['fileExists'] as bool?) ?? false;
        final version = dlState['version']?.toString();
        if (version != null && version.trim().isNotEmpty) {
          _downloadedUpdateLabel = version.trim();
        }
      }
      final info = await PackageInfo.fromPlatform();
      _appVersion = info.version.isNotEmpty ? info.version : '1.0.0';
      _appBuildNumber = info.buildNumber.isNotEmpty ? info.buildNumber : '0';
      if (_downloadStatus == 'ready' || _downloadStatus == 'paused') {
        final label = _downloadedUpdateLabel;
        if (label == null || _compareLabelToInstalled(label) <= 0) {
          await _discardDownloadedUpdate();
        }
      }
      // Listen before any install attempt so native errors reach the UI.
      _attachProgressStream();
      notifyListeners();
    } catch (_) {}

    if (_proxies.isEmpty) {
      unawaited(syncNow());
    }
    if (_autoUpdateCheck) {
      _startUpdateCheckTimer();
      unawaited(checkForUpdates());
    }
  }

  void _startUpdateCheckTimer() {
    _updateCheckTimer?.cancel();
    if (!_autoUpdateCheck) return;
    _updateCheckTimer = Timer.periodic(
      const Duration(hours: 6),
      (_) => unawaited(checkForUpdates()),
    );
  }

  /// Re-checks on app resume only when the last attempt is older than [maxAge].
  Future<void> checkForUpdatesIfStale({
    Duration maxAge = const Duration(hours: 1),
  }) async {
    if (!_autoUpdateCheck || _isCheckingUpdates) return;
    final last = _lastSuccessfulUpdateCheckAt;
    final failed = _lastFailedUpdateAttemptAt;
    final newest = [
      ?last,
      ?failed,
    ].fold<DateTime?>(null, (a, b) => a == null || b.isAfter(a) ? b : a);
    if (newest != null && DateTime.now().difference(newest) < maxAge) return;
    await checkForUpdates();
  }

  void _selectSmartActiveProxy({String? preferredId}) {
    if (_proxies.isEmpty) {
      _activeProxy = null;
      return;
    }

    if (preferredId != null) {
      final match = _proxies.where((p) => p.id == preferredId).firstOrNull;
      if (match != null && (match.isReachable || !_autoFailover)) {
        _activeProxy = match;
        return;
      }
    }

    final working = _proxies.where((p) => p.isReachable).toList()
      ..sort((a, b) {
        if (a.isFavorite != b.isFavorite) return a.isFavorite ? -1 : 1;
        return a.latencyMs.compareTo(b.latencyMs);
      });

    _activeProxy = working.isNotEmpty ? working.first : _proxies.first;
  }

  Future<void> setFilter(ProxyFilter filter) async {
    _filter = filter;
    notifyListeners();
  }

  Future<void> setLanguage(AppLanguage lang) async {
    if (_language == lang) return;
    _language = lang;
    notifyListeners();
    unawaited(_settings.setLanguage(lang));
  }

  Future<void> setThemeMode(AppThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    unawaited(_settings.setThemeMode(mode));
  }

  Future<void> setAutoSync(bool enabled) async {
    _autoSync = enabled;
    await _settings.setAutoSync(enabled);
    await _nativeBridge.schedulePeriodicSync(enabled, _syncIntervalMinutes);
    notifyListeners();
  }

  Future<void> setSyncIntervalMinutes(int minutes) async {
    _syncIntervalMinutes = minutes;
    await _settings.setSyncIntervalMinutes(minutes);
    await _nativeBridge.schedulePeriodicSync(_autoSync, minutes);
    notifyListeners();
  }

  Future<void> setAutoFailover(bool enabled) async {
    _autoFailover = enabled;
    await _settings.setAutoFailover(enabled);
    notifyListeners();
  }

  Future<void> setStabilityService(bool enabled) async {
    _stabilityService = enabled;
    await _settings.setStabilityService(enabled);
    await _nativeBridge.setStabilityServiceEnabled(enabled);
    notifyListeners();
  }

  Future<void> selectProxy(ProxyEntity proxy) async {
    _activeProxy = proxy;
    await _settings.setActiveProxyId(proxy.id);
    notifyListeners();
  }

  Future<void> toggleFavorite(ProxyEntity proxy) async {
    final nextFav = !proxy.isFavorite;
    final idx = _proxies.indexWhere((p) => p.id == proxy.id);
    if (idx != -1) {
      final updated = _proxies[idx].copyWith(isFavorite: nextFav);
      _proxies = List<ProxyEntity>.from(_proxies)..[idx] = updated;
      if (_activeProxy?.id == proxy.id) {
        _activeProxy = updated;
      }
      notifyListeners();
    }
    await _db.setFavorite(proxy.id, nextFav);
  }

  Future<void> syncNow() async {
    if (_isSyncing) return;
    _isSyncing = true;
    _syncState = SyncStateCode.idle;
    _syncError = null;
    notifyListeners();

    try {
      final fetched = await _fetcher.fetchFromSources();
      if (fetched.isNotEmpty) {
        final existingById = {for (final p in _proxies) p.id: p};
        final merged = fetched.map((f) {
          final existing = existingById[f.id];
          return existing != null
              ? f.copyWith(
                  isFavorite: existing.isFavorite,
                  latencyMs: existing.latencyMs,
                  isReachable: existing.isReachable,
                  lastCheckedAt: existing.lastCheckedAt,
                )
              : f;
        }).toList();

        await _db.upsertProxies(merged);
        _proxies = await _db.getAllProxies();
      }

      _lastSyncTimestamp = DateTime.now().millisecondsSinceEpoch;
      await _settings.setLastSyncTimestamp(_lastSyncTimestamp);

      await checkAllProxies();

      if (workingCount > 0) {
        _syncState = SyncStateCode.working;
      } else {
        _syncState = SyncStateCode.noneWorking;
      }
    } catch (e) {
      _syncState = SyncStateCode.error;
      _syncError = e.toString();
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> checkAllProxies() async {
    if (_isCheckingAll || _proxies.isEmpty) return;
    _isCheckingAll = true;
    _checkedCount = 0;
    _totalToCheck = _proxies.length;
    notifyListeners();

    try {
      final measurements = await _tester.testBatch(
        _proxies,
        onProgress: (checked, total) {
          _checkedCount = checked;
          _totalToCheck = total;
          notifyListeners();
        },
      );

      final now = DateTime.now().millisecondsSinceEpoch;
      final byId = {for (final m in measurements) m.proxyId: m};
      final updatedList = _proxies.map((p) {
        final m = byId[p.id];
        if (m == null) return p;
        return p.copyWith(
          latencyMs: m.latencyMs,
          isReachable: m.isReachable,
          lastCheckedAt: now,
        );
      }).toList();

      await _db.upsertProxies(updatedList);
      _proxies = await _db.getAllProxies();
      _selectSmartActiveProxy(preferredId: _activeProxy?.id);
    } finally {
      _isCheckingAll = false;
      notifyListeners();
    }
  }

  Future<bool> verifyActiveProxy() async {
    final current = _activeProxy;
    if (current == null) return false;
    final m = await _tester.testSingleProxy(current);
    final updated = current.copyWith(
      latencyMs: m.latencyMs,
      isReachable: m.isReachable,
      lastCheckedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await _db.updateProxy(updated);
    _proxies = await _db.getAllProxies();
    _selectSmartActiveProxy(preferredId: updated.id);
    notifyListeners();
    return m.isReachable;
  }

  Future<bool> connectInTelegram(
    ProxyEntity proxy, {
    String? preferredPackage,
  }) async {
    await selectProxy(proxy);
    if (preferredPackage != null) {
      _preferredTelegramPackage = preferredPackage;
    }
    return _nativeBridge.openProxyInTelegram(
      proxy.tgLink,
      preferredPackage: preferredPackage ?? _preferredTelegramPackage,
    );
  }

  void cancelSmartConnect() {
    if (_smartPhase == SmartConnectPhase.checking) {
      _smartCancelled = true;
      _smartPhase = SmartConnectPhase.ready;
      notifyListeners();
    }
  }

  /// One-tap Smart Connect: ensures proxies exist, runs bounded-concurrency
  /// connectivity checks, selects the fastest fresh reachable proxy, and
  /// opens Telegram (never claiming "connected" inside Telegram).
  Future<
    ({bool openedTelegram, ProxyEntity? selectedProxy, bool noTelegramClient})
  >
  smartConnect({String? preferredPackage}) async {
    if (_smartPhase == SmartConnectPhase.checking ||
        _smartPhase == SmartConnectPhase.openingTelegram) {
      return (
        openedTelegram: false,
        selectedProxy: _activeProxy,
        noTelegramClient: false,
      );
    }

    _smartCancelled = false;
    _smartPhase = SmartConnectPhase.checking;
    _checkedCount = 0;
    _totalToCheck = _proxies.length;
    notifyListeners();

    try {
      if (_proxies.isEmpty) {
        final fetched = await _fetcher.fetchFromSources();
        if (fetched.isNotEmpty) {
          await _db.upsertProxies(fetched);
          _proxies = await _db.getAllProxies();
        }
      }

      if (_smartCancelled || _proxies.isEmpty) {
        _smartPhase = _smartCancelled
            ? SmartConnectPhase.ready
            : SmartConnectPhase.failed;
        notifyListeners();
        return (
          openedTelegram: false,
          selectedProxy: null,
          noTelegramClient: false,
        );
      }

      final result = await _smartCoordinator.findFastestReachable(
        _proxies,
        isCancelled: () => _smartCancelled,
        onProgress: (checked, total) {
          _checkedCount = checked;
          _totalToCheck = total;
          notifyListeners();
        },
      );

      if (_smartCancelled) {
        return (
          openedTelegram: false,
          selectedProxy: null,
          noTelegramClient: false,
        );
      }

      _proxies = result.updated;
      await _db.upsertProxies(_proxies);

      final fastest = result.fastest;
      if (fastest == null) {
        _smartPhase = SmartConnectPhase.failed;
        notifyListeners();
        return (
          openedTelegram: false,
          selectedProxy: null,
          noTelegramClient: false,
        );
      }

      _activeProxy = fastest;
      await _settings.setActiveProxyId(fastest.id);
      _smartPhase = SmartConnectPhase.selected;
      notifyListeners();

      _smartPhase = SmartConnectPhase.openingTelegram;
      notifyListeners();

      final opened = await _nativeBridge.openProxyInTelegram(
        fastest.tgLink,
        preferredPackage: preferredPackage ?? _preferredTelegramPackage,
      );

      _smartPhase = SmartConnectPhase.selected;
      notifyListeners();
      return (
        openedTelegram: opened,
        selectedProxy: fastest,
        noTelegramClient: !opened && _detectedClients.isEmpty,
      );
    } catch (_) {
      _smartPhase = SmartConnectPhase.failed;
      notifyListeners();
      return (
        openedTelegram: false,
        selectedProxy: null,
        noTelegramClient: false,
      );
    }
  }

  Future<void> checkForUpdates() async {
    if (_isCheckingUpdates) return;
    _isCheckingUpdates = true;
    _updateStatus = AppUpdateStatus.checking;
    _availableUpdate = null;
    notifyListeners();
    try {
      final result = await _updateFetcher.checkLatestRelease(
        currentVersion: _appVersion,
        currentBuildNumber: _appBuildNumber,
      );
      _availableUpdate = result;
      final checkedAt = DateTime.now();
      if (result.checkSucceeded) {
        _updateStatus = result.isUpdateAvailable
            ? AppUpdateStatus.updateAvailable
            : AppUpdateStatus.upToDate;
        if (!result.isUpdateAvailable &&
            (_downloadStatus != 'idle' ||
                _downloadedFileExists ||
                _downloadedUpdateLabel != null)) {
          await _discardDownloadedUpdate();
        }
        // A ready/paused download for an older target is stale once the
        // published version changes; drop it so only the current one installs.
        final latest = _labelFor(result);
        if (result.isUpdateAvailable &&
            latest != null &&
            (_downloadStatus == 'ready' || _downloadStatus == 'paused') &&
            _downloadedUpdateLabel != null &&
            _downloadedUpdateLabel != latest) {
          await _discardDownloadedUpdate();
        }
        if (result.isUpdateAvailable && latest != null) {
          unawaited(_nativeBridge.notifyUpdateAvailable(latest));
        }
        _lastSuccessfulUpdateCheckAt = checkedAt;
        try {
          await _settings.setLastSuccessfulUpdateCheckMs(
            checkedAt.millisecondsSinceEpoch,
          );
        } catch (_) {}
      } else {
        _updateStatus = AppUpdateStatus.error;
        _lastFailedUpdateAttemptAt = checkedAt;
        try {
          await _settings.setLastFailedUpdateAttemptMs(
            checkedAt.millisecondsSinceEpoch,
          );
        } catch (_) {}
      }
      if (_autoUpdateDownload &&
          result.isUpdateAvailable &&
          result.apkAssetUrl != null &&
          _downloadStatus == 'idle') {
        unawaited(downloadUpdate());
      }
    } catch (error) {
      _availableUpdate = AppUpdateInfo(
        latestVersion: _appVersion,
        isUpdateAvailable: false,
        checkSucceeded: false,
        errorMessage: error.toString(),
      );
      _updateStatus = AppUpdateStatus.error;
      final failedAt = DateTime.now();
      _lastFailedUpdateAttemptAt = failedAt;
      try {
        await _settings.setLastFailedUpdateAttemptMs(
          failedAt.millisecondsSinceEpoch,
        );
      } catch (_) {}
    } finally {
      _isCheckingUpdates = false;
      notifyListeners();
    }
  }

  Future<void> setAutoUpdateCheck(bool enabled) async {
    _autoUpdateCheck = enabled;
    if (enabled) {
      _startUpdateCheckTimer();
    } else {
      _updateCheckTimer?.cancel();
      _updateCheckTimer = null;
    }
    notifyListeners();
    unawaited(_settings.setAutoUpdateCheck(enabled));
  }

  Future<void> setAutoUpdateDownload(bool enabled) async {
    _autoUpdateDownload = enabled;
    notifyListeners();
    unawaited(_settings.setAutoUpdateDownload(enabled));
  }

  Future<void> setUpdateWifiOnly(bool enabled) async {
    _updateWifiOnly = enabled;
    notifyListeners();
    unawaited(_settings.setUpdateWifiOnly(enabled));
  }

  Future<void> requestInstallPermission() async {
    await _nativeBridge.openInstallPermissionSettings();
    _canInstallPackages = await _nativeBridge.canRequestPackageInstalls();
    notifyListeners();
  }

  Future<void> cancelUpdateDownload() async {
    await _nativeBridge.cancelUpdateDownload();
    _downloadStatus = 'cancelled';
    _downloadedBytes = 0;
    _totalBytes = 0;
    _downloadedFileExists = false;
    _downloadedUpdateLabel = null;
    _downloadError = null;
    _downloadSpeedBytesPerSecond = 0;
    notifyListeners();
  }

  Future<void> pauseUpdateDownload() async {
    await _nativeBridge.pauseUpdateDownload();
    _downloadStatus = 'paused';
    notifyListeners();
  }

  Future<void> resumeUpdateDownload() async {
    _attachProgressStream();
    _downloadStatus = 'downloading';
    notifyListeners();
    await _nativeBridge.resumeUpdateDownload(currentVersion: _appVersion);
  }

  Future<bool> openDownloadFolder() => _nativeBridge.openDownloadFolder();

  Future<bool> installDownloadedApk() async {
    if (!canInstallDownloadedUpdate) return false;
    if (!_canInstallPackages) {
      await requestInstallPermission();
      if (!_canInstallPackages) return false;
    }
    return _nativeBridge.installDownloadedApk(currentVersion: _appVersion);
  }

  String get installedVersionLabel => '$_appVersion+$_appBuildNumber';

  String? _labelFor(AppUpdateInfo? info) {
    if (info == null) return null;
    final version = info.latestVersion.trim();
    if (version.isEmpty) return null;
    final build = info.latestBuildNumber;
    return build == null ? version : '$version+$build';
  }

  int _compareLabelToInstalled(String label) {
    final trimmed = label.trim();
    final name = trimmed.split('+').first;
    final build = trimmed.contains('+') ? trimmed.split('+')[1] : '0';
    return AppUpdateFetcher.compareVersionAndBuild(
      name,
      build,
      _appVersion,
      _appBuildNumber,
    );
  }

  Future<void> _discardDownloadedUpdate() async {
    // Unconditional cleanup: also removes APKs left for an older target that
    // the currently published release has already superseded.
    await _nativeBridge.cancelUpdateDownload();
    _downloadStatus = 'idle';
    _downloadedBytes = 0;
    _totalBytes = 0;
    _downloadedFileExists = false;
    _downloadError = null;
    _downloadedUpdateLabel = null;
    _downloadSpeedBytesPerSecond = 0;
  }

  void _attachProgressStream() {
    _updateProgressSub ??= _nativeBridge.updateProgressStream.listen((event) {
      _downloadStatus = event['status']?.toString() ?? 'idle';
      _downloadedBytes = (event['downloadedBytes'] as int?) ?? 0;
      _totalBytes = (event['totalBytes'] as int?) ?? 0;
      _downloadError = event['error']?.toString();
      final now = DateTime.now().millisecondsSinceEpoch;
      if (_downloadStatus == 'downloading') {
        final delta = _downloadedBytes - _lastSpeedSampleBytes;
        final elapsed = now - _lastSpeedSampleMs;
        if (_lastSpeedSampleMs > 0 && elapsed > 0 && delta >= 0) {
          final instant = (delta * 1000 / elapsed).round();
          _downloadSpeedBytesPerSecond =
              _downloadSpeedBytesPerSecond == 0
                  ? instant
                  : ((_downloadSpeedBytesPerSecond * 2 + instant) / 3).round();
        }
        _lastSpeedSampleBytes = _downloadedBytes;
        _lastSpeedSampleMs = now;
      }
      if (_downloadStatus == 'ready') {
        _downloadedFileExists = true;
        _downloadSpeedBytesPerSecond = 0;
      } else if (_downloadStatus == 'cancelled' ||
          _downloadStatus == 'idle') {
        _downloadedFileExists = false;
        _downloadSpeedBytesPerSecond = 0;
      } else if (_downloadStatus == 'error' || _downloadStatus == 'paused') {
        _downloadSpeedBytesPerSecond = 0;
      }
      notifyListeners();
    }, onError: (_) {});
  }

  Future<bool> downloadUpdate() async {
    final url = _availableUpdate?.isUpdateAvailable == true
        ? _availableUpdate?.apkAssetUrl
        : null;
    if (url == null) return false;
    final targetLabel =
        _labelFor(_availableUpdate) ?? '$_appVersion+$_appBuildNumber';
    _downloadStatus = 'downloading';
    _downloadedBytes = 0;
    _totalBytes = 0;
    _downloadError = null;
    _downloadedFileExists = false;
    _downloadedUpdateLabel = targetLabel;
    _downloadSpeedBytesPerSecond = 0;
    _lastSpeedSampleBytes = 0;
    _lastSpeedSampleMs = DateTime.now().millisecondsSinceEpoch;
    notifyListeners();

    _attachProgressStream();
    return _nativeBridge.downloadAndInstallUpdate(
      url,
      currentVersion: _appVersion,
      versionLabel: targetLabel,
      expectedSha256: _availableUpdate?.apkSha256,
    );
  }

  @override
  void dispose() {
    _updateCheckTimer?.cancel();
    _updateProgressSub?.cancel();
    super.dispose();
  }
}
