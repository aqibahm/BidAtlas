// lib/theme/app_theme.dart

import 'package:flutter/material.dart';

class AppTheme {
  static const navy       = Color(0xFF002244);
  static const blue       = Color(0xFF005BAA);
  static const lightBlue  = Color(0xFFEEF3FA);
  static const borderBlue = Color(0xFFC8D8ED);
  static const wbGreen    = Color(0xFF2D6A4F);
  static const tedBlue    = Color(0xFF003399);
  static const urgentRed  = Color(0xFF991B1B);
  static const warnAmber  = Color(0xFFB45309);
  static const okGreen    = Color(0xFF1B5E20);

  static ThemeData get light => ThemeData(
    useMaterial3:            true,
    colorSchemeSeed:         blue,
    scaffoldBackgroundColor: const Color(0xFFF4F7FB),
    appBarTheme: const AppBarTheme(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      elevation:       0,
      centerTitle:     false,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color:     Colors.white,
      shape:     RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side:         const BorderSide(color: borderBlue, width: 0.5),
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled:      true,
      fillColor:   Colors.white,
      border:      OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: borderBlue),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: borderBlue),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide:   const BorderSide(color: blue, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        shape:           RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    ),
  );
}