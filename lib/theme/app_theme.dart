// lib/theme/app_theme.dart

import 'package:flutter/material.dart';

class AppTheme {
  // iOS-style color palette - more subtle and refined
  static const navy       = Color(0xFF00338D); // KPMG blue
  static const blue       = Color(0xFF007AFF); // iOS system blue
  static const lightBlue  = Color(0xFFF2F2F7); // iOS light gray background
  static const borderBlue = Color(0xFFC6C6C8); // iOS border color
  static const wbGreen    = Color(0xFF34C759); // iOS green
  static const tedBlue    = Color(0xFF007AFF); // iOS blue
  static const urgentRed  = Color(0xFFFF3B30); // iOS red
  static const warnAmber  = Color(0xFFFF9500); // iOS orange
  static const okGreen    = Color(0xFF34C759); // iOS green

  static ThemeData get light => ThemeData(
    useMaterial3:            false, // Disable Material 3 for more iOS-like appearance
    colorSchemeSeed:         blue,
    scaffoldBackgroundColor: const Color(0xFFF2F2F7), // iOS system background
    appBarTheme: AppBarTheme(
      backgroundColor: navy,
      foregroundColor: Colors.white,
      elevation:       0,
      centerTitle:     true, // iOS centers titles
      titleTextStyle: const TextStyle(
        color: Colors.white,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      shadowColor: Colors.black.withOpacity(0.1),
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      color:     Colors.white,
      shadowColor: Colors.black.withOpacity(0.08),
      shape:     RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16), // More rounded for iOS
      ),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled:      true,
      fillColor:   Colors.white,
      border:      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12), // More rounded
        borderSide:   BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:   BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:   const BorderSide(color: blue, width: 1),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      hintStyle: TextStyle(color: Colors.grey[500]),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: blue,
        foregroundColor: Colors.white,
        elevation:       0,
        shadowColor:     Colors.transparent,
        shape:           RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12), // More rounded
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: blue,
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: navy,
        side: const BorderSide(color: borderBlue),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: blue,
      unselectedItemColor: Color(0xFF8E8E93), // iOS unselected color
      selectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
      unselectedLabelStyle: TextStyle(fontSize: 10),
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
  );
}