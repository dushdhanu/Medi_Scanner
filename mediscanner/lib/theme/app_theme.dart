import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Medical Palette
  static const Color primaryColor = Color(0xFF00696B); // Deep Medical Teal (Light)
  static const Color primaryLight = Color(0xFF2DD4BF); // Luminous Medical Mint/Teal (Dark)
  static const Color primaryDark = Color(0xFF004D40);

  static const Color secondaryColor = Color(0xFF0284C7); // Clinical Cerulean Blue
  static const Color secondaryDark = Color(0xFF38BDF8); // Radiant Sky Blue
  static const Color accentColor = Color(0xFF16A34A); // Medical Safe Green
  static const Color warningColor = Color(0xFFD97706); // Amber Warning
  static const Color dangerColor = Color(0xFFDC2626); // Caution Red

  // Surfaces & Backgrounds
  static const Color surfaceLight = Color(0xFFF8FAFC); // Clean clinical slate
  static const Color surfaceDark = Color(0xFF0B1315); // Deep midnight medical slate

  static const Color cardLight = Colors.white;
  static const Color cardDark = Color(0xFF131F22); // High contrast card slate
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color borderDark = Color(0xFF1F3337);

  // Helper methods for dynamic widget styling
  static Color getPrimary(bool isDark) => isDark ? primaryLight : primaryColor;
  static Color getBackground(bool isDark) => isDark ? surfaceDark : surfaceLight;
  static Color getCard(bool isDark) => isDark ? cardDark : cardLight;
  static Color getBorder(bool isDark) => isDark ? borderDark : borderLight;
  static Color getTextPrimary(bool isDark) => isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color getTextSecondary(bool isDark) => isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);

  static ThemeData lightTheme() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        brightness: Brightness.light,
        primary: primaryColor,
        secondary: secondaryColor,
        surface: surfaceLight,
        error: dangerColor,
      ),
      scaffoldBackgroundColor: surfaceLight,
      textTheme: baseTextTheme.copyWith(
        displaySmall: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
        headlineMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
        titleLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFF0F172A)),
        titleMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFF0F172A)),
        bodyLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w400, color: const Color(0xFF1E293B)),
        bodyMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w400, color: const Color(0xFF334155)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFF0F172A),
        ),
        iconTheme: IconThemeData(color: Color(0xFF0F172A)),
      ),
      cardTheme: CardThemeData(
        color: cardLight,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderLight, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryColor,
          side: const BorderSide(color: primaryColor, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryColor,
        unselectedLabelColor: Color(0xFF64748B),
        indicatorColor: primaryColor,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: borderLight,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
      ),
    );
  }

  static ThemeData darkTheme() {
    final baseTextTheme = GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme);

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryLight,
        brightness: Brightness.dark,
        primary: primaryLight,
        secondary: secondaryDark,
        surface: surfaceDark,
        error: dangerColor,
      ),
      scaffoldBackgroundColor: surfaceDark,
      textTheme: baseTextTheme.copyWith(
        displaySmall: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFFF8FAFC)),
        headlineMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFFF8FAFC)),
        titleLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, color: const Color(0xFFF8FAFC)),
        titleMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w600, color: const Color(0xFFF8FAFC)),
        bodyLarge: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w400, color: const Color(0xFFF1F5F9)),
        bodyMedium: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w400, color: const Color(0xFFCBD5E1)),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Color(0xFFF8FAFC),
        ),
        iconTheme: IconThemeData(color: Color(0xFFF8FAFC)),
      ),
      cardTheme: CardThemeData(
        color: cardDark,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: borderDark, width: 1),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryLight,
          foregroundColor: const Color(0xFF003737),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryLight,
          side: const BorderSide(color: primaryLight, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: primaryLight,
        unselectedLabelColor: Color(0xFF94A3B8),
        indicatorColor: primaryLight,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: borderDark,
        labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        unselectedLabelStyle: TextStyle(fontWeight: FontWeight.w500, fontSize: 15),
      ),
    );
  }
}
