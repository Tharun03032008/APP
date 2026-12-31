import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/camera_service.dart';
import '../services/face_detection_service.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/safety_status_card.dart';

/// Live drowsiness monitoring screen with front-camera preview,
/// throttled on-device face/landmark detection, and detection confidence HUD.
class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen>
    with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final FaceDetectionService _faceService = FaceDetectionService();
  bool _streamActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _faceService.initialize();
    _initCameraAndStream();
  }

  Future<void> _initCameraAndStream() async {
    await _cameraService.initialize();
    if (!mounted) return;
    if (_cameraService.isReady && _faceService.isSupported && !_streamActive) {
      final controller = _cameraService.controller!;
      _streamActive = true;
      await controller.startImageStream((image) {
        _faceService.processCameraImage(image, controller.description);
      });
    }
  }

  Future<void> _stopStreamAndPause() async {
    if (_streamActive && _cameraService.isReady) {
      try {
        await _cameraService.controller!.stopImageStream();
      } catch (_) {}
      _streamActive = false;
    }
    await _cameraService.pause();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _stopStreamAndPause();
    } else if (state == AppLifecycleState.resumed) {
      _initCameraAndStream();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_streamActive && _cameraService.isReady) {
      _cameraService.controller?.stopImageStream().catchError((_) {});
    }
    _cameraService.dispose();
    _faceService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListenableBuilder(
      listenable: Listenable.merge([_cameraService, _faceService]),
      builder: (context, _) {
        final status = _cameraService.status;
        final face = _faceService.latestResult;
        final confidencePct = (face.confidence * 100).toStringAsFixed(0);
        final leftEyePct = face.leftEyeOpenProbability != null
            ? '${(face.leftEyeOpenProbability! * 100).toStringAsFixed(0)}%'
            : '--';
        final rightEyePct = face.rightEyeOpenProbability != null
            ? '${(face.rightEyeOpenProbability! * 100).toStringAsFixed(0)}%'
            : '--';

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SafetyStatusCard(
              title: 'CAMERA & FACE DETECTION',
              value: switch (status) {
                CameraStatus.ready => face.faceDetected
                    ? 'Face Detected ($confidencePct%)'
                    : _faceService.isSupported
                        ? 'Scanning for Face...'
                        : 'Preview Active (Web)',
                CameraStatus.initializing => 'Initializing...',
                CameraStatus.permissionDenied => 'Permission Denied',
                CameraStatus.unavailable => 'Camera Unavailable',
                CameraStatus.error => 'Camera Error',
                CameraStatus.uninitialized => 'Idle',
              },
              subtitle: _cameraService.errorMessage ??
                  (_faceService.isSupported
                      ? 'On-device ML Kit landmark detection (5 FPS throttled)'
                      : 'On-device ML Kit requires Android; Web shows live preview'),
              icon: Icons.face_retouching_natural_rounded,
              accentColor: switch (status) {
                CameraStatus.ready =>
                  face.faceDetected ? safety.safe : safety.info,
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
                  label: 'Confidence',
                  value: '$confidencePct%',
                  icon: Icons.verified_user_rounded,
                  accentColor: face.faceDetected ? safety.safe : safety.info,
                ),
                MetricTile(
                  label: 'Left Eye Open',
                  value: leftEyePct,
                  icon: Icons.visibility_rounded,
                  accentColor: safety.info,
                ),
                MetricTile(
                  label: 'Right Eye Open',
                  value: rightEyePct,
                  icon: Icons.visibility_rounded,
                  accentColor: safety.info,
                ),
                MetricTile(
                  label: 'Head Pitch',
                  value: face.headEulerAngleX != null
                      ? '${face.headEulerAngleX!.toStringAsFixed(1)}°'
                      : '--',
                  icon: Icons.accessibility_new_rounded,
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
                  onPressed: _initCameraAndStream,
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
