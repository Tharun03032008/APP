import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

import 'drowsiness_classifier_service.dart';

/// Audio and haptic alert service for verified drowsiness events.
/// Supports distinct warning and critical alerts, cooldown/duplicate prevention,
/// volume/mute controls, Android audio lifecycle, and Web audio fallbacks.
class AlertService extends ChangeNotifier {
  AlertService({
    this.warningCooldown = const Duration(seconds: 8),
    this.criticalCooldown = const Duration(seconds: 4),
    double volume = 0.85,
    bool muted = false,
    bool vibrationEnabled = true,
  })  : _volume = volume.clamp(0.0, 1.0),
        _muted = muted,
        _vibrationEnabled = vibrationEnabled;

  final Duration warningCooldown;
  final Duration criticalCooldown;

  AudioPlayer? _player;
  double _volume;
  bool _muted;
  bool _vibrationEnabled;
  bool _audioSupported = true;
  DateTime? _lastWarningAt;
  DateTime? _lastCriticalAt;
  DrowsinessClassification _lastTriggeredLevel = DrowsinessClassification.alert;

  double get volume => _volume;
  bool get isMuted => _muted;
  bool get vibrationEnabled => _vibrationEnabled;
  bool get isAudioSupported => _audioSupported;

  void initialize() {
    if (_player != null) return;
    try {
      _player = AudioPlayer();
      _player!.setReleaseMode(ReleaseMode.stop);
      _player!.setVolume(_muted ? 0.0 : _volume);
    } catch (_) {
      _audioSupported = false;
    }
  }

  Future<void> setVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    if (_player != null && !_muted) {
      try {
        await _player!.setVolume(_volume);
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> setMuted(bool muted) async {
    _muted = muted;
    if (_player != null) {
      try {
        await _player!.setVolume(_muted ? 0.0 : _volume);
        if (_muted) {
          await _player!.stop();
        }
      } catch (_) {}
    }
    notifyListeners();
  }

  void setVibrationEnabled(bool enabled) {
    _vibrationEnabled = enabled;
    notifyListeners();
  }

  /// Triggers an alert if [classification] is elevated and not within cooldown
  /// or a duplicate of the active level. Returns `true` if an alert fired.
  Future<bool> triggerForClassification(
    DrowsinessClassification classification, {
    DateTime? timestamp,
  }) async {
    final now = timestamp ?? DateTime.now();

    if (classification == DrowsinessClassification.alert) {
      _lastTriggeredLevel = DrowsinessClassification.alert;
      return false;
    }

    final isCritical =
        classification == DrowsinessClassification.highDrowsiness;
    final cooldown = isCritical ? criticalCooldown : warningCooldown;
    final lastTime = isCritical ? _lastCriticalAt : _lastWarningAt;

    if (lastTime != null && now.difference(lastTime) < cooldown) {
      return false;
    }

    if (_lastTriggeredLevel == classification &&
        lastTime != null &&
        now.difference(lastTime) < cooldown) {
      return false;
    }

    _lastTriggeredLevel = classification;
    if (isCritical) {
      _lastCriticalAt = now;
    } else {
      _lastWarningAt = now;
    }

    if (!_muted && _audioSupported && _player != null) {
      try {
        await _player!.setVolume(_volume);
        await _player!.play(
          AssetSource(
            isCritical ? 'audio/critical_alert.mp3' : 'audio/warning_alert.mp3',
          ),
        );
      } catch (_) {
        // Unsupported browser audio or missing asset: fail gracefully without crashing.
      }
    }

    if (!kIsWeb && _vibrationEnabled) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator == true) {
          await Vibration.vibrate(duration: isCritical ? 600 : 250);
        }
      } catch (_) {}
    }

    notifyListeners();
    return true;
  }

  Future<void> pause() async {
    try {
      await _player?.stop();
    } catch (_) {}
  }

  @override
  void dispose() {
    _player?.dispose();
    _player = null;
    super.dispose();
  }
}
