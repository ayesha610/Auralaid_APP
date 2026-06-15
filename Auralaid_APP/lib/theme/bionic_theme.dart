import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BionicTheme {
  static const Color bg = Color(0xFF050505); // Deep OLED Black
  static const Color card = Color(0xFF0B0F19); // Slightly lighter black
  static const Color primary = Color(0xFF2D8CFF); // Professional Blue
  static const Color safe = Color(0xFF00D2D3); // Cyan/Teal (Medical Safe)
  static const Color warn = Color(0xFFFFD60A); 
  static const Color danger = Color(0xFFFF3B30);
  static const Color alert = Color(0xFFFF9F0A); // <--- ADDED THIS BACK (Orange)
  static const Color textDim = Color(0xFF9BA3B4); // Slate Grey

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      primaryColor: primary,
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme).apply(
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: safe,
        surface: card,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      useMaterial3: true,
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
      primaryColor: primary,
      textTheme: GoogleFonts.interTextTheme(ThemeData.light().textTheme).apply(
        bodyColor: const Color(0xFF111827),
        displayColor: const Color(0xFF111827),
      ),
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: safe,
        surface: Colors.white,
        error: danger,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: Color(0xFF111827),
      ),
      useMaterial3: true,
    );
  }

  static Color dimText(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? textDim
        : const Color(0xFF6B7280);
  }

  static Color panelColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? card
        : Colors.white;
  }

  static Color adaptiveBackground(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? bg
        : const Color(0xFFF5F7FB);
  }
}