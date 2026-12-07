# TeleProxy

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Android-7.0%2B%20(API%2024)-3DDC84?logo=android&logoColor=white)](https://developer.android.com)
[![Release](https://img.shields.io/github/v/release/moshraheem-sudo/Mtproxy?label=release)](https://github.com/moshraheem-sudo/Mtproxy/releases/latest)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)

**مدير بروكسيات MTProto لتطبيق Telegram — سريع، آمن، وبسيط.**
**A fast, secure and simple MTProto proxy manager for Telegram.**

[العربية](#العربية) · [English](#english)

![TeleProxy](Image/1.jpg)

## العربية

### عن التطبيق
TeleProxy تطبيق أندرويد لإدارة بروكسيات MTProto وربطها بتطبيق Telegram مباشرة. يستورد القوائم من مصادر متعددة، يفحص سرعة كل بروكسي، ويختار الأسرع تلقائياً بضغطة واحدة، مع متابعة التحديثات من GitHub داخل التطبيق.

### المميزات
- **اتصال ذكي بضغطة واحدة**: فحص تلقائي للبروكسيات واختيار الأسرع المتاح.
- **إدارة القوائم**: استيراد ومزامنة من مصادر متعددة، إضافة يدوية، مفضّلة، وفلترة (الكل / يعمل / المفضلة).
- **QR ومشاركة**: توليد رمز QR لأي بروكسي، حفظه في المعرض، ومشاركة الروابط.
- **فتح مباشر في Telegram**: كشف العملاء المثبتين وفتح البروكسي في العميل المفضّل.
- **تحديثات داخل التطبيق**: اكتشاف الإصدارات من GitHub، تنزيل موثوق، فتح مثبّت أندرويد الرسمي، وتسمية الملف باسم الإصدار ورقم البناء.
- **حماية وتكامل**: التحقق من حزمة APK المنزّل وشهادة توقيعه قبل التثبيت، وفحص سلامة التطبيق.
- **خدمة استقرار**: خدمة أمامية اختيارية وجدولة مزامنة دورية عبر WorkManager.
- **تجربة مخصّصة**: واجهة عربية/إنجليزية، الوضع الفاتح/الداكن/النظام، وإشعارات تقدّم التنزيل.

### لقطات الشاشة

| | | |
|---|---|---|
| ![1](Image/1.jpg) | ![2](Image/2.jpg) | ![3](Image/3.jpg) |

### التنزيل
أحدث إصدار موقّع: [TeleProxy 2.0.1 (20002)](https://github.com/moshraheem-sudo/Mtproxy/releases/latest)

- الملف: `TeleProxy-2.0.1+20002-release.apk`
- المتطلبات: أندرويد 7.0 (API 24) أو أحدث — المعماريات: arm64-v8a، armeabi-v7a، x86_64
- التثبيت: نزّل ملف APK ثم اسمح بتثبيت التطبيقات من هذا المصدر عند الطلب.

### التقنيات
Flutter / Dart · Kotlin (Method/Event Channels) · sqflite · shared_preferences · http · qr_flutter · share_plus · url_launcher · package_info_plus · path_provider · AndroidX WorkManager · Gradle Kotlin DSL

### معلومات المطوّر
- GitHub: [@moshraheem-sudo](https://github.com/moshraheem-sudo)
- المستودع: [moshraheem-sudo/Mtproxy](https://github.com/moshraheem-sudo/Mtproxy)
- الإبلاغ عن مشكلة: [Issues](https://github.com/moshraheem-sudo/Mtproxy/issues)

## English

### About
TeleProxy is an Android app for managing MTProto proxies and opening them directly in Telegram. It imports lists from multiple sources, tests latency, picks the fastest working proxy in one tap, and keeps itself up to date from GitHub.

### Features
- **One-tap smart connect**: automatic proxy testing and selection of the fastest reachable server.
- **List management**: multi-source import and sync, manual entries, favorites and filters (all / working / favorites).
- **QR & sharing**: generate a QR code for any proxy, save it to the gallery, and share proxy links.
- **Open in Telegram**: detects installed Telegram clients and opens the proxy in the preferred one.
- **In-app updates**: GitHub release discovery, trusted HTTPS download, Android's official installer, and version/build-named APK files.
- **Security**: package identity and signing-certificate verification of downloaded APKs before installation, plus app integrity checks.
- **Stability service**: optional foreground service and periodic background sync through WorkManager.
- **Personalised experience**: Arabic/English UI, light/dark/system themes and download progress notifications.

### Screenshots

| | | |
|---|---|---|
| ![1](Image/1.jpg) | ![2](Image/2.jpg) | ![3](Image/3.jpg) |

### Download
Latest signed release: [TeleProxy 2.0.1 (20002)](https://github.com/moshraheem-sudo/Mtproxy/releases/latest)

- Asset: `TeleProxy-2.0.1+20002-release.apk`
- Requires Android 7.0 (API 24)+ — ABIs: arm64-v8a, armeabi-v7a, x86_64
- Install the APK and allow installation from the source when prompted.

### Tech stack
Flutter / Dart · Kotlin (Method/Event Channels) · sqflite · shared_preferences · http · qr_flutter · share_plus · url_launcher · package_info_plus · path_provider · AndroidX WorkManager · Gradle Kotlin DSL

### Developer
- GitHub: [@moshraheem-sudo](https://github.com/moshraheem-sudo)
- Repository: [moshraheem-sudo/Mtproxy](https://github.com/moshraheem-sudo/Mtproxy)
- Report an issue: [Issues](https://github.com/moshraheem-sudo/Mtproxy/issues)

### Development
```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

Release builds are signed with the project's production keystore; signing credentials are never committed.

## License

Released under the [MIT License](LICENSE). Third-party packages keep their own licenses — see [LICENSE](LICENSE#third-party-notices).

## Disclaimer / إخلاء مسؤولية

TeleProxy manages proxy links only. It does not host, operate or provide network access, and it is not affiliated with Telegram.
TeleProxy أداة لإدارة روابط البروكسي فقط؛ لا يستضيف أو يشغّل شبكات، وغير مرتبط رسمياً بتطبيق Telegram.
