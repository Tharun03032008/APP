import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

enum CameraStatus {
  uninitialized,
  initializing,
  ready,
  permissionDenied,
  unavailable,
  error,
}

/// Manages front-camera discovery, permission checks, initialization,
/// and safe disposal across Android and Web.
class CameraService extends ChangeNotifier {
  CameraController? _controller;
  CameraStatus _status = CameraStatus.uninitialized;
  String? _errorMessage;

  CameraController? get controller => _controller;
  CameraStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isReady =>
      _status == CameraStatus.ready &&
      _controller != null &&
      _controller!.value.isInitialized;

  Future<void> initialize() async {
    if (_status == CameraStatus.initializing) return;

    _status = CameraStatus.initializing;
    _errorMessage = null;
    notifyListeners();

    try {
      if (!kIsWeb) {
        final permission = await Permission.camera.request();
        if (!permission.isGranted) {
          _status = CameraStatus.permissionDenied;
          _errorMessage = permission.isPermanentlyDenied
              ? 'Camera permission permanently denied. Please enable it in device settings.'
              : 'Camera permission is required for drowsiness monitoring.';
          notifyListeners();
          return;
        }
      }

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        _status = CameraStatus.unavailable;
        _errorMessage = 'No camera found on this device or browser.';
        notifyListeners();
        return;
      }

      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      await _disposeController();

      final controller = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await controller.initialize();
      _controller = controller;
      _status = CameraStatus.ready;
      notifyListeners();
    } on CameraException catch (e) {
      if (e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt') {
        _status = CameraStatus.permissionDenied;
        _errorMessage = 'Camera access was denied.';
      } else {
        _status = CameraStatus.error;
        _errorMessage = e.description ?? 'Camera error: ${e.code}';
      }
      notifyListeners();
    } catch (e) {
      _status = CameraStatus.unavailable;
      _errorMessage = 'Camera unavailable on this device/browser: $e';
      notifyListeners();
    }
  }

  Future<void> pause() async {
    await _disposeController();
    if (_status == CameraStatus.ready) {
      _status = CameraStatus.uninitialized;
      notifyListeners();
    }
  }

  Future<void> _disposeController() async {
    final old = _controller;
    _controller = null;
    if (old != null) {
      await old.dispose();
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }
}
