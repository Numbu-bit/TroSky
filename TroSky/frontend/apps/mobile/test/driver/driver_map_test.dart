// The driver's maps (decision 90): half the screen, a panel to drag, turned
// with two fingers, and fed by the trip's own GPS.

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/trip_location_reporter.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/ride_request_screen.dart';
import 'package:mobile/driver/presentation/widgets/driver_map.dart';
import 'package:mobile/driver/presentation/widgets/driver_map_panel.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/map_gestures.dart';
import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;

const LatLng _circle = LatLng(5.5717, -0.2107);

DriverMapFix _gps(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(TroskyMobileApp)),
).read(driverMapFixProvider.notifier);

/// How much of the screen under the header the map shows.
double _mapShare(WidgetTester tester) {
  final area = tester.getRect(find.byType(DriverMapPanel));
  final panel = tester.getRect(find.byType(TroskySheetHandle));
  return (panel.top - area.top) / area.height;
}

void main() {
  testWidgets('Home: the map takes half the screen; the panel drags down for '
      'more map and up for more cards', (tester) async {
    await openDriverHome(tester);
    expect(_mapShare(tester), closeTo(0.5, 0.03));

    await tester.drag(find.byType(TroskySheetHandle), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(_mapShare(tester), greaterThan(0.78));
    // The map fills what the panel left free, and Go Online moved with it.
    expect(
      tester.getSize(find.byType(DriverMap)).height,
      greaterThan(tester.getSize(find.byType(DriverMapPanel)).height * 0.78),
    );
    expect(find.text('Go Online').hitTestable(), findsOneWidget);

    await tester.drag(find.byType(TroskySheetHandle), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(_mapShare(tester), lessThan(0.15));
  });

  testWidgets('pulling the panel past its lowest point refreshes', (
    tester,
  ) async {
    await openDriverHome(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(TroskySheetHandle)),
    );
    for (var i = 0; i < 25; i++) {
      await gesture.moveBy(const Offset(0, 25));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(RefreshProgressIndicator), findsNothing);
  });

  testWidgets('two fingers turn the map; the compass turns it back', (
    tester,
  ) async {
    await openDriverHome(tester);
    expect(find.byType(TroskyCompassButton), findsNothing);

    await twistMap(tester, 60);
    expect(mapCamera(tester).rotation, closeTo(60, 3));
    expect(find.byType(TroskyCompassButton), findsOneWidget);

    await tester.tap(find.byType(TroskyCompassButton));
    await tester.pumpAndSettle();
    expect(mapCamera(tester).rotation, 0);
    expect(find.byType(TroskyCompassButton), findsNothing);
  });

  testWidgets('a slip of a few degrees goes back by itself', (tester) async {
    await openDriverHome(tester);
    await twistMap(tester, 5);
    expect(mapCamera(tester).rotation, 0);
  });

  testWidgets('one finger moves the map, not the cards', (tester) async {
    await openDriverHome(tester);
    final before = mapCamera(tester).center;
    final share = _mapShare(tester);
    await tester.drag(find.byType(FlutterMap), const Offset(0, 80));
    await tester.pumpAndSettle();
    expect(mapCamera(tester).center.latitude, greaterThan(before.latitude));
    expect(_mapShare(tester), share);
  });

  testWidgets("the map follows the trip's GPS until it is moved; my-location "
      'follows again', (tester) async {
    await openDriverHome(tester);
    _gps(tester).show(_circle);
    await settle(tester);
    expect(mapCamera(tester).center, _circle);
    expect(mapCamera(tester).zoom, DriverMap.zoom);

    await tester.drag(find.byType(FlutterMap), const Offset(80, 40));
    await tester.pumpAndSettle();
    final dragged = mapCamera(tester).center;
    const next = LatLng(5.58, -0.21);
    _gps(tester).show(next);
    await settle(tester);
    expect(mapCamera(tester).center, dragged);
    final dot = tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers;
    expect(dot.single.point, next);

    await tester.tap(find.byType(TroskyMyLocationButton));
    await tester.pump();
    expect(mapCamera(tester).center, next);
    await settle(tester);
  });

  // The plugin has one GPS stream per app: the map's would take the place
  // of the trip's, which keeps running in the background.
  testWidgets('the map never opens a GPS stream', (tester) async {
    final TestWorld world = await openDriverHome(tester);
    await tester.tap(find.byType(TroskyMyLocationButton));
    await settle(tester);
    expect(world.location.position, isNull);
    expect(world.location.followers, 0);
  });

  testWidgets('the trip has the same map and panel', (tester) async {
    await openDriverHome(tester);
    await goOnline(tester);
    await tester.ensureVisible(find.text('Open'));
    await settle(tester);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveTripScreen), findsOneWidget);
    expect(_mapShare(tester), closeTo(0.5, 0.03));
    await twistMap(tester, -40);
    expect(mapCamera(tester).rotation, closeTo(-40, 3));
  });

  for (final (size, scale) in [
    (const Size(360, 640), 1.0),
    (const Size(360, 640), 1.3),
    (const Size(360, 806), 1.0),
  ]) {
    testWidgets('a request shows Accept and Decline without dragging, $size '
        'at $scale', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openDriverHome(tester, size: size);
      await goOnline(tester, keepRequest: true);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RideRequestScreen), findsOneWidget);
      final screen = tester.getRect(find.byType(RideRequestScreen));
      for (final label in ['Accept', 'Decline']) {
        expect(find.text(label).hitTestable(), findsOneWidget);
        expect(
          tester.getRect(find.text(label)).bottom,
          lessThan(screen.bottom - 16),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('sideways, nothing overflows', (tester) async {
    await openDriverHome(tester, size: const Size(806, 360));
    expect(tester.takeException(), isNull);
  });
}
