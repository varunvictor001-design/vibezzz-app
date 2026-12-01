import 'package:flutter/material.dart';

class VibezzzTheme {
  static const background = Color(0xFF0B0A12);
  static const surface = Color(0xFF171522);
  static const surfaceAlt = Color(0xFF211D31);
  static const violet = Color(0xFF9B7BFF);
  static const lavender = Color(0xFFD1C4FF);
  static const muted = Color(0xFF9B96AA);

  static final dark = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: background,
    colorScheme: const ColorScheme.dark(
      primary: violet,
      secondary: lavender,
      surface: surface,
      error: Color(0xFFFF6B81),
    ),
    useMaterial3: true,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceAlt,
      hintStyle: const TextStyle(color: muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: violet, width: 1.2),
      ),
    ),
  );
}
