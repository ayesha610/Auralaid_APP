/// Clinical-style early warning scoring from raw vitals (demo / engineering only).
///
/// Inspired by triage models such as NEWS2: fixed thresholds and integer severity
/// points per axis. **Not** validated for clinical decisions — calibrate with
/// qualified professionals before any medical use.

/// Aggregate triage band from summed severity points.
enum EwsConditionLevel {
  optimal,
  monitoring,
  critical,
}

/// Result of [ClinicalEws.compute] with per-axis and aggregate scores.
class EwsScoreResult {
  const EwsScoreResult({
    required this.heartRatePoints,
    required this.spo2Points,
    required this.temperaturePoints,
    required this.totalScore,
    required this.level,
    required this.anyAxisCritical,
    required this.axesScored,
  });

  final int heartRatePoints;
  final int spo2Points;
  final int temperaturePoints;
  final int totalScore;
  final EwsConditionLevel level;
  final bool anyAxisCritical;

  /// How many of HR / SpO₂ / temperature were present (non-null) when scoring.
  final int axesScored;

  String get levelLabel {
    switch (level) {
      case EwsConditionLevel.optimal:
        return 'OPTIMAL';
      case EwsConditionLevel.monitoring:
        return 'MONITORING';
      case EwsConditionLevel.critical:
        return 'CRITICAL';
    }
  }

  String get shortSubtitle {
    if (axesScored == 0) {
      return 'No scored vitals';
    }
    return 'EWS $totalScore · HR $heartRatePoints · SpO₂ $spo2Points · T $temperaturePoints';
  }
}

/// Threshold-based early warning score (offline-friendly).
class ClinicalEws {
  ClinicalEws._();

  /// HR severity (0–3). [bpm] null ⇒ not scored (0 contribution).
  ///
  /// Bands: 51–90 → 0; 41–50 or 91–110 → 1; 111–130 → 2; &lt;40 or &gt;131 → 3.
  /// 40 bpm and 131 bpm fall in the adjacent one-point / two-point bands (spec gap).
  static int heartRatePoints(int? bpm) {
    if (bpm == null) {
      return 0;
    }
    if (bpm < 40) {
      return 3;
    }
    if (bpm <= 50) {
      return 1;
    }
    if (bpm <= 90) {
      return 0;
    }
    if (bpm <= 110) {
      return 1;
    }
    if (bpm <= 130) {
      return 2;
    }
    if (bpm > 131) {
      return 3;
    }
    return 2;
  }

  /// SpO₂ % severity (0–3). [percent] null ⇒ not scored.
  static int spo2Points(int? percent) {
    if (percent == null) {
      return 0;
    }
    if (percent >= 96) {
      return 0;
    }
    if (percent >= 94) {
      return 1;
    }
    if (percent >= 92) {
      return 2;
    }
    return 3;
  }

  /// Body temperature °C severity (0–3). [celsius] null ⇒ not scored.
  static int temperaturePoints(double? celsius) {
    if (celsius == null) {
      return 0;
    }
    if (celsius <= 35.0) {
      return 3;
    }
    if (celsius <= 36.0) {
      return 1;
    }
    if (celsius <= 38.0) {
      return 0;
    }
    if (celsius <= 39.0) {
      return 1;
    }
    return 2;
  }

  /// Computes aggregate EWS from optional vitals. Missing values are omitted
  /// (0 points, not treated as abnormal).
  static EwsScoreResult compute({
    int? heartRateBpm,
    int? spo2Percent,
    double? bodyTempC,
  }) {
    final hr = heartRatePoints(heartRateBpm);
    final ox = spo2Points(spo2Percent);
    final tp = temperaturePoints(bodyTempC);
    final total = hr + ox + tp;
    final anyThree = hr == 3 || ox == 3 || tp == 3;
    final axesScored = [
      heartRateBpm != null,
      spo2Percent != null,
      bodyTempC != null,
    ].where((e) => e).length;

    final EwsConditionLevel level;
    if (anyThree || total >= 5) {
      level = EwsConditionLevel.critical;
    } else if (total >= 2) {
      level = EwsConditionLevel.monitoring;
    } else {
      level = EwsConditionLevel.optimal;
    }

    return EwsScoreResult(
      heartRatePoints: hr,
      spo2Points: ox,
      temperaturePoints: tp,
      totalScore: total,
      level: level,
      anyAxisCritical: anyThree,
      axesScored: axesScored,
    );
  }
}
