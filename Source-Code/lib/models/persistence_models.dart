/// Persistent data models for DriverDrowsy.
/// Camera frames are intentionally excluded from persistent storage.

class TripSessionRecord {
  const TripSessionRecord({
    required this.id,
    required this.startedAt,
    this.endedAt,
    required this.activeSeconds,
    required this.interruptionCount,
    required this.cameraFailureCount,
  });

  final String id;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int activeSeconds;
  final int interruptionCount;
  final int cameraFailureCount;

  Map<String, dynamic> toMap() => {
        'id': id,
        'started_at': startedAt.toIso8601String(),
        'ended_at': endedAt?.toIso8601String(),
        'active_seconds': activeSeconds,
        'interruption_count': interruptionCount,
        'camera_failure_count': cameraFailureCount,
      };

  factory TripSessionRecord.fromMap(Map<String, dynamic> map) {
    return TripSessionRecord(
      id: map['id'] as String,
      startedAt: DateTime.parse(map['started_at'] as String),
      endedAt: map['ended_at'] != null
          ? DateTime.parse(map['ended_at'] as String)
          : null,
      activeSeconds: (map['active_seconds'] as num?)?.toInt() ?? 0,
      interruptionCount: (map['interruption_count'] as num?)?.toInt() ?? 0,
      cameraFailureCount: (map['camera_failure_count'] as num?)?.toInt() ?? 0,
    );
  }
}

class PersistedDrowsinessEvent {
  const PersistedDrowsinessEvent({
    required this.id,
    required this.sessionId,
    required this.timestamp,
    required this.eventType,
    required this.confidence,
    required this.score,
    required this.explanation,
  });

  final String id;
  final String sessionId;
  final DateTime timestamp;
  final String eventType;
  final double confidence;
  final double score;
  final String explanation;

  Map<String, dynamic> toMap() => {
        'id': id,
        'session_id': sessionId,
        'timestamp': timestamp.toIso8601String(),
        'event_type': eventType,
        'confidence': confidence,
        'score': score,
        'explanation': explanation,
      };

  factory PersistedDrowsinessEvent.fromMap(Map<String, dynamic> map) {
    return PersistedDrowsinessEvent(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      timestamp: DateTime.parse(map['timestamp'] as String),
      eventType: map['event_type'] as String,
      confidence: (map['confidence'] as num?)?.toDouble() ?? 0.0,
      score: (map['score'] as num?)?.toDouble() ?? 0.0,
      explanation: map['explanation'] as String? ?? '',
    );
  }
}

class RestReminderRecord {
  const RestReminderRecord({
    required this.id,
    required this.sessionId,
    required this.triggeredAt,
    required this.intervalMinutes,
    required this.dismissed,
  });

  final String id;
  final String sessionId;
  final DateTime triggeredAt;
  final int intervalMinutes;
  final bool dismissed;

  Map<String, dynamic> toMap() => {
        'id': id,
        'session_id': sessionId,
        'triggered_at': triggeredAt.toIso8601String(),
        'interval_minutes': intervalMinutes,
        'dismissed': dismissed ? 1 : 0,
      };

  factory RestReminderRecord.fromMap(Map<String, dynamic> map) {
    return RestReminderRecord(
      id: map['id'] as String,
      sessionId: map['session_id'] as String,
      triggeredAt: DateTime.parse(map['triggered_at'] as String),
      intervalMinutes: (map['interval_minutes'] as num?)?.toInt() ?? 120,
      dismissed: ((map['dismissed'] as num?)?.toInt() ?? 0) == 1,
    );
  }
}
