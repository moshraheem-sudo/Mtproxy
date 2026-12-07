# TeleProxy — تلي بروكسي

TeleProxy is a Flutter Android app for discovering and managing Telegram MTProto proxy links. It checks endpoint reachability, organizes proxies, and opens a selected link in a compatible Telegram client.

> TeleProxy manages Telegram proxy links. It is not a VPN and does not route all device traffic.

[English](#english) · [العربية](#العربية)

## English

### Features

- Fetch public MTProto proxy links from the configured community-maintained source, parse `tg://proxy` and `https://t.me/proxy` links, and remove duplicates.
- Test TCP reachability and approximate latency; sort available proxies and clean up failed entries during refresh.
- Save favorites, filter proxy lists, and choose a fast verified endpoint with optional failover.
- Open a proxy link in an installed Telegram-compatible Android client.
- Create QR codes, copy links, and save or share QR images.
- Configure automatic synchronization, connection monitoring, app appearance, and language.
- Check GitHub Releases for app updates.
- Arabic and English UI with RTL support.

TCP reachability is not a guarantee that a Telegram session will work. Public proxies are operated by third parties; use endpoints you trust.

### Download and release history

See [GitHub Releases](https://github.com/moshraheem-sudo/Mtproxy/releases). Published releases include [2.0.1+20001](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/2.0.1%2B20001), [1.0.0](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/1.0.0), and [2.0.0+20000](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/2.0.0%2B20000); the [1.0.1 Git tag](https://github.com/moshraheem-sudo/Mtproxy/tree/1.0.1) is also preserved. Review each release's notes and verify APK identity before installing.

The historical Kotlin APK remains available at [`legacy/kotlin/TeleProxy.apk`](legacy/kotlin/TeleProxy.apk).

### Build from source

Verified with Flutter 3.47.5 and Dart 3.13.4. Install the Android SDK and a compatible JDK (17 is used for the verified Android build).

```powershell
flutter pub get
flutter test --no-pub
flutter build apk --debug --no-pub
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. Debug output is not a release artifact.

Android application ID: `com.aistudio.teleproxy.kxqrmv`<br>Current source version: `2.0.1+20001`<br>
Minimum Android version: API 24 (Android 7.0)<br>
Current source version: `2.0.0+20000`

Keep release signing keystores, passwords, key properties, and private environment files outside the repository.

### Project layout

- `lib/`, `assets/`, and `test/`: Flutter application, assets, and tests.
- `android/`: Flutter Android host and native platform integrations.
- `legacy/kotlin/`: archived original Kotlin Android project and its historical APK.

### Proxy source

Proxy links are fetched from the configured public list in [SoliSpirit/mtproto](https://github.com/SoliSpirit/mtproto). It is an external community project; its endpoints and contents can change.

### License

No `LICENSE` file is present in this repository. Reuse and redistribution terms have not been declared.

## العربية

TeleProxy تطبيق Android مبني باستخدام Flutter لإدارة روابط بروكسي Telegram MTProto. يفحص إمكانية الوصول وزمن الاستجابة التقريبي، وينظم البروكسيات، ثم يفتح الرابط المحدد في تطبيق Telegram متوافق.

> يدير TeleProxy روابط بروكسي Telegram فقط؛ ولا يعمل كـ VPN ولا يمرر حركة مرور الجهاز كلها.

### الميزات

- جلب روابط MTProto العامة من المصدر المجتمعي المحدد، وتحليل روابط `tg://proxy` و`https://t.me/proxy` وإزالة المكرر.
- فحص اتصال TCP وزمن الاستجابة التقريبي، وترتيب البروكسيات المتاحة وتنظيف غير المتصل منها أثناء التحديث.
- حفظ المفضلة وتصفية القائمة واختيار بروكسي سريع تم التحقق من إمكانية الوصول إليه، مع خيار التبديل التلقائي.
- فتح الرابط في تطبيق Telegram متوافق ومثبت على Android.
- إنشاء رمز QR ونسخ الرابط وحفظ صورة الرمز أو مشاركتها.
- إعداد المزامنة الدورية ومراقبة الاتصال والمظهر واللغة.
- التحقق من إصدارات التطبيق المنشورة في GitHub Releases.
- واجهة عربية وإنجليزية مع دعم RTL.

فحص TCP لا يضمن نجاح جلسة Telegram. البروكسيات العامة يديرها أطراف أخرى؛ استخدم العناوين التي تثق بها.

### التنزيل والإصدارات السابقة

راجع [إصدارات GitHub](https://github.com/moshraheem-sudo/Mtproxy/releases)، بما فيها [الإصدار 2.0.1+20001](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/2.0.1%2B20001) و[الإصدار 2.0.0+20000](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/2.0.0%2B20000) و[الإصدار 1.0.0](https://github.com/moshraheem-sudo/Mtproxy/releases/tag/1.0.0)، مع الإبقاء على [وسم Git 1.0.1](https://github.com/moshraheem-sudo/Mtproxy/tree/1.0.1). راجع ملاحظات كل إصدار وتحقق من هوية APK قبل التثبيت.

تظل نسخة Kotlin التاريخية محفوظة في [`legacy/kotlin/TeleProxy.apk`](legacy/kotlin/TeleProxy.apk) ومجلد [`legacy/kotlin/`](legacy/kotlin/).

### البناء من المصدر

تم التحقق باستخدام Flutter 3.47.5 وDart 3.13.4، مع Android SDK وJDK متوافق (استخدم JDK 17 في تحقق بناء Android).

```powershell
flutter pub get
flutter test --no-pub
flutter build apk --debug --no-pub
```

ملف Debug الناتج في `build/app/outputs/flutter-apk/app-debug.apk` وليس ملف إصدار للنشر.

معرّف تطبيق Android: `com.aistudio.teleproxy.kxqrmv`<br>
الحد الأدنى: Android API 24 (Android 7.0)<br>
إصدار المصدر الحالي: `2.0.1+20001`

لا تضع مفاتيح التوقيع أو كلمات مرورها أو ملفات الإعدادات الخاصة داخل المستودع.

### بنية المشروع

- `lib/` و`assets/` و`test/`: تطبيق Flutter وموارده واختباراته.
- `android/`: مضيف Flutter على Android والتكاملات الأصلية.
- `legacy/kotlin/`: أرشيف مشروع Kotlin الأصلي وملف APK التاريخي.

### مصدر البروكسيات

تُجلب الروابط من القائمة العامة المحددة في [SoliSpirit/mtproto](https://github.com/SoliSpirit/mtproto)، وهو مشروع مجتمعي خارجي قد تتغير عناوينه ومحتوياته.

### الترخيص

لا يوجد ملف `LICENSE` في المستودع حالياً؛ لذا لم تُحدد شروط إعادة الاستخدام أو إعادة التوزيع.

## Support

Report bugs through [GitHub Issues](https://github.com/moshraheem-sudo/Mtproxy/issues). Do not include signing secrets or private proxy credentials in public reports.
