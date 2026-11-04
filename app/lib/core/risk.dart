/// Multimodal Risk Scoring Engine — R = 0.6 × Tscore + 0.4 × Cspots (proposal §2.1.4 #4).
enum RiskLevel { safe, warning, critical }

/// Temperature normalised to 0..1: ≤37.0 °C → 0, ≥39.5 °C → 1, linear in between.
/// ponytail: linear clinical ramp chosen by us; tune the anchors with a clinician.
double tScore(double celsius) => ((celsius - 37.0) / 2.5).clamp(0.0, 1.0);

class Risk {
  final double score, t, cSpots;
  final RiskLevel level;
  const Risk._(this.score, this.t, this.cSpots, this.level);

  factory Risk.of({required double celsius, required double koplikConfidence}) {
    final t = tScore(celsius), c = koplikConfidence.clamp(0.0, 1.0);
    final r = 0.6 * t + 0.4 * c;
    final level = r > 0.7 ? RiskLevel.critical : (r >= 0.3 ? RiskLevel.warning : RiskLevel.safe);
    return Risk._(r, t, c, level);
  }
}
