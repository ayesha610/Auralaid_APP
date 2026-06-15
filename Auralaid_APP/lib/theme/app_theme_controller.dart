import 'package:flutter/material.dart';

class AppThemeController extends ChangeNotifier {
  ThemeMode _themeMode = ThemeMode.dark;

  ThemeMode get themeMode => _themeMode;
  bool get isDark => _themeMode == ThemeMode.dark;

  void toggleTheme(bool darkModeEnabled) {
    _themeMode = darkModeEnabled ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }
}
