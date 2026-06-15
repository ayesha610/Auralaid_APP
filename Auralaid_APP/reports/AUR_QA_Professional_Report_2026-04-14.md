# Professional QA Report

- **Report ID:** `AUR-QA-2026-04-14-001`
- **Project:** `auralaid_mobile`
- **Date:** `2026-04-14`

## Section A: Indexed Elements (with IDs)
- `ELM-001` | **Project Root** | `PASS`
  - Detail: Directory inventory
- `ELM-002` | **Static Analysis Config** | `PASS`
  - Detail: analysis_options.yaml detected
- `ELM-003` | **Dependency Manifest** | `PASS`
  - Detail: pubspec.yaml detected
- `ELM-004` | **Application Sources** | `PASS`
  - Detail: 23 Dart files indexed under lib/
- `ELM-005` | **Test Sources** | `PASS`
  - Detail: 8 Dart files indexed under test/
- `ELM-006` | **Assets** | `PASS`
  - Detail: Model assets indexed under assets/models/
- `ELM-007` | **Android Target** | `PASS`
  - Detail: android/ present
- `ELM-008` | **iOS Target** | `PASS`
  - Detail: ios/ present
- `ELM-009` | **Web Target** | `PASS`
  - Detail: web/ present
- `ELM-010` | **Desktop Targets** | `PASS`
  - Detail: windows/, linux/, macos/ present
- `ELM-011` | **IDE Lint Diagnostics** | `PASS`
  - Detail: No linter diagnostics returned for lib/ and test/
- `ELM-012` | **CLI Analyze Command** | `BLOCKED`
  - Detail: flutter analyze attempted
- `ELM-013` | **CLI Test Command** | `BLOCKED`
  - Detail: flutter test execution not possible without Flutter CLI

## Section B: Test Case Catalog (with IDs)
- `TST-001` | `widget_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: AuralaidApp smoke: welcome shell loads
- `TST-002` | `app_theme_controller_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: defaults to dark
- `TST-003` | `app_theme_controller_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: toggleTheme switches light / dark
- `TST-004` | `bionic_theme_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: semantic colors are defined
- `TST-005` | `bionic_theme_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: light and dark ThemeData build
- `TST-006` | `gemini_config_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: model id is stable
- `TST-007` | `gemini_config_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: isConfigured reflects dart-define
- `TST-008` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: vitals_esp finger on: HR / SpO2 / temp + legacy fields
- `TST-009` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: finger off: no HR/SpO display; temp still from temp_c
- `TST-010` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: legacy heart_rate / spo2 / skin_temp when keys lowercased
- `TST-011` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: waiting blob: message only
- `TST-012` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: empty string HR fields parse as null
- `TST-013` | `pi_vitals_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: pulse_present as 1 / 0 strings
- `TST-014` | `vosk_hypothesis_parse_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: partial JSON
- `TST-015` | `vosk_hypothesis_parse_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: final JSON
- `TST-016` | `vosk_hypothesis_parse_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: non-JSON partial fallback
- `TST-017` | `glass_card_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: GlassCard renders child in dark theme
- `TST-018` | `transcription_screen_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: TranscriptionScreen shows OLED shell and EN/UR toggles
- `TST-019` | `transcription_screen_test.dart` | `NOT EXECUTED (ENV BLOCKED)`
  - Case: UR toggle requests RTL directionality

## Section C: Conclusion
- Source indexing and lint diagnostics completed successfully.
- Runtime test execution is currently blocked because `flutter` CLI is not available in PATH.
- After fixing environment, run `flutter pub get`, `flutter analyze`, and `flutter test --coverage`.