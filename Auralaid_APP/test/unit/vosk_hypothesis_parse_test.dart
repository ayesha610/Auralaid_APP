import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

/// Mirrors the JSON shape emitted by vosk Android for partial / final lines.
String? partialTextFromHypothesis(String raw) {
  if (raw.isEmpty) {
    return null;
  }
  try {
    final decoded = json.decode(raw);
    if (decoded is Map<String, dynamic>) {
      return (decoded['partial'] ?? '').toString();
    }
  } catch (_) {}
  return raw;
}

String? finalTextFromHypothesis(String raw) {
  if (raw.isEmpty) {
    return null;
  }
  try {
    final decoded = json.decode(raw);
    if (decoded is Map<String, dynamic>) {
      return (decoded['text'] ?? '').toString().trim();
    }
  } catch (_) {}
  return null;
}

void main() {
  group('Vosk hypothesis JSON (contract)', () {
    test('partial JSON', () {
      expect(
        partialTextFromHypothesis('{"partial":"hello"}'),
        'hello',
      );
    });

    test('final JSON', () {
      expect(
        finalTextFromHypothesis('{"text":"hello world"}'),
        'hello world',
      );
    });

    test('non-JSON partial fallback', () {
      expect(partialTextFromHypothesis('fallback'), 'fallback');
    });
  });
}
