import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// App design system — dark + vibrant accent.
class AppTheme {
  AppTheme._();

  // ── Palette ────────────────────────────────────────────────────────────
  static const Color primary    = Color(0xFF6C63FF);   // Vivid violet
  static const Color secondary  = Color(0xFF03DAC6);   // Teal accent
  static const Color surface    = Color(0xFF1E1E2E);   // Dark surface
  static const Color background = Color(0xFF12121C);   // Deep bg
  static const Color cardColor  = Color(0xFF252538);   // Card surface
  static const Color error      = Color(0xFFCF6679);
  static const Color textHigh   = Color(0xFFF0F0FF);
  static const Color textMed    = Color(0xFFB0B0CC);
  static const Color textLow    = Color(0xFF6B6B8A);

  static const Color clientAccent = Color(0xFF6C63FF);
  static const Color workerAccent = Color(0xFF00C897);

  // Status chips
  static const Color open        = Color(0xFF00C897);
  static const Color inProgress  = Color(0xFFFFB547);
  static const Color cancelled   = Color(0xFFCF6679);
  static const Color expired     = Color(0xFF6B6B8A);

  // ── Theme ──────────────────────────────────────────────────────────────
  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary:   primary,
        secondary: secondary,
        surface:   surface,
        error:     error,
        onPrimary:   Colors.white,
        onSecondary: Colors.black,
        onSurface:   textHigh,
      ),
      scaffoldBackgroundColor: background,
      cardColor: cardColor,
      textTheme: GoogleFonts.outfitTextTheme(
        const TextTheme(
          displayLarge:  TextStyle(color: textHigh),
          displayMedium: TextStyle(color: textHigh),
          bodyLarge:     TextStyle(color: textHigh),
          bodyMedium:    TextStyle(color: textMed),
          labelLarge:    TextStyle(color: textHigh, fontWeight: FontWeight.w600),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: textHigh, fontSize: 20, fontWeight: FontWeight.w700,
        ),
        iconTheme: IconThemeData(color: textHigh),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF3A3A5C)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: error),
        ),
        hintStyle: const TextStyle(color: textLow),
        labelStyle: const TextStyle(color: textMed),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          elevation: 4,
          shadowColor: primary.withValues(alpha: 0.4),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: cardColor,
        labelStyle: const TextStyle(color: textMed, fontSize: 12),
        side: const BorderSide(color: Color(0xFF3A3A5C)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      dividerColor: const Color(0xFF2A2A40),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────
  static LinearGradient get primaryGradient => const LinearGradient(
    colors: [Color(0xFF6C63FF), Color(0xFF9D4EDD)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get workerGradient => const LinearGradient(
    colors: [Color(0xFF00C897), Color(0xFF00A86B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static Color jobStatusColor(String status) => switch (status.toUpperCase()) {
    'OPEN'        => open,
    'IN_PROGRESS' => inProgress,
    'CANCELLED'   => cancelled,
    'EXPIRED'     => expired,
    _             => textLow,
  };
}
