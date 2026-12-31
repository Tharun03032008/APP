import 'dart:math';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

/// Snapshot of on-device facial landmark and eye-openness detection.
class FaceDetectionResult {
  const FaceDetectionResult({
    this.faceDetected = false,
    this.leftEyeOpenProbability,
    this.rightEyeOpenProbability,
    this.headEulerAngleX,
    this.leftEyeLandmark,
    this.rightEyeLandmark,
    this.mouthLandmark,
    this.confidence = 0.0,
  });

  final bool faceDetected;
  final double? leftEyeOpenProbability;
  final double? rightEyeOpenProbability;
  final double? headEulerAngleX;
  final Point<int>? leftEyeLandmark;
  final Point<int>? rightEyeLandmark;
  final Point<int>? mouthLandmark;
  final double confidence;
}

/// On-device face and facial landmark detector using ML Kit.
/// Throttles incoming camera frames to avoid blocking the UI thread.
class FaceDetectionService extends ChangeNotifier {
  FaceDetectionService({
    this.frameInterval = const Duration(milliseconds: 200),
  });

  final Duration frameInterval;

  FaceDetector? _detector;
  bool _isProcessing = false;
  DateTime _lastProcessed = DateTime.fromMillisecondsSinceEpoch(0);
  FaceDetectionResult _latestResult = const FaceDetectionResult();

  FaceDetectionResult get latestResult => _latestResult;
  bool get isSupported => !kIsWeb;

  void initialize() {
    if (!isSupported || _detector != null) return;
    _detector = FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        enableClassification: true,
        enableTracking: true,
        performanceMode: FaceDetectorMode.fast,
      ),
    );
  }

  /// Processes a [CameraImage] if the throttle interval has elapsed and
  /// no other frame is currently being analyzed.
  Future<void> processCameraImage(
    CameraImage image,
    CameraDescription description,
  ) async {
    if (!isSupported || _detector == null || _isProcessing) return;

    final now = DateTime.now();
    if (now.difference(_lastProcessed) < frameInterval) return;

    _isProcessing = true;
    _lastProcessed = now;

    try {
      final inputImage = _toInputImage(image, description);
      if (inputImage == null) return;

      final faces = await _detector!.processImage(inputImage);
      if (faces.isEmpty) {
        _latestResult = const FaceDetectionResult(
          faceDetected: false,
          confidence: 0.0,
        );
      } else {
        final face = faces.first;
        final leftEye = face.landmarks[FaceLandmarkType.leftEye]?.position;
        final rightEye = face.landmarks[FaceLandmarkType.rightEye]?.position;
        final mouth = face.landmarks[FaceLandmarkType.bottomMouth]?.position;

        final hasEyes = leftEye != null && rightEye != null;
        final hasClassification = face.leftEyeOpenProbability != null &&
            face.rightEyeOpenProbability != null;

        final confidence = hasEyes && hasClassification
            ? 0.95
            : hasEyes
                ? 0.75
                : 0.50;

        _latestResult = FaceDetectionResult(
          faceDetected: true,
          leftEyeOpenProbability: face.leftEyeOpenProbability,
          rightEyeOpenProbability: face.rightEyeOpenProbability,
          headEulerAngleX: face.headEulerAngleX,
          leftEyeLandmark: leftEye,
          rightEyeLandmark: rightEye,
          mouthLandmark: mouth,
          confidence: confidence,
        );
      }
      notifyListeners();
    } catch (_) {
      // Ignore transient frame conversion errors to keep stream smooth.
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _toInputImage(
    CameraImage image,
    CameraDescription description,
  ) {
    final rotation =
        InputImageRotationValue.fromRawValue(description.sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (image.planes.isEmpty) return null;
    final plane = image.planes.first;

    final allBytes = WriteBuffer();
    for (final p in image.planes) {
      allBytes.putUint8List(p.bytes);
    }

    return InputImage.fromBytes(
      bytes: allBytes.done().buffer.asUint8List(),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  @override
  void dispose() {
    _detector?.close();
    _detector = null;
    super.dispose();
  }
}
