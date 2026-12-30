import 'package:flutter_test/flutter_test.dart';
import 'package:mediscanner/services/location_and_pharmacy_service.dart';

void main() {
  group('DeviceLocationService nearby pharmacies & distance', () {
    test('calculateDistanceMeters computes accurate Haversine distance', () {
      // Colombo Fort to Maharagama (~12.4 km)
      final dist = DeviceLocationService.calculateDistanceMeters(
        6.9344,
        79.8428,
        6.8480,
        79.9265,
      );
      expect(dist, greaterThan(12000));
      expect(dist, lessThan(14500));
    });

    test('parseOverpassResponse parses nodes & ways, deduplicates, and sorts nearest first', () {
      const sampleJson = '''
{
  "elements": [
    {
      "type": "node",
      "id": 101,
      "lat": 6.8550,
      "lon": 79.9320,
      "tags": {
        "amenity": "pharmacy",
        "name": "Far Pharmacy",
        "addr:street": "High Level Rd",
        "addr:city": "Maharagama",
        "phone": "0112840000"
      }
    },
    {
      "type": "way",
      "id": 202,
      "center": {"lat": 6.8490, "lon": 79.9270},
      "tags": {
        "amenity": "pharmacy",
        "name": "Rajya Osu Sala",
        "opening_hours": "24/7",
        "addr:suburb": "Maharagama"
      }
    },
    {
      "type": "node",
      "id": 203,
      "lat": 6.8490,
      "lon": 79.9270,
      "tags": {
        "amenity": "pharmacy",
        "name": "Rajya Osu Sala"
      }
    }
  ]
}
''';

      final list = DeviceLocationService.parseOverpassResponse(
        sampleJson,
        userLat: 6.8480,
        userLng: 79.9265,
      );

      expect(list.length, 2); // Deduplicated
      expect(list.first.name, 'Rajya Osu Sala'); // Nearest first
      expect(list.first.is24Hours, isTrue);
      expect(list.first.formattedDistance(), endsWith('m'));
      expect(list.last.name, 'Far Pharmacy');
      expect(list.last.phone, '0112840000');
      expect(list.last.address, 'High Level Rd, Maharagama');
    });
  });
}
