import 'package:flutter/material.dart';

class AppTheme {
  static const Color navyDeep = Color(0xFF0D1B2A);
  static const Color navySurface = Color(0xFF162432);
  static const Color tealPrimary = Color(0xFF00796B);
  static const Color tealDark = Color(0xFF004D40);
  static const Color tealBright = Color(0xFF00BFA5);
  static const Color mintSoft = Color(0xFFE0F2F1);
  static const Color mintBackground = Color(0xFFF1F9F8);

  static const LinearGradient activePillGradient = LinearGradient(
    colors: [tealPrimary, tealDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static final ThemeData lightTheme = light();
  static final ThemeData darkTheme = dark();

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: tealPrimary,
      primary: tealPrimary,
      secondary: navyDeep,
      surface: Colors.white,
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: mintBackground,
      fontFamily: 'Cairo',
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: navyDeep,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 3,
        shadowColor: tealDark.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: tealBright,
      primary: tealBright,
      secondary: tealPrimary,
      surface: navySurface,
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: navyDeep,
      fontFamily: 'Cairo',
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: navySurface,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.35),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
