import 'package:flutter/material.dart';

/// Application settings and permissions overview screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({
    super.key,
    required this.onReplayOnboarding,
  });

  final VoidCallback onReplayOnboarding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Column(
            children: [
              const ListTile(
                leading: Icon(Icons.videocam_rounded),
                title: Text('Camera Permission'),
                subtitle: Text('Used on-device for eye & yawn detection'),
              ),
              const Divider(height: 1),
              const ListTile(
                leading: Icon(Icons.location_on_rounded),
                title: Text('Location Permission'),
                subtitle: Text('Used for GPS speed & nearby rest stops'),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.replay_rounded),
                title: const Text('Replay Onboarding'),
                subtitle: const Text('Review app introduction & permissions'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: onReplayOnboarding,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
