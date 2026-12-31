import 'package:flutter/foundation.dart';

import 'drowsiness_classifier_service.dart';

enum MonitoringSessionState { idle, active, paused, stopped }

/// Manages a driving monitoring session's lifecycle (start, pause, resume, stop),
/// active duration, interruptions, camera failures, and detection events.
class MonitoringSessionManager extends ChangeNotifier {
  MonitoringSessionState _state = MonitoringSessionState.idle;
  DateTime? _startedAt;
  DateTime? _endedAt;
  DateTime? _pausedAt;
  Duration _accumulatedActive = Duration.zero;

  int _interruptionCount = 0;
  int _cameraFailureCount = 0;
  String _inactiveReason = 'Monitoring has not been started.';
  final List<DrowsinessClassificationEvent> _detectionEvents = [];

  MonitoringSessionState get state => _state;
  bool get isActive => _state == MonitoringSessionState.active;
  bool get isPaused => _state == MonitoringSessionState.paused;
  DateTime? get startedAt => _startedAt;
  DateTime? get endedAt => _endedAt;
  int get interruptionCount => _interruptionCount;
  int get cameraFailureCount => _cameraFailureCount;
  String get inactiveReason => _inactiveReason;
  List<DrowsinessClassificationEvent> get detectionEvents =>
      List.unmodifiable(_detectionEvents);

  Duration activeDuration({DateTime? now}) {
    if (_startedAt == null) return Duration.zero;
    if (_state == MonitoringSessionState.active) {
      return _accumulatedActive +
          (now ?? DateTime.now()).difference(_startedAt!);
    }
    return _accumulatedActive;
  }

  void start({DateTime? timestamp}) {
    final now = timestamp ?? DateTime.now();
    _state = MonitoringSessionState.active;
    _startedAt = now;
    _endedAt = null;
    _pausedAt = null;
    _accumulatedActive = Duration.zero;
    _interruptionCount = 0;
    _cameraFailureCount = 0;
    _detectionEvents.clear();
    _inactiveReason = '';
    notifyListeners();
  }

  void pause({
    String reason = 'Monitoring paused by user.',
    bool countAsInterruption = false,
    DateTime? timestamp,
  }) {
    if (_state != MonitoringSessionState.active) return;
    final now = timestamp ?? DateTime.now();
    if (_startedAt != null) {
      _accumulatedActive += now.difference(_startedAt!);
    }
    _pausedAt = now;
    _state = MonitoringSessionState.paused;
    _inactiveReason = reason;
    if (countAsInterruption) {
      _interruptionCount += 1;
    }
    notifyListeners();
  }

  void resume({DateTime? timestamp}) {
    if (_state != MonitoringSessionState.paused) return;
    final now = timestamp ?? DateTime.now();
    _startedAt = now;
    _pausedAt = null;
    _state = MonitoringSessionState.active;
    _inactiveReason = '';
    notifyListeners();
  }

  void stop({
    String reason = 'Monitoring session stopped.',
    DateTime? timestamp,
  }) {
    if (_state == MonitoringSessionState.idle ||
        _state == MonitoringSessionState.stopped) {
      return;
    }
    final now = timestamp ?? DateTime.now();
    if (_state == MonitoringSessionState.active && _startedAt != null) {
      _accumulatedActive += now.difference(_startedAt!);
    }
    _endedAt = now;
    _pausedAt = null;
    _state = MonitoringSessionState.stopped;
    _inactiveReason = reason;
    notifyListeners();
  }

  void recordCameraFailure(String detail, {DateTime? timestamp}) {
    _cameraFailureCount += 1;
    pause(
      reason: 'Camera failure: $detail',
      countAsInterruption: true,
      timestamp: timestamp,
    );
    notifyListeners();
  }

  void recordDetectionEvent(DrowsinessClassificationEvent event) {
    _detectionEvents.insert(0, event);
    notifyListeners();
  }

  void handleAppBackgrounded({DateTime? timestamp}) {
    if (_state == MonitoringSessionState.active) {
      pause(
        reason: 'Monitoring paused because the app moved to the background.',
        countAsInterruption: true,
        timestamp: timestamp,
      );
    }
  }
}
