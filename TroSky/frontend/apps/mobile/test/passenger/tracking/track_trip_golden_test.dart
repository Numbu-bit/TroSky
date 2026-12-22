@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/tracking/data/trip_tracking_service.dart';
import 'package:trosky_api/trosky_api.dart';

import '../../helpers/fakes.dart';
import 'tracking_helpers.dart';

/// Live tracking (P-11) at the design frame, 390 x 844, in the states the
/// design doesn't draw (decision 60).
void _goldenTest(
  String description,
  String name, {
  required BookingResponse booking,
  required List<TripTrackingUpdate> updates,
}) {
  testWidgets(description, (tester) async {
    debugDisableShadows = false;
    try {
      setScreenSize(tester, const Size(390, 844));
      await tester.pumpWidget(
        trackHost(
          service: MockTracking(updates),
          telemetry: RecordingTelemetry(),
          world: TrackWorld()..booking = booking,
          disableAnimations: true,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });
}

void main() {
  _goldenTest(
    'On board: minutes to the rider\'s own stop',
    'track_on_board_390',
    booking: trackBooking(),
    updates: [busAt(5.645, -0.175)],
  );

  _goldenTest(
    'Waiting: minutes to the pickup, last position old',
    'track_to_pickup_stale_390',
    booking: trackBooking(from: 'm'),
    updates: [busAt(5.66, -0.17, age: const Duration(minutes: 6))],
  );

  _goldenTest(
    'The trip was cancelled',
    'track_cancelled_390',
    booking: trackBooking(trip: TripStatus.cancelled),
    updates: [busAt(5.645, -0.175)],
  );
}
