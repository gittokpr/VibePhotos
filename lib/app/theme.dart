import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.light(
      primary: Color(0xFF1A73E8),
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: Color(0xFF202124),
      secondary: Color(0xFF5F6368),
      error: Color(0xFFD93025),
    ),
    // App bar: white bg, no elevation, dark text
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF202124),
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
    // Bottom nav: white bg, Google Blue selected
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: Color(0xFF1A73E8),
      unselectedItemColor: Color(0xFF5F6368),
      type: BottomNavigationBarType.fixed,
      elevation: 8,
    ),
    // FAB: Google Blue
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: Color(0xFF1A73E8),
      foregroundColor: Colors.white,
      shape: StadiumBorder(),
    ),
    // Cards: subtle rounded corners
    cardTheme: CardThemeData(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    // Input fields
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
      ),
      filled: true,
      fillColor: Color(0xFFF1F3F4),
    ),
  );
}
