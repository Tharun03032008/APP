import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Represents a discovered rest stop, fuel station, or parking area.
class RestStop {
  const RestStop({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    this.details,
  });

  final String id;
  final String name;
  final String category;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String? details;
}

/// Discovers nearby fuel stations, parking areas, and rest facilities
/// using the OpenStreetMap Overpass API.
class RestStopService extends ChangeNotifier {
  RestStopService({http.Client? client}) : _client = client ?? http.Client();

  static const _overpassUrl = 'https://overpass-api.de/api/interpreter';

  final http.Client _client;
  List<RestStop> _restStops = const [];
  bool _isLoading = false;
  String? _errorMessage;

  List<RestStop> get restStops => _restStops;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchNearby({
    required double latitude,
    required double longitude,
    int radiusMeters = 10000,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final query = '''
[out:json][timeout:15];
(
  node["amenity"="fuel"](around:$radiusMeters,$latitude,$longitude);
  node["highway"="rest_area"](around:$radiusMeters,$latitude,$longitude);
  node["highway"="services"](around:$radiusMeters,$latitude,$longitude);
  node["amenity"="parking"](around:$radiusMeters,$latitude,$longitude);
);
out body 30;
''';

    try {
      final response = await _client
          .post(
            Uri.parse(_overpassUrl),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: {'data': query},
          )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) {
        _errorMessage =
            'Overpass API error (HTTP ${response.statusCode}). Please try again.';
        _restStops = const [];
      } else {
        _restStops = parseOverpassResponse(
          response.body,
          originLat: latitude,
          originLng: longitude,
        );
      }
    } catch (e) {
      _errorMessage = 'Failed to fetch nearby rest stops: $e';
      _restStops = const [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Parses Overpass JSON into sorted [RestStop] items.
  static List<RestStop> parseOverpassResponse(
    String body, {
    required double originLat,
    required double originLng,
  }) {
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final elements = decoded['elements'] as List<dynamic>? ?? const [];

    final results = <RestStop>[];
    for (final raw in elements) {
      final item = raw as Map<String, dynamic>;
      final lat = (item['lat'] as num?)?.toDouble();
      final lng = (item['lon'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;

      final tags = item['tags'] as Map<String, dynamic>? ?? const {};
      final amenity = tags['amenity'] as String?;
      final highway = tags['highway'] as String?;

      final category = switch (amenity ?? highway) {
        'fuel' => 'Fuel Station',
        'rest_area' => 'Rest Area',
        'services' => 'Service Area',
        'parking' => 'Parking',
        _ => 'Rest Facility',
      };

      final name = (tags['name'] as String?)?.trim().isNotEmpty == true
          ? tags['name'] as String
          : category;

      final detailParts = <String>[
        if (tags['brand'] != null) tags['brand'] as String,
        if (tags['opening_hours'] != null) 'Hours: ${tags['opening_hours']}',
        if (tags['operator'] != null) tags['operator'] as String,
      ];

      final distKm = haversineKm(originLat, originLng, lat, lng);

      results.add(
        RestStop(
          id: '${item['id']}',
          name: name,
          category: category,
          latitude: lat,
          longitude: lng,
          distanceKm: distKm,
          details: detailParts.isEmpty ? null : detailParts.join(' • '),
        ),
      );
    }

    results.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return results;
  }

  static double haversineKm(
    double lat1,
    double lon1,
    double lat2,
    double lon2,
  ) {
    const earthRadiusKm = 6371.0;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);
    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));
    return earthRadiusKm * c;
  }

  static double _degToRad(double deg) => deg * (pi / 180.0);
}
