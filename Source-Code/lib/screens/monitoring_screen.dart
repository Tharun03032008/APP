import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/camera_service.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/safety_status_card.dart';

/// Live drowsiness monitoring screen with front-camera preview,
/// lifecycle management, and graceful error/permission handling.
class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen>
    with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _cameraService.initialize();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _cameraService.pause();
    } else if (state == AppLifecycleState.resumed) {
      _cameraService.initialize();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListenableBuilder(
      listenable: _cameraService,
      builder: (context, _) {
        final status = _cameraService.status;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SafetyStatusCard(
              title: 'FRONT CAMERA',
              value: switch (status) {
                CameraStatus.ready => 'Live Preview Active',
                CameraStatus.initializing => 'Initializing...',
                CameraStatus.permissionDenied => 'Permission Denied',
                CameraStatus.unavailable => 'Camera Unavailable',
                CameraStatus.error => 'Camera Error',
                CameraStatus.uninitialized => 'Idle',
              },
              subtitle: _cameraService.errorMessage ??
                  'On-device front camera stream ready for monitoring',
              icon: Icons.videocam_rounded,
              accentColor: switch (status) {
                CameraStatus.ready => safety.safe,
                CameraStatus.initializing ||
                CameraStatus.uninitialized =>
                  safety.info,
                CameraStatus.permissionDenied ||
                CameraStatus.unavailable ||
                CameraStatus.error =>
                  safety.warning,
              },
            ),
            const SizedBox(height: 16),
            _buildPreviewArea(context, safety),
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
                  value: '--',
                  icon: Icons.visibility_rounded,
                  accentColor: safety.info,
                ),
                MetricTile(
                  label: 'MAR (Mouth)',
                  value: '--',
                  icon: Icons.mood_rounded,
                  accentColor: safety.info,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildPreviewArea(BuildContext context, SafetyColors safety) {
    if (_cameraService.isReady) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: CameraPreview(_cameraService.controller!),
        ),
      );
    }

    if (_cameraService.status == CameraStatus.initializing) {
      return const Card(
        child: SizedBox(
          height: 220,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              Icons.videocam_off_rounded,
              size: 48,
              color: safety.warning,
            ),
            const SizedBox(height: 12),
            Text(
              _cameraService.errorMessage ?? 'Camera preview unavailable.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              children: [
                FilledButton.icon(
                  onPressed: _cameraService.initialize,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
                if (!kIsWeb &&
                    _cameraService.status == CameraStatus.permissionDenied)
                  OutlinedButton.icon(
                    onPressed: openAppSettings,
                    icon: const Icon(Icons.settings_rounded),
                    label: const Text('Open Settings'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
