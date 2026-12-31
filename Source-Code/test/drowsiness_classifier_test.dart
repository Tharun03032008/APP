import 'package:driver_drowsy/services/drowsiness_classifier_service.dart';
import 'package:driver_drowsy/services/drowsiness_detector_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DrowsinessClassifierService', () {
    test('exposes non-medical disclaimer', () {
      expect(
        DrowsinessClassifierService.disclaimer.toLowerCase(),
        contains('not a medical diagnosis'),
      );
    });

    test('filters low-confidence false positives', () {
      final classifier = DrowsinessClassifierService(
        minConfidenceForAlert: 0.35,
        smoothingAlpha: 1.0,
      );

      classifier.evaluate(
        detectorAlertLevel: AlertLevel.warning,
        closureDuration: const Duration(milliseconds: 500),
        isYawning: false,
        yawnCount: 0,
        rawConfidence: 0.15,
      );

      expect(classifier.classification, DrowsinessClassification.alert);
      expect(classifier.events, isEmpty);
    });

    test('escalates to highDrowsiness on critical closure and logs event', () {
      final classifier = DrowsinessClassifierService(smoothingAlpha: 1.0);
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      classifier.evaluate(
        detectorAlertLevel: AlertLevel.critical,
        closureDuration: const Duration(milliseconds: 1600),
        isYawning: false,
        yawnCount: 0,
        rawConfidence: 0.85,
        timestamp: t0,
      );

      expect(
        classifier.classification,
        DrowsinessClassification.highDrowsiness,
      );
      expect(classifier.events.length, 1);
      expect(classifier.events.first.timestamp, t0);
    });
  });
}
