import 'dart:math';

import 'package:flutter/foundation.dart';

enum AlertLevel { none, warning, critical }

/// Configurable eye-closure detection engine using smoothed Eye Aspect Ratio (EAR)
/// or eye-openness probabilities, distinguishing normal blinks from prolonged closure.
class DrowsinessDetectorService extends ChangeNotifier {
  DrowsinessDetectorService({
    double earThreshold = 0.25,
    Duration warningDuration = const Duration(milliseconds: 1000),
    Duration criticalDuration = const Duration(milliseconds: 1500),
    Duration blinkMaxDuration = const Duration(milliseconds: 400),
    this.smoothingAlpha = 0.35,
  })  : _earThreshold = earThreshold,
        _warningDuration = warningDuration,
        _criticalDuration = criticalDuration,
        _blinkMaxDuration = blinkMaxDuration;

  final double smoothingAlpha;
  final Duration _warningDuration;
  final Duration _blinkMaxDuration;

  double _earThreshold;
  Duration _criticalDuration;

  double? _smoothedEar;
  DateTime? _closureStartTime;
  Duration _closureDuration = Duration.zero;
  int _blinkCount = 0;
  AlertLevel _alertLevel = AlertLevel.none;

  double get earThreshold => _earThreshold;
  Duration get criticalDuration => _criticalDuration;
  double get smoothedEar => _smoothedEar ?? 0.0;
  Duration get closureDuration => _closureDuration;
  int get blinkCount => _blinkCount;
  AlertLevel get alertLevel => _alertLevel;
  bool get isEyesClosed => _closureStartTime != null;

  void setEarThreshold(double value) {
    _earThreshold = value.clamp(0.15, 0.45);
    notifyListeners();
  }

  void setCriticalDuration(Duration value) {
    _criticalDuration = value;
    notifyListeners();
  }

  /// Computes Eye Aspect Ratio (EAR) from 6 ordered eye landmark points:
  /// p0 (left), p1 (top-left), p2 (top-right), p3 (right), p4 (bottom-right), p5 (bottom-left).
  static double computeEar(List<Point<num>> pts) {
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

  /// Feeds a new raw EAR (or averaged eye-openness) sample at [timestamp].
  void processSample(double rawEar, {DateTime? timestamp}) {
    final now = timestamp ?? DateTime.now();

    _smoothedEar = _smoothedEar == null
        ? rawEar
        : (smoothingAlpha * rawEar) + ((1.0 - smoothingAlpha) * _smoothedEar!);

    final closed = _smoothedEar! < _earThreshold;

    if (closed) {
      _closureStartTime ??= now;
      _closureDuration = now.difference(_closureStartTime!);

      if (_closureDuration >= _criticalDuration) {
        _alertLevel = AlertLevel.critical;
      } else if (_closureDuration >= _warningDuration) {
        _alertLevel = AlertLevel.warning;
      }
    } else {
      if (_closureStartTime != null) {
        final duration = now.difference(_closureStartTime!);
        if (duration <= _blinkMaxDuration) {
          _blinkCount += 1;
        }
      }
      _closureStartTime = null;
      _closureDuration = Duration.zero;
      _alertLevel = AlertLevel.none;
    }

    notifyListeners();
  }

  void reset() {
    _smoothedEar = null;
    _closureStartTime = null;
    _closureDuration = Duration.zero;
    _blinkCount = 0;
    _alertLevel = AlertLevel.none;
    notifyListeners();
  }
}
