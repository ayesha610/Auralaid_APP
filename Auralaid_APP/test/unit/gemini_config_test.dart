import 'package:flutter_test/flutter_test.dart';
import 'package:auralaid_mobile/config/gemini_config.dart';

void main() {
  group('GeminiConfig', () {
    test('model id is stable', () {
      expect(GeminiConfig.model, 'gemini-2.0-flash');
    });

    test('isConfigured reflects dart-define (empty in test VM)', () {
      expect(GeminiConfig.isConfigured, isFalse);
    });
  });
}
