// Boarding by scanning the driver's QR (decision 34), against the mock
// backend, with a fake camera that "reads" whatever code the test sets.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/passenger/boarding/application/boarding_providers.dart';
import 'package:mobile/passenger/boarding/presentation/board_scan_screen.dart';
import 'package:mobile/passenger/home/data/location_service.dart';
import 'package:mobile/passenger/trips/application/ticket_providers.dart';
import 'package:mobile/passenger/trips/presentation/booking_details_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../helpers/fakes.dart';
import '../trips/trips_helpers.dart';
import 'boarding_helpers.dart';

/// The fake camera: a button that "scans" [scanned], or a [problem].
class _Camera {
  String scanned = '';
  BoardingCameraProblem? problem;

  Widget build({
    required ValueChanged<String> onCode,
    required ValueChanged<BoardingCameraProblem> onCameraProblem,
  }) {
    final p = problem;
    if (p != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onCameraProblem(p));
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

/// The real mock repository, with a gate to hold the board request open
/// and a switch to lose its answer after the server has boarded.
class _Tickets implements TicketRepository {
  _Tickets(this._inner);

  final TicketRepository _inner;
  Completer<void>? gate;
  bool loseAnswer = false;

  @override
  Future<Result<List<TicketResponse>>> listForBooking(String bookingId) =>
      _inner.listForBooking(bookingId);

  @override
  Future<Result<List<TicketResponse>>> board(
    String bookingId,
    BoardWithCodeRequest request,
  ) async {
    await gate?.future;
    final result = await _inner.board(bookingId, request);
    return loseAnswer ? const Err(NetworkFailure()) : result;
  }
}

/// The trip under way: TS-C2MX, Achimota → Lapaz; boarding is open.
const _from = 'Achimota';
const _to = 'Lapaz';

/// Achimota stop, where the passenger stands.
const _here = LatLng(5.6131, -0.2297);

const _otherTrip = '11111111-2222-4333-8444-555555555555';

/// The haptics the app asked for, e.g. `HapticFeedbackType.selectionClick`.
List<Object?> _haptics(WidgetTester tester) {
  final felt = <Object?>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return felt;
}

void main() {
  late _Tel tel;
  late _Camera camera;
  late TestWorld world;
  late _Tickets tickets;

  setUp(() {
    camera = _Camera();
    tel = _Tel();
    world = withHistory()
      ..location.permission = LocationPermissionStatus.granted
      ..location.position = _here;
  });

  List<Object> overrides({bool enabled = true}) => [
    boardByScanEnabledProvider.overrideWithValue(enabled),
    boardingScannerProvider.overrideWithValue(camera.build),
    telemetryProvider.overrideWithValue(tel),
    ticketCacheProvider.overrideWithValue(MemoryTicketCache()),
    ticketRepositoryProvider.overrideWith(
      (ref) => tickets = _Tickets(
        MockTicketRepository(
          ref.watch(mockBackendProvider),
          tokens: () => ref.read(tokenManagerProvider),
        ),
      ),
    ),
  ];

  Future<void> openDetails(
    WidgetTester tester, {
    String from = _from,
    String to = _to,
    bool enabled = true,
  }) async {
    await openTrips(
      tester,
      world: world,
      overrides: overrides(enabled: enabled),
    );
    await openBooking(tester, from, to);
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

  /// [held]: the request is held open, so the spinner never settles.
  Future<void> scan(
    WidgetTester tester,
    String code, {
    bool held = false,
  }) async {
    camera.scanned = code;
    await tester.tap(find.text('fake scan'));
    if (held) {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    } else {
      await tester.pumpAndSettle();
    }
  }

  String codeFor(String trip, {Duration ago = Duration.zero}) =>
      mockBoardingCode(trip, world.now.subtract(ago));

  group('the button', () {
    testWidgets('not while the flag is off', (tester) async {
      await openDetails(tester, enabled: false);
      expect(find.text('Scan to board'), findsNothing);
    });

    testWidgets('not before boarding opens (tomorrow)', (tester) async {
      await openDetails(tester, from: 'Madina', to: 'Circle');
      expect(find.text('Scan to board'), findsNothing);
    });
  });

  testWidgets("scanning the driver's code boards the passenger", (
    tester,
  ) async {
    await openDetails(tester);
    final trip = await openScanner(tester);
    expect(find.text("Point at the driver's QR"), findsOneWidget);

    await scan(tester, codeFor(trip));
    expect(find.text("You're on board"), findsOneWidget);
    expect(tel.names, contains('board_succeeded'));

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(tel.names, contains('board_done'));
    expect(find.byType(BookingDetailsScreen), findsOneWidget);
    // The tickets are used now: nothing left to board.
    expect(find.text('Scan to board'), findsNothing);
  });

  testWidgets('a good scan is felt', (tester) async {
    final felt = _haptics(tester);
    await openDetails(tester);
    final trip = await openScanner(tester);
    await scan(tester, codeFor(trip));
    expect(find.text("You're on board"), findsOneWidget);
    expect(felt, ['HapticFeedbackType.mediumImpact']);
  });

  testWidgets('shows "Boarding you" while the request is out', (tester) async {
    await openDetails(tester);
    final trip = await openScanner(tester);
    tickets.gate = Completer();
    await scan(tester, codeFor(trip), held: true);
    expect(find.text('Boarding you…'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    tickets.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text("You're on board"), findsOneWidget);
  });

  testWidgets('leaving mid-request still refreshes the booking', (
    tester,
  ) async {
    await openDetails(tester);
    final trip = await openScanner(tester);
    tickets.gate = Completer();
    await scan(tester, codeFor(trip), held: true);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDetailsScreen), findsOneWidget);
    expect(find.text('Scan to board'), findsOneWidget);

    tickets.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Scan to board'), findsNothing);
  });

  testWidgets('a lost answer after the server boarded still says boarded', (
    tester,
  ) async {
    await openDetails(tester);
    final trip = await openScanner(tester);
    tickets.loseAnswer = true;
    await scan(tester, codeFor(trip));
    expect(find.text("You're on board"), findsOneWidget);
  });

  testWidgets('a lost answer before boarding says why', (tester) async {
    await openDetails(tester);
    await openScanner(tester);
    tickets.loseAnswer = true;
    // Expired: the server refuses, and the answer is lost too.
    await scan(
      tester,
      codeFor(
        tester
            .widget<BoardScanScreen>(find.byType(BoardScanScreen))
            .booking
            .tripId,
        ago: const Duration(minutes: 5),
      ),
    );
    expect(find.text("Couldn't board"), findsOneWidget);
  });

  group('refused', () {
    testWidgets('a code for another trip, before any request', (tester) async {
      await openDetails(tester);
      await openScanner(tester);
      await scan(tester, codeFor(_otherTrip));
      expect(find.text("Couldn't board"), findsOneWidget);
      expect(find.textContaining('another trip'), findsOneWidget);
      expect(tel.names, contains('board_failed'));

      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      expect(find.text('fake scan'), findsOneWidget);
      expect(tel.names, contains('board_scan_again'));
    });

    testWidgets('any other QR', (tester) async {
      await openDetails(tester);
      await openScanner(tester);
      await scan(tester, 'https://example.com/win-a-prize');
      expect(find.textContaining("isn't a TroSky boarding QR"), findsOneWidget);
    });

    testWidgets('an expired code', (tester) async {
      await openDetails(tester);
      final trip = await openScanner(tester);
      await scan(tester, codeFor(trip, ago: const Duration(minutes: 5)));
      expect(find.textContaining("isn't valid any more"), findsOneWidget);
    });

    testWidgets('too far from the vehicle', (tester) async {
      await openDetails(tester);
      final trip = await openScanner(tester);
      // The vehicle is at Lapaz, about 4 km away.
      world.backend.boardingVehiclePositions[trip] = (
        latitude: 5.6070,
        longitude: -0.2513,
      );
      await scan(tester, codeFor(trip));
      expect(find.textContaining('at the vehicle to board'), findsOneWidget);
    });

    testWidgets('near the vehicle: boards', (tester) async {
      await openDetails(tester);
      final trip = await openScanner(tester);
      world.backend.boardingVehiclePositions[trip] = (
        latitude: 5.6135,
        longitude: -0.2299,
      );
      await scan(tester, codeFor(trip));
      expect(find.text("You're on board"), findsOneWidget);
    });

    testWidgets('boarding twice: the server says already used', (tester) async {
      await openDetails(tester);
      final trip = await openScanner(tester);
      final booking = tester
          .widget<BoardScanScreen>(find.byType(BoardScanScreen))
          .booking;
      await scan(tester, codeFor(trip));
      final again = await tickets.board(
        booking.id,
        BoardWithCodeRequest(
          boardingCode: codeFor(trip),
          latitude: _here.latitude,
          longitude: _here.longitude,
        ),
      );
      expect(again.failureOrNull?.code, 'INVALID_STATE_TRANSITION');
    });
  });

  group('location', () {
    testWidgets('refused: says why it is needed', (tester) async {
      world.location
        ..permission = LocationPermissionStatus.denied
        ..dialogAnswer = LocationPermissionStatus.deniedForever;
      await openDetails(tester);
      final trip = await openScanner(tester);
      await scan(tester, codeFor(trip));
      expect(find.textContaining('needs your location'), findsOneWidget);
    });

    testWidgets('no fix: asks to turn it on', (tester) async {
      world.location.position = null;
      await openDetails(tester);
      final trip = await openScanner(tester);
      await scan(tester, codeFor(trip));
      expect(
        find.textContaining("couldn't find where you are"),
        findsOneWidget,
      );
    });
  });

  group('camera', () {
    testWidgets('refused: settings, then back to scanning on return', (
      tester,
    ) async {
      camera.problem = BoardingCameraProblem.refused;
      await openDetails(tester);
      await openScanner(tester);
      expect(find.text('The camera is off for TroSky'), findsOneWidget);

      await tester.tap(find.text('Open settings'));
      await tester.pumpAndSettle();
      expect(world.location.appSettingsOpened, 1);
      expect(tel.names, contains('board_open_settings'));

      camera.problem = null;
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('fake scan'), findsOneWidget);
    });

    testWidgets('refused: "Scan again" tries the camera again', (tester) async {
      camera.problem = BoardingCameraProblem.refused;
      await openDetails(tester);
      await openScanner(tester);
      camera.problem = null;
      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      expect(find.text('fake scan'), findsOneWidget);
    });

    testWidgets('not working: says so, with Scan again', (tester) async {
      camera.problem = BoardingCameraProblem.unavailable;
      await openDetails(tester);
      await openScanner(tester);
      expect(find.text("The camera isn't working"), findsOneWidget);
      expect(find.text('Scan again'), findsOneWidget);
    });
  });

  group('1.3x text fits', () {
    Future<void> at13(WidgetTester tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }

    testWidgets('scanning and boarded', (tester) async {
      await at13(tester);
      await openDetails(tester);
      final trip = await openScanner(tester);
      expect(tester.takeException(), isNull);
      await scan(tester, codeFor(trip));
      expect(find.text("You're on board"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('refused', (tester) async {
      await at13(tester);
      await openDetails(tester);
      await openScanner(tester);
      await scan(tester, codeFor(_otherTrip));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the longest refusal', (tester) async {
      await at13(tester);
      await openDetails(tester);
      final trip = await openScanner(tester);
      await scan(tester, codeFor(trip, ago: const Duration(minutes: 5)));
      expect(find.textContaining("isn't valid any more"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('camera not working', (tester) async {
      await at13(tester);
      camera.problem = BoardingCameraProblem.unavailable;
      await openDetails(tester);
      await openScanner(tester);
      expect(find.text("The camera isn't working"), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('camera off', (tester) async {
      await at13(tester);
      camera.problem = BoardingCameraProblem.refused;
      await openDetails(tester);
      await openScanner(tester);
      expect(find.text('Open settings'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
