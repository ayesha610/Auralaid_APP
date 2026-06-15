import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auralaid_mobile/theme/app_theme_controller.dart';

void main() {
  group('AppThemeController', () {
    test('defaults to dark', () {
      final c = AppThemeController();
      expect(c.themeMode, ThemeMode.dark);
      expect(c.isDark, isTrue);
    });

    test('toggleTheme switches light / dark', () {
      final c = AppThemeController();
      c.toggleTheme(false);
      expect(c.themeMode, ThemeMode.light);
      expect(c.isDark, isFalse);
      c.toggleTheme(true);
      expect(c.themeMode, ThemeMode.dark);
    });
  });
}
