import '../models/proxy_entity.dart';

/// Formats branded share messages without modifying the underlying MTProto link.
class ShareFormatter {
  static String formatProxyText(ProxyEntity proxy, {required bool isArabic}) {
    final link = proxy.tmeLink;
    if (isArabic) {
      return 'TeleProxy — نقطة اتصال تيليجرام\n\n$link\n\nتمت المشاركة عبر تطبيق TeleProxy.';
    }
    return 'TeleProxy — Telegram Connection Point\n\n$link\n\nShared via TeleProxy.';
  }
}
