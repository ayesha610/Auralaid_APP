import 'package:auralaid_mobile/services/clinical_ews.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ClinicalEws.heartRatePoints', () {
    test('normal band', () {
      expect(ClinicalEws.heartRatePoints(72), 0);
      expect(ClinicalEws.heartRatePoints(51), 0);
      expect(ClinicalEws.heartRatePoints(90), 0);
    });
    test('elevated / low', () {
      expect(ClinicalEws.heartRatePoints(45), 1);
      expect(ClinicalEws.heartRatePoints(100), 1);
      expect(ClinicalEws.heartRatePoints(40), 1);
    });
    test('tachycardia risk and critical', () {
      expect(ClinicalEws.heartRatePoints(120), 2);
      expect(ClinicalEws.heartRatePoints(131), 2);
      expect(ClinicalEws.heartRatePoints(132), 3);
      expect(ClinicalEws.heartRatePoints(35), 3);
    });
  });

  group('ClinicalEws.spo2Points', () {
    test('bands', () {
      expect(ClinicalEws.spo2Points(98), 0);
      expect(ClinicalEws.spo2Points(95), 1);
      expect(ClinicalEws.spo2Points(92), 2);
      expect(ClinicalEws.spo2Points(91), 3);
    });
  });

  group('ClinicalEws.temperaturePoints', () {
    test('bands', () {
      expect(ClinicalEws.temperaturePoints(37.0), 0);
      expect(ClinicalEws.temperaturePoints(35.5), 1);
      expect(ClinicalEws.temperaturePoints(38.5), 1);
      expect(ClinicalEws.temperaturePoints(39.5), 2);
      expect(ClinicalEws.temperaturePoints(34.0), 3);
    });
  });

  group('ClinicalEws.compute', () {
    test('aggregate optimal', () {
      final r = ClinicalEws.compute(
        heartRateBpm: 72,
        spo2Percent: 98,
        bodyTempC: 37.0,
      );
      expect(r.totalScore, 0);
      expect(r.level, EwsConditionLevel.optimal);
    });
    test('any axis 3 forces critical', () {
      final r = ClinicalEws.compute(
        heartRateBpm: 35,
        spo2Percent: 98,
        bodyTempC: 37.0,
      );
      expect(r.anyAxisCritical, true);
      expect(r.level, EwsConditionLevel.critical);
    });
    test('total 2 is monitoring', () {
      final r = ClinicalEws.compute(
        heartRateBpm: 100,
        spo2Percent: 95,
        bodyTempC: 37.0,
      );
      expect(r.totalScore, 2);
      expect(r.level, EwsConditionLevel.monitoring);
    });
    test('null axes omitted', () {
      final r = ClinicalEws.compute(
        heartRateBpm: null,
        spo2Percent: 98,
        bodyTempC: 37.0,
      );
      expect(r.axesScored, 2);
      expect(r.totalScore, 0);
    });
  });
}
