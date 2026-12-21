import 'package:flutter/material.dart';

class EchoPalette {
  static const ink = Color(0xFF17324A);
  static const deepWater = Color(0xFF0F2537);
  static const wave = Color(0xFF3C8D86);
  static const waveSoft = Color(0xFFD9EDEA);
  static const paper = Color(0xFFF7F8F4);
  static const mist = Color(0xFFEAF0ED);
  static const signal = Color(0xFFC65D3B);
  static const gold = Color(0xFFD6A84F);
}

class EchoTheme {
  static ThemeData secure() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: EchoPalette.wave,
      brightness: Brightness.light,
      primary: EchoPalette.wave,
      surface: EchoPalette.paper,
      error: EchoPalette.signal,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: EchoPalette.paper,
      textTheme: const TextTheme(
        displaySmall: TextStyle(
          color: EchoPalette.deepWater,
          fontSize: 34,
          fontWeight: FontWeight.w700,
          height: 1.05,
          letterSpacing: -1.2,
        ),
        headlineSmall: TextStyle(
          color: EchoPalette.deepWater,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          height: 1.12,
        ),
        titleLarge: TextStyle(
          color: EchoPalette.deepWater,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
        bodyLarge: TextStyle(
          color: EchoPalette.ink,
          fontSize: 16,
          height: 1.42,
        ),
        bodyMedium: TextStyle(
          color: EchoPalette.ink,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: EchoPalette.mist),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: EchoPalette.mist),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: EchoPalette.wave, width: 1.6),
        ),
      ),
    );
  }

  static ThemeData cover() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
      scaffoldBackgroundColor: const Color(0xFFF4F6FB),
    );
  }
}
