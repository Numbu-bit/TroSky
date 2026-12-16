@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/passenger/boarding/application/boarding_providers.dart';
import 'package:mobile/passenger/boarding/presentation/board_scan_screen.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:mobile/passenger/trips/application/ticket_providers.dart';
import 'package:trosky_api/trosky_api.dart';

import '../trips/trips_helpers.dart';
import 'boarding_helpers.dart';

/// Scan to board (P-28, derived from the driver's D6 boarding screen) at
/// the design frame, 390 x 844. Copied to `design/P-28/derived/` for the
/// owner to approve. The camera feed is a plain dark frame here.
void main() {
  ValueChanged<String>? scan;
  var refuse = false;

  Widget camera({
    required ValueChanged<String> onCode,
    required ValueChanged<BoardingCameraProblem> onCameraProblem,
  }) {
    scan = onCode;
    if (refuse) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => onCameraProblem(BoardingCameraProblem.refused),
      );
    }
    return const SizedBox.expand();
  }

  Future<String> open(WidgetTester tester) async {
    final world = withHistory()
      ..location.permission = LocationPermissionStatus.granted
      ..location.position = const LatLng(5.6131, -0.2297);
    await openTrips(
      tester,
      world: world,
      size: const Size(390, 844),
      overrides: [
        boardByScanEnabledProvider.overrideWithValue(true),
        boardingScannerProvider.overrideWithValue(camera),
        ticketCacheProvider.overrideWithValue(MemoryTicketCache()),
      ],
    );
    await openBooking(tester, 'Achimota', 'Lapaz');
    await tester.tap(find.text('Scan to board'));
    await tester.pumpAndSettle();
    return tester
        .widget<BoardScanScreen>(find.byType(BoardScanScreen))
        .booking
        .tripId;
  }

  void golden(
    String description,
    String name,
    Future<void> Function(WidgetTester tester, String trip) then,
  ) {
    testWidgets(description, (tester) async {
      debugDisableShadows = false;
      try {
        final trip = await open(tester);
        await then(tester, trip);
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(TroskyMobileApp),
          matchesGoldenFile('goldens/$name.png'),
        );
      } finally {
        debugDisableShadows = true;
        refuse = false;
      }
    });
  }

  golden('scanning', 'board_scan_scanning_390', (tester, trip) async {});

  golden('boarded', 'board_scan_boarded_390', (tester, trip) async {
    scan!(mockBoardingCode(trip, DateTime(2026, 10, 15, 10)));
  });

  golden('another trip', 'board_scan_wrong_trip_390', (tester, trip) async {
    scan!(
      mockBoardingCode(
        '11111111-2222-4333-8444-555555555555',
        DateTime(2026, 10, 15, 10),
      ),
    );
  });

  testWidgets('camera refused', (tester) async {
    refuse = true;
    debugDisableShadows = false;
    try {
      await open(tester);
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(TroskyMobileApp),
        matchesGoldenFile('goldens/board_scan_camera_off_390.png'),
      );
    } finally {
      debugDisableShadows = true;
      refuse = false;
    }
  });
}
