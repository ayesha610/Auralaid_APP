import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:auralaid_mobile/theme/bionic_theme.dart';

void main() {
  group('BionicTheme', () {
    test('semantic colors are defined', () {
      expect(BionicTheme.bg, isNotNull);
      expect(BionicTheme.safe, isNotNull);
      expect(BionicTheme.danger, isNotNull);
    });

    test('light and dark ThemeData build', () {
      expect(BionicTheme.lightTheme.brightness, Brightness.light);
      expect(BionicTheme.darkTheme.brightness, Brightness.dark);
    });
  });
}
