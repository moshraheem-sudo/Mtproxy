import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

class TeleProxyWaveBackground extends StatelessWidget {
  final Widget child;

  const TeleProxyWaveBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF08121B), AppTheme.navyDeep, const Color(0xFF0A1F24)]
              : [const Color(0xFFE8F5F3), Colors.white, const Color(0xFFEDF7F6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _WavePainter(isDark: isDark),
          child: child,
        ),
      ),
    );
  }
}

class _WavePainter extends CustomPainter {
  final bool isDark;

  _WavePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = (isDark ? AppTheme.tealBright : AppTheme.tealPrimary).withValues(alpha: isDark ? 0.08 : 0.07)
      ..style = PaintingStyle.fill;

    final topPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width * 0.65, 0)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.08, 0, size.height * 0.16)
      ..close();
    canvas.drawPath(topPath, paint1);

    final bottomPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.78)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.88, size.width * 0.55, size.height)
      ..close();
    canvas.drawPath(bottomPath, paint1);
  }

  @override
  bool shouldRepaint(covariant _WavePainter oldDelegate) => oldDelegate.isDark != isDark;
}
