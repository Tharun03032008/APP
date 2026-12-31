import 'package:driver_drowsy/services/rest_stop_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RestStopService', () {
    test('parses Overpass JSON and sorts by distance', () {
      const sampleJson = '''
{
  "elements": [
    {
      "id": 1,
      "lat": 11.0500,
      "lon": 76.9800,
      "tags": {"amenity": "fuel", "name": "Highway Fuel", "brand": "IOCL"}
    },
    {
      "id": 2,
      "lat": 11.0200,
      "lon": 76.9560,
      "tags": {"highway": "rest_area", "name": "North Rest Area"}
    }
  ]
}
''';

      final stops = RestStopService.parseOverpassResponse(
        sampleJson,
        originLat: 11.0168,
        originLng: 76.9558,
      );

      expect(stops.length, 2);
      expect(stops.first.name, 'North Rest Area');
      expect(stops.first.category, 'Rest Area');
      expect(stops.last.name, 'Highway Fuel');
      expect(stops.last.details, 'IOCL');
      expect(stops.first.distanceKm, lessThan(stops.last.distanceKm));
    });
  });
}
