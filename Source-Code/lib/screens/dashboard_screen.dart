import 'package:flutter/material.dart';

import '../providers/app_state_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/safety_status_card.dart';

/// Main DriverDrowsy dashboard connected to [AppStateProvider] for real
/// monitoring status, camera availability, session duration, and stored data.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.appState,
    required this.onNavigateToTab,
  });

  final AppStateProvider appState;
  final ValueChanged<int> onNavigateToTab;

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;
    final theme = Theme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final isMonitoring = appState.isMonitoring;
        final cameraAvailable = appState.cameraAvailable;
        final cameraLabel = switch (cameraAvailable) {
          null => 'Checking...',
          true => 'Available',
          false => 'Unavailable',
        };
        final cameraColor = switch (cameraAvailable) {
          null => safety.info,
          true => safety.safe,
          false => safety.warning,
        };

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SafetyStatusCard(
              title: 'MONITORING STATUS',
              value: isMonitoring ? 'Active' : 'Idle',
              subtitle: isMonitoring
                  ? 'Real-time drowsiness monitoring in progress'
                  : 'Tap to start or open Monitoring',
              icon: isMonitoring
                  ? Icons.shield_rounded
                  : Icons.shield_outlined,
              accentColor: isMonitoring ? safety.safe : safety.info,
              onTap: () => onNavigateToTab(1),
            ),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: isWide ? 3 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: isWide ? 1.8 : 1.4,
              children: [
                MetricTile(
                  label: 'Camera',
                  value: cameraLabel,
                  icon: Icons.videocam_rounded,
                  accentColor: cameraColor,
                ),
                MetricTile(
                  label: 'Session Duration',
                  value: _formatDuration(appState.currentSessionDuration),
                  icon: Icons.timer_rounded,
                  accentColor: isMonitoring ? safety.safe : safety.info,
                ),
                MetricTile(
                  label: 'Driving Hours',
                  value: '${appState.totalDrivingHours.toStringAsFixed(1)} hrs',
                  icon: Icons.directions_car_rounded,
                  accentColor: safety.info,
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              'Quick Navigation',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                FilledButton.icon(
                  onPressed: () => onNavigateToTab(1),
                  icon: const Icon(Icons.videocam_rounded),
                  label: const Text('Monitoring'),
                ),
                OutlinedButton.icon(
                  onPressed: () => onNavigateToTab(2),
                  icon: const Icon(Icons.local_parking_rounded),
                  label: const Text('Rest Stops'),
                ),
                OutlinedButton.icon(
                  onPressed: () => onNavigateToTab(3),
                  icon: const Icon(Icons.history_rounded),
                  label: const Text('Driving History'),
                ),
                OutlinedButton.icon(
                  onPressed: () => onNavigateToTab(4),
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Settings'),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Recent Drowsiness Events',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            if (appState.recentEvents.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline_rounded,
                          color: safety.safe),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text('No drowsiness events recorded.'),
                      ),
                    ],
                  ),
                ),
              )
            else
              ...appState.recentEvents.take(5).map(
                    (event) => Card(
                      child: ListTile(
                        leading: Icon(
                          Icons.warning_amber_rounded,
                          color: event.severity == 'critical'
                              ? safety.critical
                              : safety.warning,
                        ),
                        title: Text(event.description),
                        subtitle: Text(event.timestamp.toLocal().toString()),
                      ),
                    ),
                  ),
          ],
        );
      },
    );
  }
}
