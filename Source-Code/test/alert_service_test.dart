import 'package:driver_drowsy/services/alert_service.dart';
import 'package:driver_drowsy/services/drowsiness_classifier_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AlertService', () {
    test('prevents duplicate alerts within cooldown window', () async {
      final service = AlertService(
        warningCooldown: const Duration(seconds: 8),
        criticalCooldown: const Duration(seconds: 4),
      );
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      final first = await service.triggerForClassification(
        DrowsinessClassification.mildFatigue,
        timestamp: t0,
      );
      final duplicate = await service.triggerForClassification(
        DrowsinessClassification.mildFatigue,
        timestamp: t0.add(const Duration(seconds: 2)),
      );
      final afterCooldown = await service.triggerForClassification(
        DrowsinessClassification.mildFatigue,
        timestamp: t0.add(const Duration(seconds: 9)),
      );

      expect(first, true);
      expect(duplicate, false);
      expect(afterCooldown, true);
    });

    test('volume and mute controls clamp and update state', () async {
      final service = AlertService();
      await service.setVolume(1.5);
      expect(service.volume, 1.0);

      await service.setMuted(true);
      expect(service.isMuted, true);
    });
  });
}
