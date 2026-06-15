import 'package:flutter_test/flutter_test.dart';
import 'package:auralaid_mobile/services/pi_bridge_service.dart';

void main() {
  group('PiVitals.fromJson — Pi / ESP contract', () {
    test('vitals_esp finger on: HR / SpO₂ / temp + legacy fields', () {
      final v = PiVitals.fromJson({
        'type': 'vitals_esp',
        'direction': 'pi_to_app',
        'pulse_present': true,
        'hr_bpm': 78,
        'spo2_pct': 97,
        'temp_c': 36.8,
        'ts_pi': '2026-04-14T12:00:00.000Z',
      });
      expect(v.shouldShowHr, isTrue);
      expect(v.shouldShowSpo2, isTrue);
      expect(v.shouldShowTemp, isTrue);
      expect(v.hrBpmRaw, 78);
      expect(v.spo2PctRaw, 97);
      expect(v.tempCRaw, closeTo(36.8, 0.001));
      expect(v.bpm, 78);
      expect(v.spo2, 97);
      expect(v.temperatureC, closeTo(36.8, 0.001));
      expect(v.timestamp.toUtc().year, 2026);
    });

    test('finger off: no HR/SpO display; temp still from temp_c', () {
      final v = PiVitals.fromJson({
        'pulse_present': false,
        'temp_c': 37.1,
        'hr_bpm': 80,
        'spo2_pct': 99,
      });
      expect(v.shouldShowHr, isFalse);
      expect(v.shouldShowSpo2, isFalse);
      expect(v.shouldShowTemp, isTrue);
      expect(v.condition, 'Wrist not clamped');
    });

    test('legacy heart_rate / spo2 / skin_temp when keys lowercased', () {
      final v = PiVitals.fromJson({
        'Heart_Rate': 65,
        'SPO2': 96,
        'Skin_Temp': 36.2,
      });
      expect(v.bpm, 65);
      expect(v.spo2, 96);
      expect(v.temperatureC, closeTo(36.2, 0.001));
    });

    test('waiting blob: message only (no vitals_esp type)', () {
      final v = PiVitals.fromJson({
        'source': 'pi',
        'message': 'waiting for UART / ESP32',
      });
      expect(v.piMessage, 'waiting for UART / ESP32');
      expect(v.condition, 'Waiting');
      expect(v.shouldShowHr, isFalse);
    });

    test('empty string HR fields parse as null', () {
      final v = PiVitals.fromJson({
        'pulse_present': true,
        'hr_bpm': '',
        'spo2_pct': '',
      });
      expect(v.hrBpmRaw, isNull);
      expect(v.shouldShowHr, isFalse);
    });

    test('pulse_present as 1 / 0 strings', () {
      final on = PiVitals.fromJson({'pulse_present': '1', 'hr_bpm': 70});
      expect(on.pulsePresent, isTrue);
      final off = PiVitals.fromJson({'pulse_present': '0'});
      expect(off.pulsePresent, isFalse);
    });

    test('no pulse_present key still shows legacy heart/spo2 values', () {
      final v = PiVitals.fromJson({
        'heart_rate': 74,
        'spo2': 98,
        'skin_temp': 36.7,
      });
      expect(v.hasPulsePresentFlag, isFalse);
      expect(v.shouldShowHr, isTrue);
      expect(v.shouldShowSpo2, isTrue);
      expect(v.hrBpmRaw, 74);
      expect(v.spo2PctRaw, 98);
    });

    test('Pi condition Finger_on → Wrist clamped', () {
      final v = PiVitals.fromJson({
        'pulse_present': true,
        'condition': 'Finger_on',
        'hr_bpm': 72,
        'spo2_pct': 98,
      });
      expect(v.condition, 'Wrist clamped');
    });

    test('normalizeWristPlacementUi: NO Finger message', () {
      expect(
        PiVitals.normalizeWristPlacementUi('NO Finger — check sensor'),
        'Wrist not clamped — check sensor',
      );
    });
  });
}
