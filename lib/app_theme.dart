import 'package:flutter/material.dart';

/// Global app theme configuration
class AppTheme {
  static const Color darkBg = Color(0xFF0F0F10);
  static const Color surface = Color(0xFF1C1C1E);
  static const Color gold = Color(0xFFD4AF37);
  static const Color textMuted = Colors.white54;

  static ThemeData get theme {
    return ThemeData.dark().copyWith(
      scaffoldBackgroundColor: darkBg,
      primaryColor: gold,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      // Add more theme properties as needed
    );
  }

  static InputDecoration inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: surface,
    hintStyle: const TextStyle(color: textMuted, fontSize: 14),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide.none,
    ),
  );
}
