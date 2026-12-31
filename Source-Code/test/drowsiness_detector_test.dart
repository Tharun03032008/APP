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

    test('brief speech opening does not count as yawn, sustained opening does', () {
      final detector = DrowsinessDetectorService(
        marThreshold: 0.60,
        smoothingAlpha: 1.0,
        yawnMinDuration: const Duration(milliseconds: 1500),
      );
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      // Brief speech (300ms)
      detector.processSample(0.35, rawMar: 0.75, timestamp: t0);
      detector.processSample(
        0.35,
        rawMar: 0.20,
        timestamp: t0.add(const Duration(milliseconds: 300)),
      );
      expect(detector.yawnCount, 0);
      expect(detector.alertLevel, AlertLevel.none);

      // Sustained yawn (1600ms)
      final t1 = t0.add(const Duration(seconds: 2));
      detector.processSample(0.35, rawMar: 0.75, timestamp: t1);
      detector.processSample(
        0.35,
        rawMar: 0.75,
        timestamp: t1.add(const Duration(milliseconds: 1600)),
      );
      expect(detector.yawnCount, 1);
      expect(detector.isYawning, true);
      expect(detector.alertLevel, AlertLevel.warning);
      expect(detector.fatigueConfidence, greaterThan(0.0));
    });
  });
}
