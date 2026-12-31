import 'package:driver_drowsy/services/driving_reminder_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DrivingReminderService', () {
    test('exposes non-automatic-safety disclaimer', () {
      expect(
        DrivingReminderService.safetyDisclaimer.toLowerCase(),
        contains('does not automatically make continued driving safe'),
      );
    });

    test('triggers reminder when elapsed session time reaches interval', () {
      final service = DrivingReminderService();
      final t0 = DateTime(2026, 1, 1, 10, 0, 0);

      expect(
        service.evaluateSession(
          sessionStartedAt: t0,
          now: t0.add(const Duration(minutes: 60)),
        ),
        false,
      );

      expect(
        service.evaluateSession(
          sessionStartedAt: t0,
          now: t0.add(const Duration(minutes: 120)),
        ),
        true,
      );
      expect(service.isReminderDue, true);

      service.dismissReminder();
      expect(service.isReminderDue, false);
    });
  });
}
