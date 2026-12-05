/// Mold and grain spoilage severity levels derived from the 0-100 risk score.
enum SpoilageRiskLevel {
  low,
  medium,
  high,
}

/// Domain value object representing computed spoilage risk score (`0-100`),
/// severity tier, and actionable storage guidance.
class SpoilageAssessment {
  const SpoilageAssessment({
    required this.riskScore,
    required this.level,
    required this.badgeLabel,
    required this.advisoryMessage,
    required this.voiceStatusLabel,
  });

  /// Normalized spoilage and mold risk score on a `0` to `100` scale.
  final int riskScore;
  final SpoilageRiskLevel level;
  final String badgeLabel;
  final String advisoryMessage;
  final String voiceStatusLabel;
}
