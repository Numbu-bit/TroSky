// Which seats a ride is offered, the suggestion, the riders' names and the
// fee on Seat Selection (decision 62).

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/booking/presentation/payment_screen.dart';
import 'package:mobile/passenger/seats/domain/seat_map_layout.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../search/search_helpers.dart';
import 'seat_helpers.dart';

/// P7's minibus for a short ride: rows 1 and 2 (seats 1 to 8) are its part.
TripSeatsResponse _shortRide({Set<String> taken = const {}}) {
  final seats = [
    for (final s in p7Seats(taken: taken))
      s.copyWith(isSelectable: s.isAvailable && s.rowNumber <= 2),
  ];
  return seatMap('t1', seats).copyWith(passengerZone: SeatZone.front);
}

String _id(String number) => 'seat-$number';

/// Someone left meanwhile: the seat costs ₵16.00, not what the panel said.
class _DearerBookings extends RecordingBookings {
  @override
  Future<Result<BookingResponse>> create(
    BookingCreateRequest request, {
    required String idempotencyKey,
  }) async => (await super.create(
    request,
    idempotencyKey: idempotencyKey,
  )).map((b) => b.copyWith(fareAmount: '16.00', totalAmount: '16.50'));
}

void main() {
  group('offered seats', () {
    test("the ride's part; every free seat once the choice fills it", () {
      final map = _shortRide(taken: {'1', '2', '3', '4', '5', '6'});
      expect(offeredSeats(map, const []), {_id('7'), _id('8')});
      expect(offeredSeats(map, [_id('7')]), {_id('7'), _id('8')});
      expect(offeredSeats(map, [_id('7'), _id('8')]), hasLength(8));
    });

    test('an older backend: every free seat', () {
      final map = seatMap('t1', p7Seats(taken: {'1'}));
      expect(offeredSeats(map, const []), hasLength(13));
    });
  });

  group('suggested seats', () {
    test('side by side in one row when there are', () {
      final map = seatMap('t1', p7Seats(taken: {'1', '3', '6'}));
      // Row 1 has 2 and 4, apart; row 2 has 7 and 8, together.
      expect(suggestSeats(map, 2), [_id('7'), _id('8')]);
      expect(suggestSeats(map, 1), [_id('2')]);
    });

    test("no row has room: in seat order, the ride's part first", () {
      final map = _shortRide(taken: {'1', '2', '3', '5', '6', '8'});
      expect(suggestSeats(map, 3), [_id('4'), _id('7'), _id('9')]);
    });

    test('fewer left than asked for: those', () {
      final map = seatMap(
        't1',
        p7Seats(taken: {for (var i = 2; i <= 14; i++) '$i'}),
      );
      expect(suggestSeats(map, 4), [_id('1')]);
    });
  });

  testWidgets("a seat outside the ride's part says why, and isn't chosen", (
    tester,
  ) async {
    final world = morning();
    final routes = await openLiveSeats(tester, world, p7Seats());
    // The map is asked for with the ride.
    expect(routes.seatStops, (
      MockBackend.stops['Madina']!.id,
      MockBackend.stops['Circle']!.id,
    ));
    routes.seatMaps['t1'] = _shortRide();
    await nextRefresh(tester, world);

    await tapSeat(tester, '12');
    expect(seatState(tester, '12'), TroskySeatState.available);
    expect(snackBarText(tester), contains('at the front'));
    await tapSeat(tester, '3');
    expect(seatState(tester, '3'), TroskySeatState.selected);
  });

  testWidgets('Pick a seat for me chooses one', (tester) async {
    await openLiveSeats(tester, morning(), p7Seats(taken: {'1'}));
    await tester.ensureVisible(find.text('Pick a seat for me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick a seat for me'));
    await tester.pumpAndSettle();
    expect(reserveButton(tester).label, 'Reserve Seat 2');
  });

  testWidgets('no answer to Reserve: the choice stays until the same request '
      'is answered', (tester) async {
    final world = morning();
    final bookings = RecordingBookings(
      failures: const [
        NetworkFailure(),
        // The retry was refused before anyone looked at the first try.
        ServerFailure(code: 'UNAVAILABLE', message: '', statusCode: 503),
      ],
    );
    final routes = await openLiveSeats(
      tester,
      world,
      p7Seats(),
      bookings: bookings,
    );
    await tapSeat(tester, '4');
    await tester.tap(find.text('Reserve Seat 4'));
    await tester.pumpAndSettle();

    // The server did book it, so the map shows it as taken.
    routes.seatMaps['t1'] = seatMap('t1', p7Seats(taken: {'4'}));
    await nextRefresh(tester, world);
    expect(reserveButton(tester).label, 'Reserve Seat 4');
    await tester.ensureVisible(find.text('Pick a seat for me'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick a seat for me'));
    await tester.pumpAndSettle();
    expect(find.textContaining("don't know yet"), findsOneWidget);
    expect(reserveButton(tester).label, 'Reserve Seat 4');

    await tester.tap(find.text('Reserve Seat 4'));
    await tester.pumpAndSettle();
    expect(bookings.created, hasLength(2));
    expect(bookings.created[1].$2, bookings.created[0].$2);

    // Still not known: the seat and its key stay for the next try.
    await nextRefresh(tester, world);
    expect(reserveButton(tester).label, 'Reserve Seat 4');
  });

  testWidgets('the service fee is said beside the price', (tester) async {
    await openLiveSeats(tester, morning(), p7Seats());
    expect(find.textContaining('service fee'), findsNothing);
    await tapSeat(tester, '4');
    expect(find.text('+ ₵0.50 service fee'), findsOneWidget);
  });

  testWidgets('no fee on top: the price stands alone', (tester) async {
    await openLiveSeats(tester, morning(), p7Seats(), feePerSeat: 0);
    await tapSeat(tester, '4');
    expect(find.text('Reserve Seat 4'), findsOneWidget);
    expect(find.text('₵6.50'), findsWidgets);
    expect(find.textContaining('service fee'), findsNothing);
  });

  testWidgets('riders: a name and phone go with the booking; an empty one '
      'keeps the default', (tester) async {
    final world = morning();
    final bookings = RecordingBookings();
    await openSeats(
      tester,
      world: world,
      size: const Size(390, 1100),
      overrides: [bookings.providerFor(world)],
    );
    await tapSeat(tester, '1');
    await tapSeat(tester, '4');
    await tester.tap(find.text('Riders'));
    await tester.pumpAndSettle();
    expect(find.text('Who is travelling?'), findsOneWidget);

    await tester.enterText(find.byKey(const ValueKey('rider-name-4')), 'K');
    await tester.enterText(find.byKey(const ValueKey('rider-phone-4')), '12');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name with at least 2 letters.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('rider-name-4')),
      ' Kofi Boateng ',
    );
    await tester.enterText(
      find.byKey(const ValueKey('rider-phone-4')),
      '020 111 2233',
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Who is travelling?'), findsNothing);

    await tapReserve(tester);
    expect(
      [
        for (final p in bookings.created.single.$1.passengers)
          (p.fullName, p.phoneNumber),
      ],
      [('Ama Mensah', '+233241234567'), ('Kofi Boateng', '+233201112233')],
    );
  });

  testWidgets('SEAT_NOT_IN_ZONE: said, and choose again', (tester) async {
    final world = morning();
    final bookings = RecordingBookings(
      failures: const [
        ConflictFailure(code: 'SEAT_NOT_IN_ZONE', message: 'No.'),
      ],
    );
    await openSeats(
      tester,
      world: world,
      overrides: [bookings.providerFor(world)],
    );
    await tapSeat(tester, '4');
    await tapReserve(tester);
    expect(find.byType(PaymentScreen), findsNothing);
    expect(find.textContaining('another length of ride'), findsOneWidget);
    expect(seatState(tester, '4'), TroskySeatState.available);
  });

  testWidgets('Payment says when the fare changed while booking', (
    tester,
  ) async {
    final world = morning();
    final bookings = _DearerBookings();
    await openSeats(
      tester,
      world: world,
      overrides: [bookings.providerFor(world)],
    );
    await tapSeat(tester, '4');
    await tapReserve(tester);
    expect(find.byType(PaymentScreen), findsOneWidget);
    expect(
      find.textContaining('The fare changed from ₵14.00 to ₵16.00'),
      findsOneWidget,
    );
  });

  testWidgets('the riders sheet: 360 x 640 at text scale 1.3', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openSeats(tester, world: morning(), size: const Size(360, 640));
    await tapSeat(tester, '1');
    await tapSeat(tester, '4');
    await tester.tap(find.text('Riders'));
    await tester.pumpAndSettle();
    expect(find.text('Who is travelling?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
