/// Google AI Studio / Gemini API configuration.
///
/// Prefer passing the key at build time (keeps secrets out of source control):
/// `flutter run --dart-define=GEMINI_API_KEY=your_key`
///
/// Keys embedded in client apps can be extracted from the binary; use API
/// restrictions in [Google AI Studio](https://aistudio.google.com/api-keys).
class GeminiConfig {
  GeminiConfig._();

  static const String apiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: '',
  );

  /// Stable, fast model for chat (v1beta).
  static const String model = 'gemini-2.0-flash';

  static bool get isConfigured => apiKey.isNotEmpty;
}
