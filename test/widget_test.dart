import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:teleproxy_flutter/main.dart';
import 'package:teleproxy_flutter/src/data/settings_store.dart';
import 'package:teleproxy_flutter/src/state/teleproxy_controller.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('TeleProxyApp renders 3 navigation tabs with نقاط الاتصال in Arabic RTL', (WidgetTester tester) async {
    final controller = TeleProxyController();
    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    expect(find.text('TeleProxy'), findsOneWidget);
    expect(find.text('الاتصال'), findsOneWidget);
    expect(find.text('نقاط الاتصال'), findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
    expect(find.text('البروكسيات'), findsNothing);
  });

  testWidgets('Home screen merges Hero text, places Hero -> Sync -> Smart Connect, and centers Auto-Sync', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 1100);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = TeleProxyController();
    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    expect(find.text('اتصال ذكي وأكثر استقراراً'), findsOneWidget);
    expect(find.byKey(const ValueKey('home_intro_card')), findsNothing);
    expect(find.byKey(const ValueKey('smart_connect_button')), findsOneWidget);

    final heroTop = tester.getTopLeft(find.byKey(const ValueKey('home_hero_banner'))).dy;
    final syncTop = tester.getTopLeft(find.byKey(const ValueKey('home_sync_card'))).dy;
    final smartTop = tester.getTopLeft(find.byKey(const ValueKey('home_smart_connect_card'))).dy;
    expect(heroTop, lessThan(syncTop));
    expect(syncTop, lessThan(smartTop));

    final cardCenter = tester.getCenter(find.byKey(const ValueKey('home_sync_card'))).dx;
    final badgeCenter = tester.getCenter(find.byKey(const ValueKey('home_autosync_badge'))).dx;
    expect((cardCenter - badgeCenter).abs(), lessThan(2.0));
  });

  testWidgets('Direct tap from Connect to Settings and back jumps immediately without showing middle tab', (WidgetTester tester) async {
    final controller = TeleProxyController();
    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    // Jump directly from Connect (0) -> Settings (2)
    await tester.tap(find.text('الإعدادات'));
    await tester.pump();
    expect(find.text('تخصيص اللغة والمظهر والمزامنة'), findsOneWidget);
    expect(find.text('0 نقطة اتصال متاحة'), findsNothing);

    // Jump directly from Settings (2) -> Connect (0)
    await tester.tap(find.text('الاتصال'));
    await tester.pump();
    expect(find.byKey(const ValueKey('home_hero_banner')), findsOneWidget);
    expect(find.text('0 نقطة اتصال متاحة'), findsNothing);
  });

  testWidgets('TeleProxyApp supports horizontal swipe navigation synced with bottom bar', (WidgetTester tester) async {
    final controller = TeleProxyController();
    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('0 نقطة اتصال متاحة'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('تخصيص اللغة والمظهر والمزامنة'), findsOneWidget);

    await tester.fling(find.byType(PageView), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('0 نقطة اتصال متاحة'), findsOneWidget);
  });

  testWidgets('Theme switching is immediate and preserves Settings page state', (WidgetTester tester) async {
    final controller = TeleProxyController();
    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    await tester.tap(find.text('الإعدادات'));
    await tester.pump();
    expect(find.text('تخصيص اللغة والمظهر والمزامنة'), findsOneWidget);

    await tester.tap(find.text('داكن'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(controller.themeMode, AppThemeMode.dark);
    expect(find.text('تخصيص اللغة والمظهر والمزامنة'), findsOneWidget);

    await tester.tap(find.text('فاتح'));
    await tester.pump(const Duration(milliseconds: 150));
    expect(controller.themeMode, AppThemeMode.light);
    expect(find.text('تخصيص اللغة والمظهر والمزامنة'), findsOneWidget);
  });

  testWidgets('Responsive layout passes 320/360/390/412dp widths at 1.0x, 1.5x, and 2.0x text scales', (WidgetTester tester) async {
    for (final width in [320.0, 360.0, 390.0, 412.0]) {
      for (final scale in [1.0, 1.5, 2.0]) {
        tester.view.physicalSize = Size(width, 720);
        tester.view.devicePixelRatio = 1.0;

        final controller = TeleProxyController();
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: TeleProxyApp(controller: controller),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('نقاط الاتصال'));
        await tester.pump();
        await tester.tap(find.text('الإعدادات'));
        await tester.pump();

        expect(tester.takeException(), isNull);
      }
    }
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('TeleProxyApp switches language to English LTR and Dark theme', (WidgetTester tester) async {
    final controller = TeleProxyController();
    await controller.setLanguage(AppLanguage.english);
    await controller.setThemeMode(AppThemeMode.dark);

    await tester.pumpWidget(TeleProxyApp(controller: controller));
    await tester.pump();

    expect(find.text('Connect'), findsWidgets);
    expect(find.text('Connections'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
