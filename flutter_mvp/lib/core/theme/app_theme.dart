import 'package:flutter/material.dart';

class AppTheme {
  static ThemeData get kids => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF4F6F8),
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF245C9A)),
  );
  static ThemeData get adult => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF17212B),
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF80CBC4),
      brightness: Brightness.dark,
    ),
  );
}
