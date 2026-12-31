import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/safety_status_card.dart';

/// Live drowsiness monitoring screen (camera feed & EAR/MAR HUD).
class MonitoringScreen extends StatelessWidget {
  const MonitoringScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SafetyStatusCard(
          title: 'MONITORING STATUS',
          value: 'Ready to Start',
          subtitle: 'Front camera & on-device fatigue detection',
          icon: Icons.videocam_rounded,
          accentColor: safety.info,
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.4,
          children: [
            MetricTile(
              label: 'EAR (Eyes)',
              value: '0.32',
              icon: Icons.visibility_rounded,
              accentColor: safety.safe,
            ),
            MetricTile(
              label: 'MAR (Mouth)',
              value: '0.18',
              icon: Icons.mood_rounded,
              accentColor: safety.safe,
            ),
            MetricTile(
              label: 'Speed',
              value: '0 km/h',
              icon: Icons.speed_rounded,
              accentColor: safety.info,
            ),
            MetricTile(
              label: 'Trip Time',
              value: '00:00',
              icon: Icons.timer_rounded,
              accentColor: safety.info,
            ),
          ],
        ),
      ],
    );
  }
}
