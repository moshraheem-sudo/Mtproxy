import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../i18n/app_strings.dart';
import '../../models/proxy_entity.dart';
import '../../native/native_bridge.dart';
import '../../theme/app_theme.dart';
import '../../utils/qr_payload_validator.dart';
import '../../utils/share_formatter.dart';
import 'app_notification.dart';

class QrCodeDialog extends StatefulWidget {
  final ProxyEntity? proxy;
  final AppStrings strings;

  const QrCodeDialog({
    super.key,
    required this.proxy,
    required this.strings,
  });

  @override
  State<QrCodeDialog> createState() => _QrCodeDialogState();
}

class _QrCodeDialogState extends State<QrCodeDialog> {
  final GlobalKey _qrBoundaryKey = GlobalKey();
  bool _isSharingImage = false;
  bool _isSavingImage = false;

  Future<Uint8List?> _captureQrPng() async {
    final boundary = _qrBoundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  Future<void> _shareQrImage(String link, String server) async {
    if (_isSharingImage) return;
    setState(() => _isSharingImage = true);
    try {
      final bytes = await _captureQrPng();
      if (bytes == null) return;
      final file = XFile.fromData(
        bytes,
        mimeType: 'image/png',
        name: 'teleproxy_${server.replaceAll('.', '_')}.png',
      );
      await SharePlus.instance.share(
        ShareParams(files: [file], text: link),
      );
    } finally {
      if (mounted) setState(() => _isSharingImage = false);
    }
  }

  Widget _actionButton({
    required bool compact,
    required Widget icon,
    required String label,
    required VoidCallback? onPressed,
    bool tonal = false,
  }) {
    final content = compact
        ? Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [icon, const SizedBox(width: 8), Text(label)],
          );
    return tonal
        ? FilledButton.tonal(onPressed: onPressed, child: content)
        : OutlinedButton(onPressed: onPressed, child: content);
  }

  Future<void> _saveQrImage(String server) async {
    if (_isSavingImage) return;
    setState(() => _isSavingImage = true);
    try {
      final bytes = await _captureQrPng();
      if (bytes == null) return;
      final fileName = 'teleproxy_qr_${server.replaceAll('.', '_')}_${DateTime.now().millisecondsSinceEpoch}.png';
      final saved = await NativeBridge().saveQrImageToGallery(bytes, fileName);
      if (!mounted) return;
      AppNotification.show(
        context,
        message: saved ? widget.strings.qrSavedGalleryMessage : widget.strings.qrSaveFailedMessage,
        type: saved ? AppNotificationType.success : AppNotificationType.error,
      );
    } catch (_) {
      if (!mounted) return;
      AppNotification.show(
        context,
        message: widget.strings.qrSaveFailedMessage,
        type: AppNotificationType.error,
      );
    } finally {
      if (mounted) setState(() => _isSavingImage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = widget.strings;
    final proxy = widget.proxy;
    final validation = QrPayloadValidator.buildAndValidate(proxy);

    final isDark = theme.brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final compactActions = MediaQuery.sizeOf(context).width < 380 || textScale > 1.25;
    final cardBg = isDark ? const Color(0xFF122333) : Colors.white;
    final cardBorder = isDark ? const Color(0xFF244256) : Colors.grey.shade300;
    final brandTextColor = isDark ? Colors.white : const Color(0xFF0D1B2A);
    final subTextColor = isDark ? const Color(0xFF9EB3C2) : const Color(0xFF546E7A);

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF16283A) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Row(
        children: [
          const Icon(Icons.qr_code_2_rounded, color: AppTheme.tealPrimary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              strings.qrDialogTitle,
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 300,
        child: SingleChildScrollView(
        child: validation.isValid && proxy != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RepaintBoundary(
                    key: _qrBoundaryKey,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: cardBorder),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: SizedBox(
                              width: 204,
                              height: 204,
                              child: QrImageView(
                                data: validation.payload!,
                                version: QrVersions.auto,
                                size: 204,
                                gapless: false,
                                backgroundColor: Colors.white,
                                errorCorrectionLevel: QrErrorCorrectLevel.M,
                                eyeStyle: const QrEyeStyle(
                                  eyeShape: QrEyeShape.square,
                                  color: Colors.black,
                                ),
                                dataModuleStyle: const QrDataModuleStyle(
                                  dataModuleShape: QrDataModuleShape.square,
                                  color: Colors.black,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: Image.asset(
                                  'assets/images/ic_app_foreground_art.jpg',
                                  width: 22,
                                  height: 22,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'TeleProxy',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: brandTextColor,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            strings.sharedViaTeleProxy,
                            style: TextStyle(
                              color: subTextColor,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    '${proxy.server}:${proxy.port}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Chip(
                    label: Text(proxy.secretType, style: theme.textTheme.labelSmall),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      _actionButton(
                        compact: compactActions,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: strings.actionCopy,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: validation.payload!));
                          AppNotification.show(
                            context,
                            message: strings.copiedToClipboard,
                            type: AppNotificationType.success,
                          );
                        },
                      ),
                      _actionButton(
                        compact: compactActions,
                        icon: const Icon(Icons.share_rounded, size: 18),
                        label: strings.actionShare,
                        onPressed: () => SharePlus.instance.share(
                          ShareParams(
                            text: ShareFormatter.formatProxyText(
                              proxy,
                              isArabic: strings.isArabic,
                            ),
                          ),
                        ),
                      ),
                      _actionButton(
                        compact: compactActions,
                        tonal: true,
                        icon: _isSharingImage
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.image_outlined, size: 18),
                        label: strings.shareQrImageBtn,
                        onPressed: _isSharingImage
                            ? null
                            : () => _shareQrImage(validation.payload!, proxy.server),
                      ),
                      _actionButton(
                        compact: compactActions,
                        tonal: true,
                        icon: _isSavingImage
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.save_alt_rounded, size: 18),
                        label: strings.saveQrImageBtn,
                        onPressed: _isSavingImage
                            ? null
                            : () => _saveQrImage(proxy.server),
                      ),
                    ],
                  ),
                ],
              )
            : Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.red, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      strings.qrErrorMessage,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.closeBtn),
        ),
      ],
    );
  }
}
