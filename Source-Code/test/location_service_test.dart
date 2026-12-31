import 'package:driver_drowsy/services/location_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocationService', () {
    test('supports manual location fallback and freshness label', () {
      final service = LocationService();
      expect(service.hasLocation, false);
      expect(service.isTracking, false);
      expect(service.freshnessLabel(), 'No fix yet');

      service.setManualLocation(11.0168, 76.9558, label: 'Coimbatore');
      expect(service.hasLocation, true);
      expect(service.status, LocationStatus.manual);
      expect(service.freshnessLabel(), 'Manual (Coimbatore)');
    });
  });
}
