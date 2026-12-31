import 'package:flutter/foundation.dart';

enum RiskEventType {
  prolongedEyeClosure,
  repeatedEyeClosures,
  sustainedYawning,
  combinedFatigue,
}

/// Stored risk-event record with timestamp, type, confidence, session reference,
/// and a transparent explanation of how the score was computed.
class RiskEventRecord {
  const RiskEventRecord({
    required this.timestamp,
    required this.eventType,
    required this.confidence,
    required this.sessionId,
    required this.score,
    required this.explanation,
  });

  final DateTime timestamp;
  final RiskEventType eventType;
  final double confidence;
  final String sessionId;
  final double score;
  final String explanation;
}

/// Configurable heuristic risk-event scoring service.
///
/// Scores are transparent heuristic estimates and are not scientifically
/// validated predictions.
class RiskScoringService extends ChangeNotifier {
  RiskScoringService({
    this.prolongedClosureWeight = 0.45,
    this.repeatedClosureWeight = 0.30,
    this.yawnWeight = 0.25,
    this.prolongedClosureThreshold = const Duration(milliseconds: 1500),
    this.repeatedClosureThreshold = 3,
    this.yawnCountThreshold = 2,
  });

  static const String disclaimer =
      'Heuristic risk estimate — not a scientifically validated prediction.';

  final double prolongedClosureWeight;
  final double repeatedClosureWeight;
  final double yawnWeight;
  final Duration prolongedClosureThreshold;
  final int repeatedClosureThreshold;
  final int yawnCountThreshold;

  final List<RiskEventRecord> _events = [];
  double _currentScore = 0.0;
  String _lastExplanation = 'No fatigue indicators detected.';

  double get currentScore => _currentScore;
  String get lastExplanation => _lastExplanation;
  List<RiskEventRecord> get events => List.unmodifiable(_events);

  /// Computes a normalized heuristic risk score (`0.0`–`1.0`) and logs a
  /// [RiskEventRecord] when any indicator is active.
  RiskEventRecord? scoreEvent({
    required String sessionId,
    required Duration closureDuration,
    required int repeatedClosures,
    required int yawnCount,
    required double confidence,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();

    final prolongedRatio = (closureDuration.inMilliseconds /
            prolongedClosureThreshold.inMilliseconds.clamp(1, 60000))
        .clamp(0.0, 1.0);
    final repeatedRatio =
        (repeatedClosures / repeatedClosureThreshold.clamp(1, 20))
            .clamp(0.0, 1.0);
    final yawnRatio =
        (yawnCount / yawnCountThreshold.clamp(1, 20)).clamp(0.0, 1.0);

    final score = ((prolongedRatio * prolongedClosureWeight) +
            (repeatedRatio * repeatedClosureWeight) +
            (yawnRatio * yawnWeight))
        .clamp(0.0, 1.0);

    final parts = <String>[];
    if (prolongedRatio > 0) {
      parts.add(
        'Prolonged closure (${closureDuration.inMilliseconds}ms, weight ${(prolongedClosureWeight * 100).toInt()}%)',
      );
    }
    if (repeatedRatio > 0) {
      parts.add(
        'Repeated closures ($repeatedClosures/$repeatedClosureThreshold, weight ${(repeatedClosureWeight * 100).toInt()}%)',
      );
    }
    if (yawnRatio > 0) {
      parts.add(
        'Yawning ($yawnCount/$yawnCountThreshold, weight ${(yawnWeight * 100).toInt()}%)',
      );
    }

    _currentScore = score;
    _lastExplanation = parts.isEmpty
        ? 'No fatigue indicators detected.'
        : '${parts.join(' + ')}. $disclaimer';

    if (parts.isEmpty) {
      notifyListeners();
      return null;
    }

    final eventType = parts.length > 1
        ? RiskEventType.combinedFatigue
        : prolongedRatio > 0
            ? RiskEventType.prolongedEyeClosure
            : repeatedRatio > 0
                ? RiskEventType.repeatedEyeClosures
                : RiskEventType.sustainedYawning;

    final record = RiskEventRecord(
      timestamp: now,
      eventType: eventType,
      confidence: confidence.clamp(0.0, 1.0),
      sessionId: sessionId,
      score: score,
      explanation: _lastExplanation,
    );

    _events.insert(0, record);
    notifyListeners();
    return record;
  }

  void clear() {
    _events.clear();
    _currentScore = 0.0;
    _lastExplanation = 'No fatigue indicators detected.';
    notifyListeners();
  }
}
