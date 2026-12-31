import 'dart:async';
import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Represents a stored drowsiness event.
class DrowsinessEventRecord {
  const DrowsinessEventRecord({
    required this.timestamp,
    required this.severity,
    required this.description,
  });

  final DateTime timestamp;
  final String severity;
  final String description;

  factory DrowsinessEventRecord.fromJson(Map<String, dynamic> json) {
    return DrowsinessEventRecord(
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      severity: json['severity'] as String? ?? 'warning',
      description: json['description'] as String? ?? 'Fatigue detected',
    );
  }
}

/// Application state backing the DriverDrowsy dashboard and monitoring status.
/// All values come from real device/camera checks or persisted [SharedPreferences].
class AppStateProvider extends ChangeNotifier {
  static const _drivingMinutesKey = 'total_driving_minutes';
  static const _eventsKey = 'recent_drowsiness_events';

  bool _isMonitoring = false;
  DateTime? _sessionStartTime;
  Timer? _sessionTimer;

  bool? _cameraAvailable;
  int _totalDrivingMinutes = 0;
  List<DrowsinessEventRecord> _recentEvents = const [];

  bool get isMonitoring => _isMonitoring;
  bool? get cameraAvailable => _cameraAvailable;
  double get totalDrivingHours => _totalDrivingMinutes / 60.0;
  List<DrowsinessEventRecord> get recentEvents => _recentEvents;

  Duration get currentSessionDuration {
    if (!_isMonitoring || _sessionStartTime == null) {
      return Duration.zero;
    }
    return DateTime.now().difference(_sessionStartTime!);
  }

  /// Loads persisted driving hours, recent events, and checks camera availability.
  Future<void> initialize() async {
    await Future.wait([
      _loadStoredData(),
      checkCameraAvailability(),
    ]);
  }

  Future<void> _loadStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    _totalDrivingMinutes = prefs.getInt(_drivingMinutesKey) ?? 0;

    final rawEvents = prefs.getStringList(_eventsKey) ?? const [];
    _recentEvents = rawEvents
        .map((e) {
          try {
            return DrowsinessEventRecord.fromJson(
              jsonDecode(e) as Map<String, dynamic>,
            );
          } catch (_) {
            return null;
          }
        })
        .whereType<DrowsinessEventRecord>()
        .toList();

    notifyListeners();
  }

  Future<void> checkCameraAvailability() async {
    try {
      final cameras = await availableCameras();
      _cameraAvailable = cameras.isNotEmpty;
    } catch (_) {
      _cameraAvailable = false;
    }
    notifyListeners();
  }

  void toggleMonitoring() {
    if (_isMonitoring) {
      _stopMonitoring();
    } else {
      _startMonitoring();
    }
  }

  void _startMonitoring() {
    _isMonitoring = true;
    _sessionStartTime = DateTime.now();
    _sessionTimer?.cancel();
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      notifyListeners();
    });
    notifyListeners();
  }

  Future<void> _stopMonitoring() async {
    final elapsedMinutes = currentSessionDuration.inMinutes;
    _isMonitoring = false;
    _sessionStartTime = null;
    _sessionTimer?.cancel();
    _sessionTimer = null;

    if (elapsedMinutes > 0) {
      _totalDrivingMinutes += elapsedMinutes;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_drivingMinutesKey, _totalDrivingMinutes);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    super.dispose();
  }
}
