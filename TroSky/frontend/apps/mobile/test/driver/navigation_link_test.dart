import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/driver/domain/navigation_link.dart';
import 'package:trosky_api/trosky_api.dart';

StopResponse _stop(String name, double lat) =>
    StopResponse(id: name, name: name, latitude: lat, longitude: -0.2);

void main() {
  // Five stops 0.01° (about 1.1 km) apart, north to south.
  final stops = [for (var i = 0; i < 5; i++) _stop('S$i', 5.70 - i * 0.01)];

  Map<String, String> query(Uri? uri) => uri!.queryParameters;

  test('no stops: no link', () {
    expect(googleMapsDirections(stops: const [], started: true), isNull);
  });

  test('before the trip starts: to the first stop, by car', () {
    final uri = googleMapsDirections(stops: stops, started: false);
    expect(uri!.host, 'www.google.com');
    expect(uri.path, '/maps/dir/');
    expect(query(uri)['destination'], '5.700000,-0.200000');
    expect(query(uri)['travelmode'], 'driving');
    expect(query(uri)['waypoints'], isNull);
  });

  test('under way without a position: straight to the last stop', () {
    final q = query(googleMapsDirections(stops: stops, started: true));
    expect(q['destination'], '5.660000,-0.200000');
    expect(q['waypoints'], isNull);
  });

  test('just after the first stop: through 3 stops to the last', () {
    final q = query(
      googleMapsDirections(
        stops: stops,
        started: true,
        driver: const LatLng(5.6995, -0.2),
      ),
    );
    expect(q['destination'], '5.660000,-0.200000');
    expect(
      q['waypoints'],
      '5.690000,-0.200000|5.680000,-0.200000|5.670000,-0.200000',
    );
  });

  test('at a stop: starts from the one after it', () {
    final q = query(
      googleMapsDirections(
        stops: stops,
        started: true,
        driver: const LatLng(5.6801, -0.2),
      ),
    );
    expect(q['waypoints'], '5.670000,-0.200000');
    expect(q['destination'], '5.660000,-0.200000');
  });

  test('approaching a stop: that stop is still ahead', () {
    // About 390 m before S1, coming from S0.
    final q = query(
      googleMapsDirections(
        stops: stops,
        started: true,
        driver: const LatLng(5.6935, -0.2),
      ),
    );
    expect(q['waypoints']!.split('|').first, '5.690000,-0.200000');
  });

  test('just left a stop: never sent back to it', () {
    // About 390 m past S1, on the road to S2, still nearer S1.
    final q = query(
      googleMapsDirections(
        stops: stops,
        started: true,
        driver: const LatLng(5.6865, -0.2),
      ),
    );
    expect(q['waypoints'], '5.680000,-0.200000|5.670000,-0.200000');
    expect(q['destination'], '5.660000,-0.200000');
  });

  test('at the last stop: still leads there', () {
    final q = query(
      googleMapsDirections(
        stops: stops,
        started: true,
        driver: const LatLng(5.66, -0.2),
      ),
    );
    expect(q['destination'], '5.660000,-0.200000');
    expect(q['waypoints'], isNull);
  });
}
