import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:teleproxy_flutter/src/data/settings_store.dart';
import 'package:teleproxy_flutter/src/i18n/app_strings.dart';
import 'package:teleproxy_flutter/src/models/proxy_entity.dart';
import 'package:teleproxy_flutter/src/theme/app_theme.dart';
import 'package:teleproxy_flutter/src/ui/widgets/app_notification.dart';
import 'package:teleproxy_flutter/src/ui/widgets/qr_code_dialog.dart';
import 'package:teleproxy_flutter/src/utils/qr_payload_validator.dart';
import 'package:teleproxy_flutter/src/utils/share_formatter.dart';

void main() {
  group('QR Payload & Matrix Verification', () {
    const validProxy = ProxyEntity(
      id: '172.65.117.217:25565:dd11223344556677889900112233445566',
      server: '172.65.117.217',
      port: 25565,
      secret: 'dd11223344556677889900112233445566',
      secretType: 'Secure DD',
    );

    test('QrPayloadValidator rejects invalid proxies and validates round-trip link', () {
      expect(QrPayloadValidator.buildAndValidate(null).isValid, isFalse);
      expect(
        QrPayloadValidator.buildAndValidate(
          const ProxyEntity(id: 'bad', server: '', port: 443, secret: 'abc'),
        ).isValid,
        isFalse,
      );
      expect(
        QrPayloadValidator.buildAndValidate(
          const ProxyEntity(id: 'bad', server: '1.2.3.4', port: 0, secret: 'abc'),
        ).isValid,
        isFalse,
      );

      final res = QrPayloadValidator.buildAndValidate(validProxy);
      expect(res.isValid, isTrue);
      expect(
        res.payload,
        'https://t.me/proxy?server=172.65.117.217&port=25565&secret=dd11223344556677889900112233445566',
      );
    });

    test('QrCode.fromData encodes valid proxy payload into scannable module matrix', () {
      final res = QrPayloadValidator.buildAndValidate(validProxy);
      final qr = QrCode.fromData(
        data: res.payload!,
        errorCorrectLevel: QrErrorCorrectLevel.M,
      );
      final qrImage = QrImage(qr);
      expect(qrImage.moduleCount, greaterThan(20));

      // Verify finder pattern (top-left 7x7 module) is dark at (0,0)
      expect(qrImage.isDark(0, 0), isTrue);
      expect(qrImage.isDark(6, 6), isTrue);
    });

    testWidgets('QrCodeDialog renders QR, actions, and error state for invalid proxy', (tester) async {
      final strings = AppStrings.of(AppLanguage.arabic);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QrCodeDialog(proxy: validProxy, strings: strings),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('172.65.117.217:25565'), findsOneWidget);
      expect(find.text('نسخ'), findsOneWidget);
      expect(find.text('مشاركة'), findsOneWidget);
      expect(find.text('مشاركة الصورة'), findsOneWidget);
      expect(find.text('حفظ الصورة'), findsOneWidget);
      expect(find.text('إغلاق'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: QrCodeDialog(proxy: null, strings: strings),
          ),
        ),
      );
      await tester.pump();
      expect(find.text(strings.qrErrorMessage), findsOneWidget);
    });

    testWidgets('QrCodeDialog action buttons stay independent and usable at 320dp with 1.5x text', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final strings = AppStrings.of(AppLanguage.arabic);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
          child: MaterialApp(
            home: Scaffold(
              body: QrCodeDialog(proxy: validProxy, strings: strings),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      for (final label in ['نسخ', 'مشاركة', 'مشاركة الصورة', 'حفظ الصورة', 'إغلاق']) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.ensureVisible(find.text('نسخ'));
      await tester.tap(find.text('نسخ'));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('AppNotification shows a floating themed snackbar above the bottom bar', (tester) async {
      final strings = AppStrings.of(AppLanguage.arabic);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => AppNotification.show(
                  context,
                  message: strings.qrSavedGalleryMessage,
                  type: AppNotificationType.success,
                ),
                child: const Text('show'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('show'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text(strings.qrSavedGalleryMessage), findsOneWidget);
      final snack = tester.widget<SnackBar>(find.byType(SnackBar));
      expect(snack.behavior, SnackBarBehavior.floating);
      expect(snack.margin, const EdgeInsets.fromLTRB(20, 0, 20, 88));
      expect(tester.takeException(), isNull);
    });

    test('ShareFormatter includes TeleProxy branding while preserving exact MTProto link', () {
      final arText = ShareFormatter.formatProxyText(validProxy, isArabic: true);
      expect(arText, contains('TeleProxy'));
      expect(arText, contains(validProxy.tmeLink));

      final enText = ShareFormatter.formatProxyText(validProxy, isArabic: false);
      expect(enText, contains('Shared via TeleProxy.'));
      expect(enText, contains(validProxy.tmeLink));
    });
  });
}
