import 'dart:math';

import 'package:flutter/foundation.dart';

enum AlertLevel { none, warning, critical }

/// Configurable drowsiness detection engine combining smoothed Eye Aspect Ratio (EAR)
/// and Mouth Aspect Ratio (MAR) to detect prolonged eye closure and sustained yawning.
class DrowsinessDetectorService extends ChangeNotifier {
  DrowsinessDetectorService({
    double earThreshold = 0.25,
    double marThreshold = 0.60,
    Duration warningDuration = const Duration(milliseconds: 1000),
    Duration criticalDuration = const Duration(milliseconds: 1500),
    Duration blinkMaxDuration = const Duration(milliseconds: 400),
    Duration yawnMinDuration = const Duration(milliseconds: 1500),
    this.smoothingAlpha = 0.35,
  })  : _earThreshold = earThreshold,
        _marThreshold = marThreshold,
        _warningDuration = warningDuration,
        _criticalDuration = criticalDuration,
        _blinkMaxDuration = blinkMaxDuration,
        _yawnMinDuration = yawnMinDuration;

  final double smoothingAlpha;
  final Duration _warningDuration;
  final Duration _blinkMaxDuration;
  final Duration _yawnMinDuration;

  double _earThreshold;
  double _marThreshold;
  Duration _criticalDuration;

  double? _smoothedEar;
  double? _smoothedMar;
  DateTime? _closureStartTime;
  DateTime? _yawnStartTime;
  Duration _closureDuration = Duration.zero;
  Duration _yawnDuration = Duration.zero;
  int _blinkCount = 0;
  int _yawnCount = 0;
  bool _yawnCountedForCurrentOpening = false;
  AlertLevel _alertLevel = AlertLevel.none;
  double _fatigueConfidence = 0.0;

  double get earThreshold => _earThreshold;
  double get marThreshold => _marThreshold;
  Duration get criticalDuration => _criticalDuration;
  double get smoothedEar => _smoothedEar ?? 0.0;
  double get smoothedMar => _smoothedMar ?? 0.0;
  Duration get closureDuration => _closureDuration;
  Duration get yawnDuration => _yawnDuration;
  int get blinkCount => _blinkCount;
  int get yawnCount => _yawnCount;
  AlertLevel get alertLevel => _alertLevel;
  double get fatigueConfidence => _fatigueConfidence;
  bool get isEyesClosed => _closureStartTime != null;
  bool get isYawning =>
      _yawnStartTime != null && _yawnDuration >= _yawnMinDuration;

  void setEarThreshold(double value) {
    _earThreshold = value.clamp(0.15, 0.45);
    notifyListeners();
  }

  void setMarThreshold(double value) {
    _marThreshold = value.clamp(0.40, 0.90);
    notifyListeners();
  }

  void setCriticalDuration(Duration value) {
    _criticalDuration = value;
    notifyListeners();
  }

  /// Computes Eye Aspect Ratio (EAR) from 6 ordered eye landmark points.
  static double computeEar(List<Point<num>> pts) => _computeAspectRatio(pts);

  /// Computes Mouth Aspect Ratio (MAR) from 6 ordered mouth landmark points:
  /// p0 (left), p1 (top-left), p2 (top-right), p3 (right), p4 (bottom-right), p5 (bottom-left).
  static double computeMar(List<Point<num>> pts) => _computeAspectRatio(pts);

  static double _computeAspectRatio(List<Point<num>> pts) {
    if (pts.length != 6) return 0.0;
    final vertical1 = _dist(pts[1], pts[5]);
    final vertical2 = _dist(pts[2], pts[4]);
    final horizontal = _dist(pts[0], pts[3]);
    if (horizontal == 0) return 0.0;
    return (vertical1 + vertical2) / (2.0 * horizontal);
  }

  static double _dist(Point<num> a, Point<num> b) {
    final dx = (a.x - b.x).toDouble();
    final dy = (a.y - b.y).toDouble();
    return sqrt(dx * dx + dy * dy);
  }

  /// Feeds raw EAR and optional MAR samples at [timestamp].
  void processSample(
    double rawEar, {
    double? rawMar,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();

    _smoothedEar = _smoothedEar == null
        ? rawEar
        : (smoothingAlpha * rawEar) + ((1.0 - smoothingAlpha) * _smoothedEar!);

    if (rawMar != null) {
      _smoothedMar = _smoothedMar == null
          ? rawMar
          : (smoothingAlpha * rawMar) +
              ((1.0 - smoothingAlpha) * _smoothedMar!);
    }

    // 1. Eye-closure tracking
    final eyesClosed = _smoothedEar! < _earThreshold;
    if (eyesClosed) {
      _closureStartTime ??= now;
      _closureDuration = now.difference(_closureStartTime!);
    } else {
      if (_closureStartTime != null) {
        final duration = now.difference(_closureStartTime!);
        if (duration <= _blinkMaxDuration) {
          _blinkCount += 1;
        }
      }
      _closureStartTime = null;
      _closureDuration = Duration.zero;
    }

    // 2. Sustained yawn tracking (ignores brief speech openings < _yawnMinDuration)
    if (_smoothedMar != null && _smoothedMar! > _marThreshold) {
      _yawnStartTime ??= now;
      _yawnDuration = now.difference(_yawnStartTime!);
      if (_yawnDuration >= _yawnMinDuration && !_yawnCountedForCurrentOpening) {
        _yawnCount += 1;
        _yawnCountedForCurrentOpening = true;
      }
    } else {
      _yawnStartTime = null;
      _yawnDuration = Duration.zero;
      _yawnCountedForCurrentOpening = false;
    }

    // 3. Combined alert level & fatigue confidence
    final eyeScore = (_closureDuration.inMilliseconds /
            _criticalDuration.inMilliseconds.clamp(1, 60000))
        .clamp(0.0, 1.0);
    final yawnScore = (_yawnDuration.inMilliseconds /
            _yawnMinDuration.inMilliseconds.clamp(1, 60000))
        .clamp(0.0, 1.0);

    _fatigueConfidence = (0.65 * eyeScore + 0.35 * yawnScore).clamp(0.0, 1.0);

    if (_closureDuration >= _criticalDuration ||
        (_closureDuration >= _warningDuration && isYawning)) {
      _alertLevel = AlertLevel.critical;
    } else if (_closureDuration >= _warningDuration || isYawning) {
      _alertLevel = AlertLevel.warning;
    } else {
      _alertLevel = AlertLevel.none;
    }

    notifyListeners();
  }

  void reset() {
    _smoothedEar = null;
    _smoothedMar = null;
    _closureStartTime = null;
    _yawnStartTime = null;
    _closureDuration = Duration.zero;
    _yawnDuration = Duration.zero;
    _blinkCount = 0;
    _yawnCount = 0;
    _yawnCountedForCurrentOpening = false;
    _alertLevel = AlertLevel.none;
    _fatigueConfidence = 0.0;
    notifyListeners();
  }
}
