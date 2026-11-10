import 'package:flutter/material.dart';

/// Cores e estilos do app, seguindo o design do Figma (índigo + cinza claro).
class AppTheme {
  AppTheme._();

  // Equivalentes às classes do Tailwind usadas no Figma.
  static const indigo600 = Color(0xFF4F46E5);
  static const indigo700 = Color(0xFF4338CA);
  static const indigo100 = Color(0xFFE0E7FF);
  static const cinzaFundo = Color(0xFFF9FAFB); // gray-50
  static const cinzaBorda = Color(0xFFE5E7EB); // gray-200
  static const cinzaTexto = Color(0xFF4B5563); // gray-600
  static const cinzaIcone = Color(0xFF9CA3AF); // gray-400

  static ThemeData get claro {
    final cores = ColorScheme.fromSeed(
      seedColor: indigo600,
      primary: indigo600,
      surface: Colors.white,
    );

    final bordaCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: const BorderSide(color: cinzaBorda),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: cores,
      scaffoldBackgroundColor: cinzaFundo,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black87,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 1,
        shape: Border(bottom: BorderSide(color: cinzaBorda)),
        titleTextStyle: TextStyle(
          color: indigo600,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 1,
        shadowColor: Colors.black12,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: cinzaBorda),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: bordaCampo,
        enabledBorder: bordaCampo,
        focusedBorder: bordaCampo.copyWith(
          borderSide: const BorderSide(color: indigo600, width: 2),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: indigo600,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      tabBarTheme: const TabBarThemeData(
        labelColor: indigo600,
        unselectedLabelColor: cinzaTexto,
        indicatorColor: indigo600,
        dividerColor: cinzaBorda,
      ),
    );
  }
}
