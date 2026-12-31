import 'package:driver_drowsy/services/risk_scoring_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RiskScoringService', () {
    test('exposes non-validated heuristic disclaimer', () {
      expect(
        RiskScoringService.disclaimer.toLowerCase(),
        contains('not a scientifically validated prediction'),
      );
    });

    test('computes transparent score and stores session-referenced event', () {
      final service = RiskScoringService();
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      final record = service.scoreEvent(
        sessionId: 'session-001',
        closureDuration: const Duration(milliseconds: 1500),
        repeatedClosures: 3,
        yawnCount: 2,
        confidence: 0.90,
        timestamp: t0,
      );

      expect(record, isNotNull);
      expect(record!.sessionId, 'session-001');
      expect(record.eventType, RiskEventType.combinedFatigue);
      expect(record.score, closeTo(1.0, 0.001));
      expect(record.explanation, contains('Prolonged closure'));
      expect(record.explanation, contains('Repeated closures'));
      expect(record.explanation, contains('Yawning'));
      expect(service.events.length, 1);
    });
  });
}
