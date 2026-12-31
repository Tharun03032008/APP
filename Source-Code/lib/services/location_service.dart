import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

enum LocationStatus {
  idle,
  fetching,
  ready,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  manual,
  error,
}

/// Manages device GPS access, permission handling, freshness tracking,
/// manual location fallback, and active-monitoring-only location streams.
class LocationService extends ChangeNotifier {
  StreamSubscription<Position>? _positionSub;

  LocationStatus _status = LocationStatus.idle;
  double? _latitude;
  double? _longitude;
  double? _speedKmh;
  DateTime? _lastUpdated;
  String? _manualLabel;
  String? _errorMessage;

  LocationStatus get status => _status;
  double? get latitude => _latitude;
  double? get longitude => _longitude;
  double? get speedKmh => _speedKmh;
  DateTime? get lastUpdated => _lastUpdated;
  String? get manualLabel => _manualLabel;
  String? get errorMessage => _errorMessage;
  bool get hasLocation => _latitude != null && _longitude != null;
  bool get isTracking => _positionSub != null;

  String freshnessLabel({DateTime? now}) {
    if (_status == LocationStatus.manual) {
      return _manualLabel != null ? 'Manual ($_manualLabel)' : 'Manual';
    }
    if (_lastUpdated == null) return 'No fix yet';
    final diff = (now ?? DateTime.now()).difference(_lastUpdated!);
    if (diff.inSeconds < 15) return 'Just now';
    if (diff.inMinutes < 1) return '${diff.inSeconds}s ago';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    return '${diff.inHours}h ago';
  }

  /// Checks GPS service & permissions and fetches a single current position.
  Future<bool> fetchCurrentLocation() async {
    _status = LocationStatus.fetching;
    _errorMessage = null;
    notifyListeners();

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _status = LocationStatus.serviceDisabled;
        _errorMessage = 'Location services (GPS) are disabled.';
        notifyListeners();
        return false;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _status = LocationStatus.permissionDenied;
          _errorMessage = 'Location permission was denied.';
          notifyListeners();
          return false;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _status = LocationStatus.permissionDeniedForever;
        _errorMessage =
            'Location permission is permanently denied. Enable it in settings.';
        notifyListeners();
        return false;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      _applyPosition(pos);
      return true;
    } catch (e) {
      _status = LocationStatus.error;
      _errorMessage = 'Unable to get location: $e';
      notifyListeners();
      return false;
    }
  }

  /// Starts continuous GPS tracking. Should only be called while monitoring is active.
  Future<void> startTracking() async {
    if (_positionSub != null) return;
    final ok = await fetchCurrentLocation();
    if (!ok) return;

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 15,
      ),
    ).listen(
      _applyPosition,
      onError: (Object e) {
        _status = LocationStatus.error;
        _errorMessage = 'GPS stream error: $e';
        notifyListeners();
      },
    );
    notifyListeners();
  }

  /// Stops continuous GPS tracking when monitoring becomes inactive.
  Future<void> stopTracking() async {
    await _positionSub?.cancel();
    _positionSub = null;
    notifyListeners();
  }

  /// Sets a manual fallback location when GPS is unavailable or denied.
  void setManualLocation(
    double latitude,
    double longitude, {
    String? label,
  }) {
    _latitude = latitude;
    _longitude = longitude;
    _speedKmh = null;
    _lastUpdated = DateTime.now();
    _manualLabel = label;
    _status = LocationStatus.manual;
    _errorMessage = null;
    notifyListeners();
  }

  void _applyPosition(Position pos) {
    _latitude = pos.latitude;
    _longitude = pos.longitude;
    _speedKmh = pos.speed >= 0 ? pos.speed * 3.6 : 0.0;
    _lastUpdated = pos.timestamp;
    _manualLabel = null;
    _status = LocationStatus.ready;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _positionSub = null;
    super.dispose();
  }
}
