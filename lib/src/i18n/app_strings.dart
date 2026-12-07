import '../data/settings_store.dart';

class AppStrings {
  final bool isArabic;

  const AppStrings._(this.isArabic);

  factory AppStrings.of(AppLanguage lang) =>
      AppStrings._(lang == AppLanguage.arabic);

  String get appName => 'TeleProxy';
  String get appSubtitle =>
      isArabic ? 'بروكسي تيليجرام ذكي ومستقر' : 'Smart & Stable Telegram Proxy';

  // Navigation
  String get navConnect => isArabic ? 'الاتصال' : 'Connect';
  String get navConnections => isArabic ? 'نقاط الاتصال' : 'Connections';
  String get navSettings => isArabic ? 'الإعدادات' : 'Settings';

  // Home
  String get statusSyncing => isArabic ? 'جاري المزامنة...' : 'Syncing...';
  String get statusReady => isArabic ? 'جاهز للاتصال' : 'Ready to Connect';
  String get statusWaiting => isArabic ? 'بانتظار الفحص' : 'Waiting for Check';
  String get statusNeedsRefresh =>
      isArabic ? 'يحتاج إلى تحديث' : 'Needs Refresh';
  String activeServerLabel(String server) =>
      isArabic ? 'الخادم النشط: $server' : 'Active Server: $server';
  String get noServersHint => isArabic
      ? 'لا توجد خوادم محفوظة. اضغط مزامنة الآن.'
      : 'No saved servers. Tap Sync Now.';
  String get connectTelegramBtn =>
      isArabic ? 'اتصال عبر تيليجرام' : 'Connect in Telegram';
  String get verifyConnectionBtn =>
      isArabic ? 'فحص الاتصال' : 'Verify Connection';
  String get actionQr => 'QR';
  String get actionCopy => isArabic ? 'نسخ' : 'Copy';
  String get actionShare => isArabic ? 'مشاركة' : 'Share';
  String get syncStatusTitle => isArabic ? 'حالة المزامنة' : 'Sync Status';
  String get syncNowBtn => isArabic ? 'مزامنة الآن' : 'Sync Now';
  String get workingServersCountLabel =>
      isArabic ? 'خوادم تعمل' : 'Working Servers';
  String get totalSavedCountLabel =>
      isArabic ? 'إجمالي المحفوظة' : 'Total Saved';
  String get notSyncedYet =>
      isArabic ? 'لم تتم المزامنة بعد' : 'Not synced yet';
  String get autoSyncOnBadge =>
      isArabic ? 'المزامنة التلقائية: مفعلة' : 'Auto-Sync: ON';
  String get autoSyncOffBadge =>
      isArabic ? 'المزامنة التلقائية: متوقفة' : 'Auto-Sync: OFF';

  // Proxies
  String get connectionsHeader =>
      isArabic ? 'نقاط الاتصال' : 'Connection Points';
  String availableCountText(int count) =>
      isArabic ? '$count نقطة اتصال متاحة' : '$count endpoints available';
  String get checkAllBtn => isArabic ? 'فحص الكل' : 'Check All';
  String get refreshBtn => isArabic ? 'تحديث' : 'Refresh';
  String filterAll(int count) => isArabic ? 'الكل ($count)' : 'All ($count)';
  String filterWorking(int count) =>
      isArabic ? 'تعمل ($count)' : 'Working ($count)';
  String get filterFavorites => isArabic ? 'المفضلة' : 'Favorites';
  String get emptyConnectionsList =>
      isArabic ? 'لا توجد نقاط اتصال بعد' : 'No connection points yet';
  String get emptyFilteredConnections =>
      isArabic ? 'لا توجد نتائج مطابقة للفلتر' : 'No endpoints match filter';
  String get fetchNowBtn => isArabic ? 'جلب الآن' : 'Fetch Now';
  String get connectTelegramShort => isArabic ? 'اتصال' : 'Connect';
  String get statusUntested => isArabic ? 'غير مفحوص' : 'Untested';
  String get statusUnreachable => isArabic ? 'غير متصل' : 'Unreachable';

  // Settings
  String get settingsHeader => isArabic ? 'الإعدادات' : 'Settings';
  String get settingsSubtitle => isArabic
      ? 'تخصيص اللغة والمظهر والمزامنة'
      : 'Customize language, theme & sync';
  String get languageSectionTitle => isArabic ? 'اللغة' : 'Language';
  String get themeSectionTitle => isArabic ? 'المظهر' : 'Theme';
  String get themeSystem => isArabic ? 'تلقائي' : 'Auto';
  String get themeLight => isArabic ? 'فاتح' : 'Light';
  String get themeDark => isArabic ? 'داكن' : 'Dark';
  String get stabilitySectionTitle =>
      isArabic ? 'الاستقرار والمزامنة' : 'Stability & Sync';
  String get autoSyncTitle => isArabic ? 'المزامنة التلقائية' : 'Auto-Sync';
  String get autoSyncSubtitle => isArabic
      ? 'جلب وفحص نقاط الاتصال دورياً في الخلفية'
      : 'Periodically fetch and test endpoints in background';
  String get syncIntervalTitle =>
      isArabic ? 'فترة المزامنة (دقيقة)' : 'Sync Interval (minutes)';
  String get autoFailoverTitle =>
      isArabic ? 'التبديل التلقائي عند الفشل' : 'Auto Failover';
  String get autoFailoverSubtitle => isArabic
      ? 'اختيار أسرع نقطة اتصال بديلة عند تعطل الحالية'
      : 'Switch to fastest working endpoint on failure';
  String get stabilityServiceTitle =>
      isArabic ? 'خدمة الاستقرار بالخلفية' : 'Background Stability Service';
  String get stabilityServiceSubtitle => isArabic
      ? 'إشعار مستمر لمراقبة استقرار الاتصال'
      : 'Persistent notification for connection monitoring';
  String get compatibilityTitle =>
      isArabic ? 'عملاء تيليجرام المكتشفون' : 'Detected Telegram Clients';
  String get compatibilityFallbackText => isArabic
      ? 'لم يتم اكتشاف عميل تيليجرام محلياً (سيتم استخدام المتصفح)'
      : 'No local Telegram client detected (will use browser fallback)';
  String get appUpdatesCardTitle =>
      isArabic ? 'تحديثات التطبيق والأمان' : 'App Updates & Security';
  String get checkUpdatesBtn =>
      isArabic ? 'فحص التحديثات' : 'Check for Updates';
  String get integrityOk =>
      isArabic ? 'توقيع التطبيق سليم' : 'App Signature Verified';
  String get integrityWarn => isArabic
      ? 'تحذير: فشل التحقق من التوقيع'
      : 'Warning: Signature Check Failed';
  String get copiedToClipboard =>
      isArabic ? 'تم النسخ إلى الحافظة' : 'Copied to clipboard';

  // QR Dialog
  String get qrDialogTitle =>
      isArabic ? 'رمز QR لنقطة الاتصال' : 'Endpoint QR Code';
  String get shareQrImageBtn => isArabic ? 'مشاركة الصورة' : 'Share Image';
  String get saveQrImageBtn => isArabic ? 'حفظ الصورة' : 'Save Image';
  String get introCardText => isArabic
      ? 'يساعدك TeleProxy على اكتشاف وفحص نقاط اتصال تيليجرام واختيار الأنسب منها، لتسهيل الوصول إلى اتصال أكثر استقراراً.'
      : 'TeleProxy helps you discover and check Telegram connection points and choose the most suitable one for a more stable connection.';
  String get qrSavedGalleryMessage =>
      isArabic ? 'تم حفظ رمز QR في معرض الصور' : 'QR image saved to gallery';
  String get qrSaveFailedMessage => isArabic
      ? 'تعذر حفظ صورة QR في معرض الصور'
      : 'Failed to save QR image to gallery';
  String get qrErrorMessage => isArabic
      ? 'تعذر إنشاء رمز QR: بيانات نقطة الاتصال غير صالحة'
      : 'Cannot generate QR: invalid endpoint data';
  String get closeBtn => isArabic ? 'إغلاق' : 'Close';

  // App Update Card & Footer
  String get updateCardTitle => isArabic ? 'تحديث التطبيق' : 'App Update';
  String currentVersionLabel(String ver) =>
      isArabic ? 'الإصدار الحالي: $ver' : 'Current Version: $ver';
  String updateAvailableText(String ver) =>
      isArabic ? 'يتوفر إصدار جديد: $ver' : 'New version available: $ver';
  String get upToDateText =>
      isArabic ? 'التطبيق محدّث إلى آخر إصدار' : 'App is up to date';
  String get checkingUpdatesText =>
      isArabic ? 'جارٍ التحقق من التحديثات...' : 'Checking for updates...';
  String lastSuccessfulCheckLabel(String time) =>
      isArabic ? 'آخر تحقق ناجح: $time' : 'Last successful check: $time';
  String lastFailedAttemptLabel(String time) =>
      isArabic ? 'آخر محاولة فاشلة: $time' : 'Last failed attempt: $time';
  String lastCheckedLabel(String time) =>
      isArabic ? 'آخر تحقق: $time' : 'Last checked: $time';
  String get notCheckedYet =>
      isArabic ? 'لم يتم التحقق بعد' : 'Not checked yet';
  String get updateCheckFailedText => isArabic
      ? 'تعذر التحقق من التحديثات، تحقق من الاتصال'
      : 'Could not check for updates; check connection';
  String get downloadFailedText =>
      isArabic ? 'تعذر تنزيل التحديث' : 'Update download failed';
  String get downloadUnavailableText => isArabic
      ? 'الإصدار الجديد متاح، لكن لا يوجد ملف APK موثوق للتنزيل'
      : 'A newer version is available, but no trusted APK is attached';
  String get downloadUpdateBtn =>
      isArabic ? 'تنزيل التحديث' : 'Download Update';
  String get footerTagline =>
      isArabic ? 'اتصال تيليجرام ذكي وآمن' : 'Smart & Secure Telegram Proxy';

  // Hero Banner Overlay
  String get heroTitle =>
      isArabic ? 'اتصال ذكي وأكثر استقراراً' : 'Smart & More Stable Connection';
  String get heroSubtitle => isArabic
      ? 'اكتشف أفضل نقاط اتصال تيليجرام، وافحصها واختر الأسرع بنقرة واحدة.'
      : 'Discover, test, and select the fastest Telegram endpoint in one tap.';

  // Smart Connect Card
  String get smartConnectTitle => isArabic ? 'الاتصال الذكي' : 'Smart Connect';
  String get smartConnectReadyLabel => isArabic ? 'اتصال' : 'Connect';
  String get smartConnectReadyHint => isArabic
      ? 'اضغط للعثور على أسرع نقطة اتصال'
      : 'Tap to find the fastest endpoint';
  String get smartConnectChecking => isArabic ? 'جاري الفحص' : 'Checking...';
  String smartConnectProgress(int checked, int total) =>
      isArabic ? 'تم فحص $checked من $total' : 'Checked $checked of $total';
  String get smartConnectSelected =>
      isArabic ? 'تم اختيار الأسرع' : 'Fastest Selected';
  String get smartConnectOpeningTelegram =>
      isArabic ? 'جاري فتح تيليجرام' : 'Opening Telegram';
  String get smartConnectFailed =>
      isArabic ? 'لم يتم العثور على نقطة متاحة' : 'No reachable endpoint found';
  String get retryBtn => isArabic ? 'إعادة المحاولة' : 'Retry';
  String get chooseTelegramClientTitle =>
      isArabic ? 'اختر تطبيق تيليجرام' : 'Choose Telegram Client';
  String get noTelegramInstalledMsg => isArabic
      ? 'لم يتم العثور على تطبيق تيليجرام، يمكنك نسخ الرابط'
      : 'Telegram app not found; you can copy the link';
  String get freshnessValidLabel =>
      isArabic ? 'نتيجة فحص حديثة' : 'Fresh check result';
  String get freshnessStaleLabel =>
      isArabic ? 'بحاجة إلى فحص حديث' : 'Needs fresh check';
  String get sharedViaTeleProxy =>
      isArabic ? 'تمت المشاركة عبر TeleProxy' : 'Shared via TeleProxy';

  // Auto-Update Settings & Progress
  String get autoUpdateCheckTitle =>
      isArabic ? 'التحقق التلقائي من التحديثات' : 'Auto Check for Updates';
  String get autoUpdateDownloadTitle =>
      isArabic ? 'التنزيل التلقائي للتحديثات' : 'Auto Download Updates';
  String get updateWifiOnlyTitle =>
      isArabic ? 'التنزيل عبر Wi-Fi فقط' : 'Download on Wi-Fi Only';
  String get downloadingUpdateLabel =>
      isArabic ? 'جاري تنزيل التحديث...' : 'Downloading update...';
  String get cancelDownloadBtn => isArabic ? 'إلغاء' : 'Cancel';
  String get pauseDownloadBtn => isArabic ? 'إيقاف مؤقت' : 'Pause';
  String get resumeDownloadBtn => isArabic ? 'استئناف' : 'Resume';
  String get retryDownloadBtn => isArabic ? 'إعادة المحاولة' : 'Retry';
  String get openDownloadFolderBtn =>
      isArabic ? 'فتح مجلد التنزيل' : 'Open Download Folder';
  String get installUpdateBtn => isArabic ? 'تثبيت التحديث' : 'Install Update';
  String get updatePausedLabel =>
      isArabic ? 'تم إيقاف التنزيل مؤقتاً' : 'Download paused';
  String get updateReadyLabel =>
      isArabic ? 'التحديث جاهز للتثبيت' : 'Update verified and ready';
  String get installPermissionBtn =>
      isArabic ? 'منح صلاحية التثبيت' : 'Grant Install Permission';

  // Update dialog & labels
  String get updateDialogTitle =>
      isArabic ? 'تحديث التطبيق متوفر' : 'App Update Available';
  String installedVersionLine(String version, String build) => isArabic
      ? 'الإصدار الحالي: $version ($build)'
      : 'Current version: $version ($build)';
  String newVersionLine(String version, String build) => isArabic
      ? 'الإصدار الجديد: $version ($build)'
      : 'New version: $version ($build)';
  String updateSizeLabel(String size) =>
      isArabic ? 'حجم التحديث: $size' : 'Update size: $size';
  String get updateWhatsNewLabel => isArabic ? 'أهم التغييرات' : "What's new";
  String get laterBtn => isArabic ? 'لاحقاً' : 'Later';
  String downloadSpeedLabel(String speed) =>
      isArabic ? 'السرعة: $speed' : 'Speed: $speed';

  /// Translates every native/network update error key to the active language.
  String updateErrorText(String? raw) {
    final key = raw?.trim() ?? '';
    if (key.isEmpty) return downloadFailedText;
    final lower = key.toLowerCase();
    if (lower.contains('no trusted apk')) return downloadUnavailableText;
    if (lower.startsWith('http_')) {
      final code = key.substring(5);
      return isArabic
          ? 'تعذر تنزيل التحديث (رمز HTTP $code)'
          : 'Update download failed (HTTP $code)';
    }
    if (lower.contains('releases http') ||
        lower.contains('version.json') ||
        lower.contains('request failed') ||
        lower.contains('socket') ||
        lower.contains('timeout') ||
        lower.contains('offline') ||
        lower.contains('network')) {
      return updateCheckFailedText;
    }
    switch (key) {
      case 'apk_already_installed':
        return isArabic
            ? 'هذا البناء مثبت بالفعل على الجهاز'
            : 'This build is already installed';
      case 'apk_downgrade_blocked':
        return isArabic
            ? 'لا يمكن تثبيت إصدار أقدم من المثبت حالياً'
            : 'Downgrading below the installed build is blocked';
      case 'apk_corrupt':
        return isArabic
            ? 'ملف التحديث تالف أو غير مكتمل'
            : 'The update file is corrupt or incomplete';
      case 'apk_package_mismatch':
        return isArabic
            ? 'ملف التحديث لا يخص هذا التطبيق'
            : 'The update file belongs to another app';
      case 'apk_signature_mismatch':
        return isArabic
            ? 'توقيع ملف التحديث لا يطابق توقيع التطبيق'
            : 'Update signature does not match the installed app';
      case 'apk_hash_mismatch':
        return isArabic
            ? 'بصمة ملف التحديث لا تطابق البصمة المنشورة'
            : 'Update checksum does not match the published checksum';
      case 'apk_abi_unsupported':
        return isArabic
            ? 'ملف التحديث لا يدعم معمارية هذا الجهاز'
            : 'The update does not support this device architecture';
      case 'apk_android_version_unsupported':
        return isArabic
            ? 'يتطلب التحديث إصدار أندرويد أحدث'
            : 'The update requires a newer Android version';
      case 'installed_package_unavailable':
        return isArabic
            ? 'تعذر قراءة بيانات التطبيق المثبت'
            : 'Could not read the installed app details';
      case 'untrusted_source':
        return isArabic
            ? 'مصدر التنزيل غير موثوق'
            : 'The download source is not trusted';
      case 'apk_missing':
        return isArabic
            ? 'ملف التحديث غير موجود، أعد التنزيل'
            : 'The update file is missing; download it again';
      case 'installer_unavailable':
        return isArabic
            ? 'تعذر فتح مثبت أندرويد'
            : 'Could not open the Android installer';
      case 'install_permission_required':
        return isArabic
            ? 'يجب السماح بتثبيت التطبيقات من هذا المصدر'
            : 'Allow installing apps from this source first';
      case 'download_failed':
      case 'download_error':
        return downloadFailedText;
      default:
        return isArabic
            ? 'تعذر إكمال عملية التحديث ($key)'
            : 'Could not complete the update ($key)';
    }
  }
}
