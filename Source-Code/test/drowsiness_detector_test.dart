import 'dart:math';

import 'package:driver_drowsy/services/drowsiness_detector_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DrowsinessDetectorService', () {
    test('computeEar returns expected ratio for open eye', () {
      final ear = DrowsinessDetectorService.computeEar([
        const Point(0, 0),
        const Point(1, 2),
        const Point(3, 2),
        const Point(4, 0),
        const Point(3, -2),
        const Point(1, -2),
      ]);
      expect(ear, closeTo(1.0, 0.001));
    });

    test('short blink increments blinkCount without triggering alert', () {
      final detector = DrowsinessDetectorService(
        earThreshold: 0.25,
        smoothingAlpha: 1.0,
      );
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      detector.processSample(0.15, timestamp: t0);
      detector.processSample(
        0.35,
        timestamp: t0.add(const Duration(milliseconds: 200)),
      );

      expect(detector.blinkCount, 1);
      expect(detector.alertLevel, AlertLevel.none);
    });

    test('prolonged eye closure escalates to warning and critical', () {
      final detector = DrowsinessDetectorService(
        earThreshold: 0.25,
        smoothingAlpha: 1.0,
        warningDuration: const Duration(milliseconds: 1000),
        criticalDuration: const Duration(milliseconds: 1500),
      );
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      detector.processSample(0.10, timestamp: t0);
      detector.processSample(
        0.10,
        timestamp: t0.add(const Duration(milliseconds: 1100)),
      );
      expect(detector.alertLevel, AlertLevel.warning);

      detector.processSample(
        0.10,
        timestamp: t0.add(const Duration(milliseconds: 1600)),
      );
      expect(detector.alertLevel, AlertLevel.critical);
    });
  });
}
