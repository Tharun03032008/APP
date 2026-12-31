import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/alert_service.dart';
import '../services/camera_service.dart';
import '../services/drowsiness_classifier_service.dart';
import '../services/drowsiness_detector_service.dart';
import '../services/face_detection_service.dart';
import '../services/monitoring_session_manager.dart';
import '../theme/app_theme.dart';
import '../widgets/metric_tile.dart';
import '../widgets/safety_status_card.dart';

/// Live drowsiness monitoring screen connecting [CameraService],
/// [FaceDetectionService], [DrowsinessDetectorService], and
/// [DrowsinessClassifierService] with scoped rebuilds.
class MonitoringScreen extends StatefulWidget {
  const MonitoringScreen({super.key});

  @override
  State<MonitoringScreen> createState() => _MonitoringScreenState();
}

class _MonitoringScreenState extends State<MonitoringScreen>
    with WidgetsBindingObserver {
  final CameraService _cameraService = CameraService();
  final FaceDetectionService _faceService = FaceDetectionService();
  final DrowsinessDetectorService _detectorService = DrowsinessDetectorService();
  final DrowsinessClassifierService _classifierService =
      DrowsinessClassifierService();
  final AlertService _alertService = AlertService();
  final MonitoringSessionManager _sessionManager = MonitoringSessionManager();

  final ValueNotifier<Duration> _monitoringDuration =
      ValueNotifier<Duration>(Duration.zero);

  Timer? _durationTimer;
  DateTime? _sessionStart;
  bool _streamActive = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _faceService.initialize();
    _alertService.initialize();
    _faceService.addListener(_onFaceResult);
    _initCameraAndStream();
  }

  void _onFaceResult() {
    final result = _faceService.latestResult;
    if (!result.faceDetected) return;

    final left = result.leftEyeOpenProbability;
    final right = result.rightEyeOpenProbability;
    if (left == null || right == null) return;

    final avgEyeOpen = (left + right) / 2.0;
    _detectorService.processSample(avgEyeOpen);
    _classifierService.evaluate(
      detectorAlertLevel: _detectorService.alertLevel,
      closureDuration: _detectorService.closureDuration,
      isYawning: _detectorService.isYawning,
      yawnCount: _detectorService.yawnCount,
      rawConfidence: _detectorService.fatigueConfidence,
    );
    _alertService.triggerForClassification(_classifierService.classification);
  }

  void _startDurationTimer() {
    _sessionStart ??= DateTime.now();
    _durationTimer?.cancel();
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_sessionStart != null) {
        _monitoringDuration.value = DateTime.now().difference(_sessionStart!);
      }
    });
  }

  void _stopDurationTimer() {
    _durationTimer?.cancel();
    _durationTimer = null;
  }

  Future<void> _initCameraAndStream() async {
    await _cameraService.initialize();
    if (!mounted) return;
    if (_cameraService.isReady) {
      _sessionManager.start();
      _startDurationTimer();
      if (_faceService.isSupported && !_streamActive) {
        final controller = _cameraService.controller!;
        _streamActive = true;
        await controller.startImageStream((image) {
          _faceService.processCameraImage(image, controller.description);
        });
      }
    } else if (_cameraService.errorMessage != null) {
      _sessionManager.recordCameraFailure(_cameraService.errorMessage!);
    }
  }

  Future<void> _stopStreamAndPause() async {
    _sessionManager.handleAppBackgrounded();
    _stopDurationTimer();
    await _alertService.pause();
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
    _faceService.removeListener(_onFaceResult);
    _stopDurationTimer();
    _monitoringDuration.dispose();
    if (_streamActive && _cameraService.isReady) {
      _cameraService.controller?.stopImageStream().catchError((_) {});
    }
    _cameraService.dispose();
    _faceService.dispose();
    _detectorService.dispose();
    _classifierService.dispose();
    _alertService.dispose();
    _sessionManager.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final hours = d.inHours.toString().padLeft(2, '0');
    final minutes = (d.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$hours:$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final safety = Theme.of(context).extension<SafetyColors>()!;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Scoped rebuild for alert & face status
        ListenableBuilder(
          listenable: Listenable.merge(
            [_cameraService, _faceService, _classifierService, _sessionManager],
          ),
          builder: (context, _) {
            final classification = _classifierService.classification;
            final alertLabel = switch (classification) {
              DrowsinessClassification.alert => 'Alert',
              DrowsinessClassification.mildFatigue => 'Mild Fatigue',
              DrowsinessClassification.highDrowsiness => 'High Drowsiness',
            };
            final alertColor = switch (classification) {
              DrowsinessClassification.alert => safety.safe,
              DrowsinessClassification.mildFatigue => safety.warning,
              DrowsinessClassification.highDrowsiness => safety.critical,
            };
            final subtitle = _sessionManager.isActive
                ? DrowsinessClassifierService.disclaimer
                : _sessionManager.inactiveReason;

            return Column(
              children: [
                SafetyStatusCard(
                  title: 'ALERT LEVEL',
                  value: _sessionManager.isActive ? alertLabel : 'Inactive',
                  subtitle: subtitle,
                  icon: Icons.shield_rounded,
                  accentColor:
                      _sessionManager.isActive ? alertColor : safety.info,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  children: [
                    if (!_sessionManager.isActive)
                      FilledButton.icon(
                        onPressed: _sessionManager.isPaused
                            ? _sessionManager.resume
                            : _sessionManager.start,
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text(_sessionManager.isPaused ? 'Resume' : 'Start'),
                      ),
                    if (_sessionManager.isActive)
                      OutlinedButton.icon(
                        onPressed: _sessionManager.pause,
                        icon: const Icon(Icons.pause_rounded),
                        label: const Text('Pause'),
                      ),
                    if (_sessionManager.isActive || _sessionManager.isPaused)
                      OutlinedButton.icon(
                        onPressed: _sessionManager.stop,
                        icon: const Icon(Icons.stop_rounded),
                        label: const Text('Stop'),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        // Scoped rebuild for camera preview only
        ListenableBuilder(
          listenable: _cameraService,
          builder: (context, _) => _buildPreviewArea(context, safety),
        ),
        const SizedBox(height: 16),
        // Scoped rebuild for detection metrics
        ListenableBuilder(
          listenable: Listenable.merge([_faceService, _detectorService]),
          builder: (context, _) {
            final face = _faceService.latestResult;
            final eyeStatus = !face.faceDetected
                ? '--'
                : _detectorService.isEyesClosed
                    ? 'Closed'
                    : 'Open';
            final yawnStatus = !face.faceDetected
                ? '--'
                : _detectorService.isYawning
                    ? 'Yawning'
                    : 'Normal';

            return GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width >= 600 ? 4 : 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                MetricTile(
                  label: 'Face Status',
                  value: face.faceDetected ? 'Detected' : 'Scanning',
                  icon: Icons.face_rounded,
                  accentColor: face.faceDetected ? safety.safe : safety.info,
                ),
                MetricTile(
                  label: 'Eye Status',
                  value: eyeStatus,
                  icon: Icons.visibility_rounded,
                  accentColor:
                      _detectorService.isEyesClosed ? safety.warning : safety.safe,
                ),
                MetricTile(
                  label: 'Yawning',
                  value: yawnStatus,
                  icon: Icons.mood_rounded,
                  accentColor:
                      _detectorService.isYawning ? safety.warning : safety.safe,
                ),
                ValueListenableBuilder<Duration>(
                  valueListenable: _monitoringDuration,
                  builder: (context, duration, _) => MetricTile(
                    label: 'Duration',
                    value: _formatDuration(duration),
                    icon: Icons.timer_rounded,
                    accentColor: safety.info,
                  ),
                ),
              ],
            );
          },
        ),
      ],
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
