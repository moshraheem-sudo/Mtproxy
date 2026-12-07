import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

enum AppNotificationType { success, warning, error, info }

/// Unified compact floating notification bar that adapts to Light/Dark themes
/// and floats above the bottom navigation bar without obscuring controls.
class AppNotification {
  const AppNotification._();

  static void show(
    BuildContext context, {
    required String message,
    AppNotificationType type = AppNotificationType.success,
    Duration duration = const Duration(milliseconds: 2200),
  }) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final (IconData icon, Color accent) = switch (type) {
      AppNotificationType.success => (Icons.check_circle_rounded, AppTheme.tealPrimary),
      AppNotificationType.warning => (Icons.warning_amber_rounded, const Color(0xFFD97706)),
      AppNotificationType.error => (Icons.error_rounded, const Color(0xFFDC2626)),
      AppNotificationType.info => (Icons.info_rounded, AppTheme.tealPrimary),
    };

    final bgColor = isDark ? const Color(0xFF16283A) : const Color(0xFFFFFFFF);
    final borderColor = accent.withValues(alpha: isDark ? 0.55 : 0.35);
    final textColor = isDark ? Colors.white : const Color(0xFF0D1B2A);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 4,
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 88),
          duration: duration,
          content: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 340),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: borderColor, width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.35 : 0.10),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: accent, size: 18),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
  }
}
