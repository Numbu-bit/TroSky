// Boarding by scanning the driver's QR (decision 34), against the mock
// backend, with a fake camera that "reads" whatever code the test sets.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/passenger/boarding/application/boarding_providers.dart';
import 'package:mobile/passenger/boarding/presentation/board_scan_screen.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:mobile/passenger/trips/presentation/booking_details_screen.dart';
import 'package:trosky_api/trosky_api.dart';

import '../../helpers/fakes.dart';
import '../trips/trips_helpers.dart';

/// The fake camera: a button that "scans" [scanned].
class _Camera {
  String scanned = '';
  bool refuse = false;

  Widget build({
    required ValueChanged<String> onCode,
    required VoidCallback onCameraRefused,
  }) {
    if (refuse) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onCameraRefused());
    }
    return Center(
      child: TextButton(
        onPressed: () => onCode(scanned),
        child: const Text('fake scan'),
      ),
    );
  }
}

class _Tel implements TelemetryService {
  final names = <String>[];

  @override
  void emit(TelemetryEvent event) => names.add(event.name);
}

void main() {
  late _Tel tel;
  late _Camera camera;
  late TestWorld world;

  setUp(() {
    camera = _Camera();
    tel = _Tel();
    world = withHistory()
      ..location.permission = LocationPermissionStatus.granted
      ..location.position = const LatLng(5.6698, -0.1660);
  });

  List<Object> overrides({bool enabled = true}) => [
    boardByScanEnabledProvider.overrideWithValue(enabled),
    boardingScannerProvider.overrideWithValue(camera.build),
    telemetryProvider.overrideWithValue(tel),
  ];

  /// Booking details of the paid trip ahead (TS-8KQ2, Madina → Circle).
  Future<void> openPaid(WidgetTester tester, {bool enabled = true}) async {
    await openTrips(
      tester,
      world: world,
      overrides: overrides(enabled: enabled),
    );
    await openBooking(tester, 'Madina', 'Circle');
  }

  Future<String> openScanner(WidgetTester tester) async {
    await tester.tap(find.text('Scan to board'));
    await tester.pumpAndSettle();
    expect(find.byType(BoardScanScreen), findsOneWidget);
    return tester
        .widget<BoardScanScreen>(find.byType(BoardScanScreen))
        .booking
        .tripId;
  }

  Future<void> scan(WidgetTester tester, String code) async {
    camera.scanned = code;
    await tester.tap(find.text('fake scan'));
    await tester.pumpAndSettle();
  }

  testWidgets('no button while the flag is off', (tester) async {
    await openPaid(tester, enabled: false);
    expect(find.text('Scan to board'), findsNothing);
  });

  testWidgets("scanning the driver's code boards the passenger", (
    tester,
  ) async {
    await openPaid(tester);
    final trip = await openScanner(tester);
    expect(find.text("Point at the driver's QR"), findsOneWidget);

    await scan(tester, mockBoardingCode(trip, world.now));
    expect(find.text("You're on board"), findsOneWidget);
    expect(tel.names, contains('board_succeeded'));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDetailsScreen), findsOneWidget);
  });

  testWidgets('a code for another trip is refused before any request', (
    tester,
  ) async {
    await openPaid(tester);
    await openScanner(tester);
    await scan(
      tester,
      mockBoardingCode('11111111-2222-4333-8444-555555555555', world.now),
    );
    expect(find.text("Couldn't board"), findsOneWidget);
    expect(find.textContaining('another trip'), findsOneWidget);

    await tester.tap(find.text('Scan again'));
    await tester.pumpAndSettle();
    expect(find.text('fake scan'), findsOneWidget);
  });

  testWidgets('any other QR is not a boarding code', (tester) async {
    await openPaid(tester);
    await openScanner(tester);
    await scan(tester, 'https://example.com/win-a-prize');
    expect(find.textContaining("isn't a TroSky boarding QR"), findsOneWidget);
  });

  testWidgets('an expired code asks to scan again', (tester) async {
    await openPaid(tester);
    final trip = await openScanner(tester);
    await scan(
      tester,
      mockBoardingCode(trip, world.now.subtract(const Duration(minutes: 5))),
    );
    expect(find.textContaining('has expired'), findsOneWidget);
  });

  testWidgets('boarding twice is refused', (tester) async {
    await openPaid(tester);
    final trip = await openScanner(tester);
    await scan(tester, mockBoardingCode(trip, world.now));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await openScanner(tester);
    await scan(tester, mockBoardingCode(trip, world.now));
    expect(find.textContaining('already boarded'), findsOneWidget);
  });

  testWidgets('location refused: says why it is needed', (tester) async {
    world.location
      ..permission = LocationPermissionStatus.denied
      ..dialogAnswer = LocationPermissionStatus.deniedForever;
    await openPaid(tester);
    final trip = await openScanner(tester);
    await scan(tester, mockBoardingCode(trip, world.now));
    expect(find.textContaining('needs your location'), findsOneWidget);
  });

  testWidgets('camera refused: offers the settings', (tester) async {
    camera.refuse = true;
    await openPaid(tester);
    await openScanner(tester);
    expect(find.text('The camera is off for TroSky'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();
    expect(world.location.appSettingsOpened, 1);
  });

  testWidgets('fits at 1.3x text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openPaid(tester);
    final trip = await openScanner(tester);
    await scan(
      tester,
      mockBoardingCode('11111111-2222-4333-8444-555555555555', world.now),
    );
    expect(tester.takeException(), isNull);
    expect(trip, isNotEmpty);
  });
}
