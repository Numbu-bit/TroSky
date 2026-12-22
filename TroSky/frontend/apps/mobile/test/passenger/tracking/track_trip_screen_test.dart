// Widget tests for P-11. The real WS/polling pipe is replaced by a
// mock TripTrackingService so the test runs offline and deterministic.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/passenger/tracking/data/trip_tracking_service.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';
import '../../helpers/map_gestures.dart';

import 'tracking_helpers.dart';

void main() {
  testWidgets('renders bottom-card elements from fixture', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final telemetry = RecordingTelemetry();
    final service = MockTracking([
      TripTrackingUpdate(
        location: LiveLocationResponse(
          tripId: 't1',
          latitude: 5.60,
          longitude: -0.19,
          recordedAt: DateTime.utc(2026, 11, 17, 8, 0),
          isStale: false,
          liveFarePerSeat: 11.50,
          ridersCount: 7,
          tripStatus: TripStatus.inProgress,
        ),
        source: TripTrackingSource.webSocket,
      ),
    ]);
    await tester.pumpWidget(trackHost(service: service, telemetry: telemetry));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    // Driver row.
    expect(find.text('Kofi Mensah'), findsOneWidget);
    // Three info tiles.
    expect(find.text('Live fare'), findsOneWidget);
    expect(find.text('Riders'), findsOneWidget);
    expect(find.text('Seat'), findsOneWidget);
    expect(find.text('7 / 15'), findsOneWidget);
    expect(find.text('#4'), findsOneWidget);
    // Share + SOS buttons.
    expect(find.text('Share Trip'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    // Analytics event fires on open.
    expect(telemetry.events.any((e) => e.name == 'track_trip_opened'), isTrue);
  });

  Future<TrackWorld> open(
    WidgetTester tester, {
    TrackWorld? world,
    List<TripTrackingUpdate>? updates,
    MockTracking? service,
    TripDetailResponse? trip,
    double textScale = 1,
    Size size = const Size(400, 900),
  }) async {
    setScreenSize(tester, size);
    final w = world ?? TrackWorld();
    await tester.pumpWidget(
      trackHost(
        service: service ?? MockTracking(updates ?? [busAt(5.645, -0.175)]),
        telemetry: RecordingTelemetry(),
        world: w,
        textScale: textScale,
        trip: trip,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    return w;
  }

  testWidgets("the ETA is to the rider's own stop, not the bus's last", (
    tester,
  ) async {
    final world = await open(tester);
    expect(world.etaStops, ['s2']);
    expect(find.text('Arriving in ~12 min'), findsOneWidget);
  });

  testWidgets('waiting down the road: the ETA is to the pickup, then the '
      'drop-off once the ticket is scanned', (tester) async {
    final world = TrackWorld()..booking = trackBooking(from: 'm');
    await open(tester, world: world, updates: [busAt(5.66, -0.17)]);
    expect(world.etaStops, ['m']);
    expect(find.text('At your pickup in ~12 min'), findsOneWidget);

    world.boarded = true;
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(world.etaStops.last, 's2');
    expect(find.text('Arriving in ~12 min'), findsOneWidget);
  });

  testWidgets('opened before the stops had loaded: a rider waiting down the '
      'road still gets the pickup', (tester) async {
    final world = TrackWorld()..booking = trackBooking(from: 'm');
    await open(
      tester,
      world: world,
      updates: [busAt(5.66, -0.17)],
      trip: trackTrip().copyWith(stops: const []),
    );
    await tester.pump();
    expect(world.etaStops, ['m']);
    expect(find.text('At your pickup in ~12 min'), findsOneWidget);
  });

  testWidgets('no answer about the first position is not the bus being quiet', (
    tester,
  ) async {
    final service = MockTracking([]);
    await open(tester, service: service);
    service.fail(
      const NetworkFailure(code: 'NETWORK_ERROR', message: 'no connection'),
    );
    await tester.pump();
    await tester.pump();
    expect(
      find.text("Can't get the bus's location right now. Trying again."),
      findsOneWidget,
    );
    // Answering again, with no position yet.
    service.fail(const NotFoundFailure(code: 'NOT_FOUND', message: ''));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining("Can't get the bus"), findsNothing);
  });

  testWidgets('a trip cancelled while watching says so and stops', (
    tester,
  ) async {
    final world = TrackWorld();
    final service = MockTracking([busAt(5.645, -0.175)]);
    await open(tester, world: world, service: service);
    world.booking = trackBooking(trip: TripStatus.cancelled);
    await tester.pump(const Duration(seconds: 31));
    await tester.pump();
    expect(find.text('Trip cancelled'), findsOneWidget);
    expect(find.text('Share Trip'), findsNothing);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('SOS'), findsOneWidget);
    expect(service.pauseCount, 1);
    final asked = world.etaStops.length;
    await tester.pump(const Duration(minutes: 5));
    expect(world.etaStops, hasLength(asked));
  });

  testWidgets('the rider got off: Trip completed', (tester) async {
    final world = TrackWorld()
      ..booking = trackBooking(status: BookingStatus.completed);
    await open(tester, world: world);
    expect(find.text('Trip completed'), findsOneWidget);
    expect(find.text('Share Trip'), findsNothing);
  });

  testWidgets('says when the position is old, and before the first one', (
    tester,
  ) async {
    final service = MockTracking([]);
    await open(tester, service: service);
    expect(
      find.text('Waiting for the bus to share its location'),
      findsOneWidget,
    );
    service.push(busAt(5.645, -0.175, age: const Duration(minutes: 6)));
    await tester.pump();
    await tester.pump();
    expect(find.text('Bus last seen 6 min ago'), findsOneWidget);
  });

  testWidgets('an app switcher peek keeps the live updates', (tester) async {
    final service = MockTracking([]);
    await open(tester, service: service);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(service.pauseCount, 0);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(service.pauseCount, greaterThan(0));
    expect(service.resumeCount, 1);
  });

  testWidgets('two fingers turn the map; the compass turns it back', (
    tester,
  ) async {
    await open(tester, size: const Size(400, 1600));
    await twistMap(tester, 45);
    expect(mapCamera(tester).rotation, closeTo(45, 3));
    await tester.tap(find.byType(TroskyCompassButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(mapCamera(tester).rotation, 0);
    expect(find.byType(TroskyCompassButton), findsNothing);
  });

  testWidgets('facing north keeps the bus and the stop above the card', (
    tester,
  ) async {
    await open(tester, size: const Size(400, 800));
    // The middle of the space the framing keeps clear, on the map.
    Offset framed() {
      final camera = mapCamera(tester);
      return camera.projectAtZoom(
        camera.screenOffsetToLatLng(
          Offset(
            camera.nonRotatedSize.width / 2,
            camera.nonRotatedSize.height / 2 - 110,
          ),
        ),
      );
    }

    await twistMap(tester, 150);
    final before = framed();
    await tester.tap(find.byType(TroskyCompassButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(mapCamera(tester).rotation, 0);
    expect((framed() - before).distance, lessThan(1));
  });

  testWidgets('fits a small phone at 1.3x text', (tester) async {
    final world = TrackWorld()..booking = trackBooking(from: 'm');
    await open(
      tester,
      world: world,
      updates: [busAt(5.66, -0.17, age: const Duration(minutes: 6))],
      textScale: 1.3,
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a11y: driver call + message buttons expose semantic labels', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final telemetry = RecordingTelemetry();
    final service = MockTracking(const []);
    await tester.pumpWidget(trackHost(service: service, telemetry: telemetry));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.bySemanticsLabel('Call driver'), findsOneWidget);
    expect(find.bySemanticsLabel('Message driver'), findsOneWidget);
  });

  testWidgets('SOS button opens the placeholder sheet with Call 191', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final telemetry = RecordingTelemetry();
    final service = MockTracking(const []);
    await tester.pumpWidget(trackHost(service: service, telemetry: telemetry));
    await tester.pump();
    await tester.tap(find.text('SOS'));
    await tester.pumpAndSettle();
    expect(find.text('Emergency'), findsOneWidget);
    expect(find.text('Call 191'), findsOneWidget);
    expect(
      telemetry.events.any((e) => e.name == 'track_trip_sos_tapped'),
      isTrue,
    );
  });

  test('analytics events contain no PII (schema assertion)', () {
    final events = [
      TelemetryEvent('track_trip_opened'),
      TelemetryEvent('track_trip_ws_connected'),
      TelemetryEvent('track_trip_ws_fallback_to_poll', {'after_seconds': 5}),
      TelemetryEvent('track_trip_recenter_tapped'),
      TelemetryEvent('track_trip_ended', {'outcome': 'completed'}),
      TelemetryEvent('track_trip_rate_tapped'),
      TelemetryEvent('track_trip_share_tapped'),
      TelemetryEvent('track_trip_sos_tapped'),
      TelemetryEvent('track_trip_call_driver_tapped'),
      TelemetryEvent('track_trip_message_driver_tapped'),
    ];
    for (final e in events) {
      expect(e.sanitised, e.params, reason: '${e.name} loses no field');
      // Explicit allowed-key check: nothing that smells like PII.
      for (final k in e.params.keys) {
        expect(
          RegExp(
            r'token|phone|name|email|lat|lng|coord|address',
          ).hasMatch(k.toLowerCase()),
          isFalse,
          reason: '${e.name}.$k',
        );
      }
    }
  });
}
