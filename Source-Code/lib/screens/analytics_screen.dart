import 'package:flutter/material.dart';

import '../models/persistence_models.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/safety_status_card.dart';

/// Analytics screen visualizing recorded observations from [DatabaseService]:
/// events by hour, session durations, alert frequency, and daily trends.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const String _disclaimer =
      'Recorded observations only — these charts do not predict accident risk.';

  final DatabaseService _db = DatabaseService();
  bool _isLoading = true;
  List<TripSessionRecord> _sessions = const [];
  List<PersistedDrowsinessEvent> _events = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      _db.getSessions(),
      _db.getDrowsinessEvents(),
    ]);
    if (!mounted) return;
    setState(() {
      _sessions = results[0] as List<TripSessionRecord>;
      _events = results[1] as List<PersistedDrowsinessEvent>;
      _isLoading = false;
    });
  }

  Map<String, int> _eventsByHour() {
    final map = <String, int>{};
    for (final e in _events) {
      final h = e.timestamp.toLocal().hour.toString().padLeft(2, '0');
      final key = '${h}:00';
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _durationMinutesByDate() {
    final map = <String, int>{};
    for (final s in _sessions) {
      final d = s.startedAt.toLocal();
      final key =
          '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
      map[key] = (map[key] ?? 0) + (s.activeSeconds / 60).round();
    }
    return map;
  }

  Map<String, int> _alertsByType() {
    final map = <String, int>{};
    for (final e in _events) {
      map[e.eventType] = (map[e.eventType] ?? 0) + 1;
    }
    return map;
  }

  Map<String, int> _eventsByDate() {
    final map = <String, int>{};
    for (final e in _events) {
      final d = e.timestamp.toLocal();
      final key =
          '${d.month.toString().padLeft(2, '0')}/${d.day.toString().padLeft(2, '0')}';
      map[key] = (map[key] ?? 0) + 1;
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SafetyStatusCard(
            title: 'ANALYTICS & TRENDS',
            value: '${_sessions.length} Sessions • ${_events.length} Events',
            subtitle: _disclaimer,
            icon: Icons.bar_chart_rounded,
            accentColor: safety.info,
          ),
          const SizedBox(height: 16),
          _ChartCard(
            title: 'Detected Events by Hour',
            data: _eventsByHour(),
            barColor: safety.warning,
            unit: 'events',
            emptyMessage: 'No events recorded yet.',
          ),
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Session Duration by Date',
            data: _durationMinutesByDate(),
            barColor: safety.safe,
            unit: 'min',
            emptyMessage: 'No sessions recorded yet.',
          ),
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Alert Frequency by Type',
            data: _alertsByType(),
            barColor: safety.critical,
            unit: 'alerts',
            emptyMessage: 'No alerts recorded yet.',
          ),
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Historical Event Trend',
            data: _eventsByDate(),
            barColor: safety.info,
            unit: 'events',
            emptyMessage: 'No historical trend data yet.',
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.data,
    required this.barColor,
    required this.unit,
    required this.emptyMessage,
  });

  final String title;
  final Map<String, int> data;
  final Color barColor;
  final String unit;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxVal = data.values.fold<int>(0, (a, b) => a > b ? a : b);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (data.isEmpty)
              Text(emptyMessage, style: theme.textTheme.bodySmall)
            else
              ...data.entries.map((entry) {
                final ratio = maxVal == 0 ? 0.0 : entry.value / maxVal;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 72,
                        child: Text(
                          entry.key,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 10,
                            color: barColor,
                            backgroundColor:
                                barColor.withValues(alpha: 0.15),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 64,
                        child: Text(
                          '${entry.value} $unit',
                          textAlign: TextAlign.end,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
