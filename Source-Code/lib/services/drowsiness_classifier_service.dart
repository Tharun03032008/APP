import 'package:flutter/foundation.dart';

import 'drowsiness_detector_service.dart';

enum DrowsinessClassification { alert, mildFatigue, highDrowsiness }

/// Timestamped drowsiness classification event.
class DrowsinessClassificationEvent {
  const DrowsinessClassificationEvent({
    required this.timestamp,
    required this.classification,
    required this.confidence,
    required this.reason,
  });

  final DateTime timestamp;
  final DrowsinessClassification classification;
  final double confidence;
  final String reason;
}

/// Real-time drowsiness classification service combining eye-closure duration,
/// repeated closures, and yawning indicators with false-positive filtering.
///
/// Output is an estimate only and not a medical diagnosis.
class DrowsinessClassifierService extends ChangeNotifier {
  DrowsinessClassifierService({
    this.repeatedClosureWindow = const Duration(seconds: 60),
    this.repeatedClosureCountThreshold = 3,
    this.yawnCountThreshold = 2,
    this.minConfidenceForAlert = 0.35,
    this.smoothingAlpha = 0.40,
  });

  static const String disclaimer =
      'Estimate only — not a medical diagnosis.';

  final Duration repeatedClosureWindow;
  final int repeatedClosureCountThreshold;
  final int yawnCountThreshold;
  final double minConfidenceForAlert;
  final double smoothingAlpha;

  final List<DateTime> _recentClosureEvents = [];
  final List<DrowsinessClassificationEvent> _events = [];

  DrowsinessClassification _classification = DrowsinessClassification.alert;
  double _smoothedConfidence = 0.0;
  DateTime? _lastUpdated;

  DrowsinessClassification get classification => _classification;
  double get smoothedConfidence => _smoothedConfidence;
  DateTime? get lastUpdated => _lastUpdated;
  List<DrowsinessClassificationEvent> get events =>
      List.unmodifiable(_events);

  /// Evaluates current detector metrics and updates the estimated classification.
  void evaluate({
    required AlertLevel detectorAlertLevel,
    required Duration closureDuration,
    required bool isYawning,
    required int yawnCount,
    required double rawConfidence,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    _lastUpdated = now;

    // Smooth confidence to reduce transient spikes.
    _smoothedConfidence = (smoothingAlpha * rawConfidence) +
        ((1.0 - smoothingAlpha) * _smoothedConfidence);

    // Track repeated closures within the sliding window.
    _recentClosureEvents.removeWhere(
      (t) => now.difference(t) > repeatedClosureWindow,
    );
    if (detectorAlertLevel != AlertLevel.none &&
        closureDuration.inMilliseconds > 0) {
      if (_recentClosureEvents.isEmpty ||
          now.difference(_recentClosureEvents.last) >
              const Duration(seconds: 2)) {
        _recentClosureEvents.add(now);
      }
    }

    final hasRepeatedClosures =
        _recentClosureEvents.length >= repeatedClosureCountThreshold;
    final hasRepeatedYawns = yawnCount >= yawnCountThreshold;

    DrowsinessClassification next = DrowsinessClassification.alert;
    String reason = 'Normal alertness';

    // False-positive guard: require smoothed confidence above threshold
    // unless a critical eye-closure or repeated pattern is observed.
    if (detectorAlertLevel == AlertLevel.critical ||
        (hasRepeatedClosures && _smoothedConfidence >= minConfidenceForAlert)) {
      next = DrowsinessClassification.highDrowsiness;
      reason = detectorAlertLevel == AlertLevel.critical
          ? 'Prolonged eye closure detected'
          : 'Repeated eye closures within ${repeatedClosureWindow.inSeconds}s';
    } else if (_smoothedConfidence >= minConfidenceForAlert &&
        (detectorAlertLevel == AlertLevel.warning ||
            isYawning ||
            hasRepeatedYawns)) {
      next = DrowsinessClassification.mildFatigue;
      reason = isYawning || hasRepeatedYawns
          ? 'Sustained yawning indicator'
          : 'Moderate eye closure duration';
    }

    if (next != _classification && next != DrowsinessClassification.alert) {
      _events.insert(
        0,
        DrowsinessClassificationEvent(
          timestamp: now,
          classification: next,
          confidence: _smoothedConfidence,
          reason: reason,
        ),
      );
    }

    _classification = next;
    notifyListeners();
  }

  void reset() {
    _recentClosureEvents.clear();
    _events.clear();
    _classification = DrowsinessClassification.alert;
    _smoothedConfidence = 0.0;
    _lastUpdated = null;
    notifyListeners();
  }
}
