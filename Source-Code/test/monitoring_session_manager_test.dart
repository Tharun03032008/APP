import 'package:driver_drowsy/services/monitoring_session_manager.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MonitoringSessionManager', () {
    test('tracks start, pause, resume, and stop duration accurately', () {
      final manager = MonitoringSessionManager();
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      manager.start(timestamp: t0);
      expect(manager.isActive, true);
      expect(manager.inactiveReason, isEmpty);

      manager.pause(
        reason: 'User break',
        timestamp: t0.add(const Duration(seconds: 30)),
      );
      expect(manager.isPaused, true);
      expect(manager.inactiveReason, 'User break');
      expect(manager.activeDuration(), const Duration(seconds: 30));

      manager.resume(timestamp: t0.add(const Duration(seconds: 60)));
      manager.stop(timestamp: t0.add(const Duration(seconds: 90)));

      expect(manager.state, MonitoringSessionState.stopped);
      expect(manager.activeDuration(), const Duration(seconds: 60));
    });

    test('records interruptions on app backgrounding and camera failure', () {
      final manager = MonitoringSessionManager();
      final t0 = DateTime(2026, 1, 1, 12, 0, 0);

      manager.start(timestamp: t0);
      manager.handleAppBackgrounded(
        timestamp: t0.add(const Duration(seconds: 10)),
      );
      expect(manager.interruptionCount, 1);
      expect(manager.inactiveReason, contains('background'));

      manager.resume(timestamp: t0.add(const Duration(seconds: 20)));
      manager.recordCameraFailure(
        'Camera disconnected',
        timestamp: t0.add(const Duration(seconds: 25)),
      );
      expect(manager.cameraFailureCount, 1);
      expect(manager.interruptionCount, 2);
    });
  });
}
