import 'package:flutter/material.dart';
abstract final class AppTheme {
  static const brand = Color(0xFF5B5CE2);
  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);
  static ThemeData _theme(Brightness b) {
    final scheme = ColorScheme.fromSeed(seedColor: brand, brightness: b);
    return ThemeData(
      useMaterial3: true, colorScheme: scheme,
      scaffoldBackgroundColor: b == Brightness.light ? const Color(0xFFF7F8FC) : const Color(0xFF101116),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none)),
    );
  }
}
