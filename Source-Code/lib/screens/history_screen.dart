import 'package:flutter/material.dart';

import '../models/persistence_models.dart';
import '../services/database_service.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';

enum HistoryDateFilter { all, today, last7Days, last30Days }

/// Driving history screen loading sessions and drowsiness events from [DatabaseService],
/// with date filtering, risk-hour summaries, empty states, and session detail views.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final DatabaseService _db = DatabaseService();

  bool _isLoading = true;
  HistoryDateFilter _filter = HistoryDateFilter.all;
  List<TripSessionRecord> _sessions = const [];
  List<PersistedDrowsinessEvent> _events = const [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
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

  List<TripSessionRecord> get _filteredSessions {
    final now = DateTime.now();
    return _sessions.where((s) {
      return switch (_filter) {
        HistoryDateFilter.all => true,
        HistoryDateFilter.today => s.startedAt.year == now.year &&
            s.startedAt.month == now.month &&
            s.startedAt.day == now.day,
        HistoryDateFilter.last7Days =>
          now.difference(s.startedAt).inDays <= 7,
        HistoryDateFilter.last30Days =>
          now.difference(s.startedAt).inDays <= 30,
      };
    }).toList();
  }

  List<PersistedDrowsinessEvent> _eventsForSession(String sessionId) {
    return _events.where((e) => e.sessionId == sessionId).toList();
  }

  String _formatDuration(int totalSeconds) {
    final d = Duration(seconds: totalSeconds);
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${m}m';
    if (m > 0) return '${m}m ${s}s';
    return '${s}s';
  }

  String _formatDate(DateTime dt) {
    final local = dt.toLocal();
    final y = local.year;
    final m = local.month.toString().padLeft(2, '0');
    final d = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  void _showSessionDetail(
    BuildContext context,
    TripSessionRecord session,
    List<PersistedDrowsinessEvent> sessionEvents,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              'Session Details',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text('Started: ${_formatDate(session.startedAt)}'),
            if (session.endedAt != null)
              Text('Ended: ${_formatDate(session.endedAt!)}'),
            Text('Active Duration: ${_formatDuration(session.activeSeconds)}'),
            Text('Interruptions: ${session.interruptionCount}'),
            Text('Camera Failures: ${session.cameraFailureCount}'),
            const Divider(height: 24),
            Text(
              'Detected Events (${sessionEvents.length})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (sessionEvents.isEmpty)
              const Text('No drowsiness events recorded in this session.')
            else
              ...sessionEvents.map(
                (e) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.warning_amber_rounded),
                  title: Text(e.eventType),
                  subtitle: Text(
                    '${_formatDate(e.timestamp)} • Score ${(e.score * 100).toStringAsFixed(0)}%\n${e.explanation}',
                  ),
                  isThreeLine: true,
                ),
              ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;
    final filtered = _filteredSessions;
    final totalSeconds =
        filtered.fold<int>(0, (sum, s) => sum + s.activeSeconds);
    final totalHours = totalSeconds / 3600.0;
    final sessionIds = filtered.map((s) => s.id).toSet();
    final filteredEventsCount =
        _events.where((e) => sessionIds.contains(e.sessionId)).length;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return RefreshIndicator(
      onRefresh: _loadHistory,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 3 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              MetricTile(
                label: 'Sessions',
                value: '${filtered.length}',
                icon: Icons.directions_car_rounded,
                accentColor: safety.info,
              ),
              MetricTile(
                label: 'Driving Hours',
                value: '${totalHours.toStringAsFixed(1)} hrs',
                icon: Icons.timer_rounded,
                accentColor: safety.safe,
              ),
              MetricTile(
                label: 'Alert Events',
                value: '$filteredEventsCount',
                icon: Icons.warning_amber_rounded,
                accentColor:
                    filteredEventsCount > 0 ? safety.warning : safety.safe,
              ),
            ],
          ),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final f in HistoryDateFilter.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(switch (f) {
                        HistoryDateFilter.all => 'All',
                        HistoryDateFilter.today => 'Today',
                        HistoryDateFilter.last7Days => 'Last 7 Days',
                        HistoryDateFilter.last30Days => 'Last 30 Days',
                      }),
                      selected: _filter == f,
                      onSelected: (_) => setState(() => _filter = f),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (filtered.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.history_rounded, size: 48, color: safety.info),
                    const SizedBox(height: 12),
                    const Text(
                      'No driving sessions recorded for this period.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            ...filtered.map((session) {
              final sessionEvents = _eventsForSession(session.id);
              return Card(
                child: ListTile(
                  leading: Icon(
                    Icons.route_rounded,
                    color: sessionEvents.isNotEmpty
                        ? safety.warning
                        : safety.safe,
                  ),
                  title: Text(_formatDate(session.startedAt)),
                  subtitle: Text(
                    'Duration: ${_formatDuration(session.activeSeconds)} • '
                    'Alerts: ${sessionEvents.length}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () =>
                      _showSessionDetail(context, session, sessionEvents),
                ),
              );
            }),
        ],
      ),
    );
  }
}
