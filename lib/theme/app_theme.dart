import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color deepGreen = Color(0xFF1F3D2B);
  static const Color darkGreen = Color(0xFF10281B);
  static const Color leafGreen = Color(0xFF2F6B3F);
  static const Color sunOrange = Color(0xFFE98A15);
  static const Color skyBlue = Color(0xFF1D4E89);
  static const Color clay = Color(0xFFF4F0E6);
  static const Color mist = Color(0xFFF8F6F0);

  static ThemeData light() {
    final base = ThemeData.light();
    final heading = GoogleFonts.spaceGroteskTextTheme(base.textTheme);
    final body = GoogleFonts.workSansTextTheme(base.textTheme);

    final textTheme = heading.copyWith(
      bodyLarge: body.bodyLarge,
      bodyMedium: body.bodyMedium,
      bodySmall: body.bodySmall,
      labelLarge: body.labelLarge,
      labelMedium: body.labelMedium,
      labelSmall: body.labelSmall,
    );

    return ThemeData(
      useMaterial3: true,
      textTheme: textTheme,
      scaffoldBackgroundColor: mist,
      colorScheme: const ColorScheme(
        brightness: Brightness.light,
        primary: deepGreen,
        onPrimary: Colors.white,
        secondary: sunOrange,
        onSecondary: Colors.white,
        tertiary: skyBlue,
        onTertiary: Colors.white,
        background: mist,
        onBackground: darkGreen,
        surface: clay,
        onSurface: darkGreen,
        error: Color(0xFFB00020),
        onError: Colors.white,
      ),
      cardTheme: CardThemeData(
        color: clay,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: darkGreen,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(color: darkGreen),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.all(sunOrange),
          foregroundColor: WidgetStateProperty.all(Colors.white),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.transparent),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: deepGreen, width: 1.2),
        ),
      ),
    );
  }
}
