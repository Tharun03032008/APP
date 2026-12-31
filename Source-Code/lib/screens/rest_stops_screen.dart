import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/safety_status_card.dart';

/// Rest-stop discovery screen for nearby rest areas, fuel stations, and cafes.
class RestStopsScreen extends StatelessWidget {
  const RestStopsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SafetyStatusCard(
          title: 'REST-STOP DISCOVERY',
          value: 'Location Ready',
          subtitle: 'Enable GPS to discover nearby rest areas and fuel stations',
          icon: Icons.local_parking_rounded,
          accentColor: safety.safe,
        ),
      ],
    );
  }
}
