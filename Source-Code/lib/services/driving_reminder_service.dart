import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Configurable driving-duration reminder and rest-suggestion service.
/// Uses actual session timestamps and persistent preferences.
class DrivingReminderService extends ChangeNotifier {
  static const _intervalMinutesKey = 'driving_reminder_interval_minutes';
  static const _enabledKey = 'driving_reminder_enabled';

  static const String safetyDisclaimer =
      'A reminder or short break does not automatically make continued driving safe. Pull over and rest properly if you feel fatigued.';

  int _intervalMinutes = 120;
  bool _enabled = true;
  DateTime? _lastReminderAt;
  bool _reminderDue = false;

  int get intervalMinutes => _intervalMinutes;
  bool get isEnabled => _enabled;
  DateTime? get lastReminderAt => _lastReminderAt;
  bool get isReminderDue => _reminderDue;

  Future<void> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _intervalMinutes = prefs.getInt(_intervalMinutesKey) ?? 120;
    _enabled = prefs.getBool(_enabledKey) ?? true;
    notifyListeners();
  }

  Future<void> setIntervalMinutes(int minutes) async {
    _intervalMinutes = minutes.clamp(15, 240);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_intervalMinutesKey, _intervalMinutes);
    notifyListeners();
  }

  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_enabledKey, _enabled);
    if (!_enabled) {
      _reminderDue = false;
    }
    notifyListeners();
  }

  /// Checks whether a driving-duration reminder is due based on the actual
  /// session [sessionStartedAt] timestamp (or [lastReminderAt]).
  bool evaluateSession({
    required DateTime? sessionStartedAt,
    DateTime? now,
  }) {
    if (!_enabled || sessionStartedAt == null) {
      _reminderDue = false;
      return false;
    }

    final current = now ?? DateTime.now();
    final reference = _lastReminderAt ?? sessionStartedAt;
    final elapsed = current.difference(reference);

    if (elapsed.inMinutes >= _intervalMinutes) {
      _reminderDue = true;
      _lastReminderAt = current;
      notifyListeners();
      return true;
    }
    return false;
  }

  void dismissReminder() {
    _reminderDue = false;
    notifyListeners();
  }

  void resetSession() {
    _lastReminderAt = null;
    _reminderDue = false;
    notifyListeners();
  }
}
