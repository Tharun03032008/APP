import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Complete settings module with persistent alert preferences, detection sensitivity,
/// theme selection, reminder settings, permissions, privacy info, and data deletion.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.onReplayOnboarding,
    required this.isDarkMode,
    required this.onToggleTheme,
  });

  final VoidCallback onReplayOnboarding;
  final bool isDarkMode;
  final VoidCallback onToggleTheme;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _mutedKey = 'settings_alerts_muted';
  static const _volumeKey = 'settings_alert_volume';
  static const _vibrationKey = 'settings_vibration_enabled';
  static const _earKey = 'settings_ear_threshold';
  static const _marKey = 'settings_mar_threshold';
  static const _reminderEnabledKey = 'driving_reminder_enabled';
  static const _reminderMinutesKey = 'driving_reminder_interval_minutes';

  bool _muted = false;
  double _volume = 0.85;
  bool _vibration = true;
  double _earThreshold = 0.25;
  double _marThreshold = 0.60;
  bool _reminderEnabled = true;
  int _reminderMinutes = 120;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _muted = prefs.getBool(_mutedKey) ?? false;
      _volume = prefs.getDouble(_volumeKey) ?? 0.85;
      _vibration = prefs.getBool(_vibrationKey) ?? true;
      _earThreshold = prefs.getDouble(_earKey) ?? 0.25;
      _marThreshold = prefs.getDouble(_marKey) ?? 0.60;
      _reminderEnabled = prefs.getBool(_reminderEnabledKey) ?? true;
      _reminderMinutes = prefs.getInt(_reminderMinutesKey) ?? 120;
    });
  }

  Future<void> _saveBool(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  Future<void> _saveDouble(String key, double value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(key, value);
  }

  Future<void> _saveInt(String key, int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(key, value);
  }

  Future<void> _confirmAndDeleteData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete All Stored Data?'),
        content: const Text(
          'This will permanently remove saved driving sessions, drowsiness events, and reset your preferences.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All local data and preferences cleared.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _SectionHeader('Alert Preferences'),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.volume_off_rounded),
                title: const Text('Mute Audio Alerts'),
                value: _muted,
                onChanged: (v) {
                  setState(() => _muted = v);
                  _saveBool(_mutedKey, v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.volume_up_rounded),
                title: Text('Alert Volume (${(_volume * 100).round()}%)'),
                subtitle: Slider(
                  value: _volume,
                  min: 0.0,
                  max: 1.0,
                  onChanged: (v) => setState(() => _volume = v),
                  onChangeEnd: (v) => _saveDouble(_volumeKey, v),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.vibration_rounded),
                title: const Text('Vibration Feedback'),
                value: _vibration,
                onChanged: (v) {
                  setState(() => _vibration = v);
                  _saveBool(_vibrationKey, v);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader('Detection Sensitivity'),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.visibility_rounded),
                title: Text('Eye Closure Threshold (EAR: ${_earThreshold.toStringAsFixed(2)})'),
                subtitle: Slider(
                  value: _earThreshold,
                  min: 0.15,
                  max: 0.45,
                  onChanged: (v) => setState(() => _earThreshold = v),
                  onChangeEnd: (v) => _saveDouble(_earKey, v),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.mood_rounded),
                title: Text('Yawning Threshold (MAR: ${_marThreshold.toStringAsFixed(2)})'),
                subtitle: Slider(
                  value: _marThreshold,
                  min: 0.40,
                  max: 0.90,
                  onChanged: (v) => setState(() => _marThreshold = v),
                  onChangeEnd: (v) => _saveDouble(_marKey, v),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader('Appearance & Reminders'),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: Icon(
                  widget.isDarkMode
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                ),
                title: const Text('Dark Mode (Night Driving)'),
                value: widget.isDarkMode,
                onChanged: (_) => widget.onToggleTheme(),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.alarm_rounded),
                title: const Text('Driving Duration Reminders'),
                value: _reminderEnabled,
                onChanged: (v) {
                  setState(() => _reminderEnabled = v);
                  _saveBool(_reminderEnabledKey, v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.timer_rounded),
                title: const Text('Reminder Interval'),
                trailing: DropdownButton<int>(
                  value: _reminderMinutes,
                  items: const [
                    DropdownMenuItem(value: 60, child: Text('60 min')),
                    DropdownMenuItem(value: 90, child: Text('90 min')),
                    DropdownMenuItem(value: 120, child: Text('120 min')),
                    DropdownMenuItem(value: 180, child: Text('180 min')),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() => _reminderMinutes = v);
                    _saveInt(_reminderMinutesKey, v);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader('Permissions & Privacy'),
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.privacy_tip_rounded),
                title: Text('On-Device Camera Processing'),
                subtitle: Text(
                  'Camera frames are analyzed locally in memory and are never recorded, stored, or uploaded.',
                ),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.public_rounded),
                title: Text('External API Data Sharing'),
                subtitle: Text(
                  'Only your approximate coordinates are sent to the OpenStreetMap Overpass API when you search for nearby rest stops.',
                ),
              ),
              if (!kIsWeb) ...[
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.security_rounded),
                  title: const Text('Manage App Permissions'),
                  subtitle: const Text('Open Android settings for Camera & GPS'),
                  trailing: const Icon(Icons.open_in_new_rounded),
                  onTap: openAppSettings,
                ),
              ],
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.replay_rounded),
                title: const Text('Replay Onboarding'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: widget.onReplayOnboarding,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _SectionHeader('Data Management'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
            title: const Text('Delete All Stored Data'),
            subtitle: const Text('Clear sessions, events, and reset preferences'),
            onTap: _confirmAndDeleteData,
          ),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    );
  }
}
