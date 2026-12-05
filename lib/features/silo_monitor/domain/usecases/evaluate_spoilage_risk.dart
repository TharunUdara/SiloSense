import '../entities/silo_telemetry.dart';
import '../entities/spoilage_assessment.dart';

/// Domain use case evaluating mold and grain spoilage risk on a `0-100` scale
/// from live climate metrics and the configured humidity threshold.
class EvaluateSpoilageRisk {
  const EvaluateSpoilageRisk();

  /// Computes the `0-100` spoilage risk score from humidity, temperature, and
  /// the configured `maxHumidityThreshold`.
  int computeRiskScore(SiloTelemetry silo) {
    final threshold = silo.maxHumidityThreshold.clamp(40.0, 95.0);
    final humidityComponent =
        ((silo.humidity / threshold) * 75.0).clamp(0.0, 88.0);
    final temperatureComponent = (silo.temperature - 20.0).clamp(0.0, 22.0);
    return (humidityComponent + temperatureComponent).round().clamp(0, 100);
  }

  SpoilageAssessment call(SiloTelemetry silo) {
    final int riskScore = computeRiskScore(silo);

    // High Risk: 90 - 100
    if (riskScore >= 90) {
      return SpoilageAssessment(
        riskScore: riskScore,
        level: SpoilageRiskLevel.high,
        badgeLabel: 'HIGH RISK',
        advisoryMessage:
            'High moisture detected ($riskScore% risk): Activate silo ventilation and inspect ${silo.itemName.toLowerCase()} batch immediately.',
        voiceStatusLabel:
            'High Risk at $riskScore percent. Activate silo ventilation immediately.',
      );
    }

    // Medium Risk: 80 - 89
    if (riskScore >= 80) {
      return SpoilageAssessment(
        riskScore: riskScore,
        level: SpoilageRiskLevel.medium,
        badgeLabel: 'MEDIUM RISK',
        advisoryMessage:
            'Elevated moisture or warmth ($riskScore% risk): Run intermittent aeration cycle to prevent condensation.',
        voiceStatusLabel:
            'Medium Risk at $riskScore percent. Run intermittent aeration to prevent condensation.',
      );
    }

    // Low Risk: < 80
    return SpoilageAssessment(
      riskScore: riskScore,
      level: SpoilageRiskLevel.low,
      badgeLabel: 'LOW RISK',
      advisoryMessage:
          'Optimal storage conditions ($riskScore% risk) — Keep silo sealed; ventilation on standby.',
      voiceStatusLabel:
          'Low Risk at $riskScore percent. Optimal storage conditions.',
    );
  }
}
