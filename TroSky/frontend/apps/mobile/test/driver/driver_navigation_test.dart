import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/driver/application/driver_navigation.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;

StopResponse _stop(String id, double lat, double lng) =>
    StopResponse(id: id, name: id, latitude: lat, longitude: lng);

// A straight route north through Accra, about 1.1 km between stops.
final _route = [
  _stop('A', 5.600, -0.190),
  _stop('B', 5.610, -0.190),
  _stop('C', 5.620, -0.190),
  _stop('D', 5.630, -0.190),
];

List<String> _ids(List<StopResponse> s) => [for (final x in s) x.id];

void main() {
  group('stopsAhead', () {
    test('before the trip starts, every stop (origin first)', () {
      expect(_ids(stopsAhead(_route, started: false)), ['A', 'B', 'C', 'D']);
    });

    test('under way without a position: every stop after the origin', () {
      expect(_ids(stopsAhead(_route, started: true)), ['B', 'C', 'D']);
    });

    test('between two stops: from the next one', () {
      final ahead = stopsAhead(
        _route,
        started: true,
        position: (lat: 5.615, lng: -0.1901),
      );
      expect(_ids(ahead), ['C', 'D']);
    });

    test('at a stop: from the one after', () {
      final ahead = stopsAhead(
        _route,
        started: true,
        position: (lat: 5.6201, lng: -0.190),
      );
      expect(_ids(ahead), ['D']);
    });

    test('at the last stop it stays the destination', () {
      final ahead = stopsAhead(
        _route,
        started: true,
        position: (lat: 5.6299, lng: -0.190),
      );
      expect(_ids(ahead), ['D']);
    });

    test('no stops: nothing', () {
      expect(stopsAhead(const [], started: true), isEmpty);
    });
  });

  group('googleMapsDirections', () {
    test('last stop is the destination, the rest waypoints, driving', () {
      final url = googleMapsDirections(_route.sublist(1));
      expect(url.host, 'www.google.com');
      expect(url.path, '/maps/dir/');
      expect(url.queryParameters['api'], '1');
      expect(url.queryParameters['destination'], '5.630000,-0.190000');
      expect(
        url.queryParameters['waypoints'],
        '5.610000,-0.190000|5.620000,-0.190000',
      );
      expect(url.queryParameters['travelmode'], 'driving');
      expect(url.queryParameters['dir_action'], 'navigate');
    });

    test('one stop: no waypoints', () {
      final url = googleMapsDirections([_route.last]);
      expect(url.queryParameters.containsKey('waypoints'), isFalse);
    });

    test('at most 9 waypoints', () {
      final many = [
        for (var i = 0; i < 15; i++) _stop('S$i', 5.6 + i / 100, -0.19),
      ];
      final url = googleMapsDirections(many);
      expect(url.queryParameters['waypoints']!.split('|'), hasLength(9));
      expect(url.queryParameters['destination'], '5.740000,-0.190000');
    });

    test('search fallback names the stop', () {
      final url = googleMapsSearch('Circle');
      expect(url.queryParameters['query'], 'Circle, Ghana');
    });
  });

  testWidgets('the trip screen opens Google Maps with the stops ahead', (
    tester,
  ) async {
    final opened = <Uri>[];
    await openDriverHome(
      tester,
      overrides: [
        externalUrlLauncherProvider.overrideWithValue((url) async {
          opened.add(url);
          return true;
        }),
        // The mock driver's trips aren't in the mock's GET /trips/{id}.
        driverTripStopsProvider.overrideWith((ref, tripId) => Ok(_route)),
        driverLastPositionProvider.overrideWithValue(() async => null),
      ],
    );
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    expect(find.byType(ActiveTripScreen), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('driverNavigate')));
    await tester.tap(find.text('Navigate in Google Maps'));
    await settle(tester);
    expect(opened, hasLength(1));
    final url = opened.single;
    expect(url.host, 'www.google.com');
    // Before the trip starts, the driver heads to the origin first.
    expect(url.path, '/maps/dir/');
    expect(url.queryParameters['waypoints'], startsWith('5.600000'));
  });

  testWidgets('stops that failed to load are asked for again on the tap; '
      'without them it searches the origin', (tester) async {
    final opened = <Uri>[];
    var loads = 0;
    var fail = true;
    await openDriverHome(
      tester,
      overrides: [
        externalUrlLauncherProvider.overrideWithValue((url) async {
          opened.add(url);
          return true;
        }),
        driverTripStopsProvider.overrideWith((ref, tripId) async {
          loads++;
          return fail ? const Err(NetworkFailure()) : Ok(_route);
        }),
      ],
    );
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('driverNavigate')));
    expect(loads, 1);

    await tester.tap(find.text('Navigate in Google Maps'));
    await settle(tester);
    expect(loads, 2);
    expect(opened.single.path, '/maps/search/');

    fail = false;
    await tester.tap(find.text('Navigate in Google Maps'));
    await settle(tester);
    expect(loads, 3);
    expect(opened.last.path, '/maps/dir/');
    expect(opened.last.queryParameters['destination'], '5.630000,-0.190000');
  });

  testWidgets('says so when nothing can open the link', (tester) async {
    await openDriverHome(
      tester,
      overrides: [
        externalUrlLauncherProvider.overrideWithValue((url) async => false),
        driverLastPositionProvider.overrideWithValue(() async => null),
      ],
    );
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('driverNavigate')));
    await tester.tap(find.text('Navigate in Google Maps'));
    await settle(tester);
    expect(
      find.text("Couldn't open Google Maps. Install it or try again."),
      findsOneWidget,
    );
  });
}
