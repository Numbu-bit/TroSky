// Cash on the driver's trip: collect it, say it came or didn't, and what a
// balance below zero means (decision 99).

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/driver/application/driver_money_providers.dart';
import 'package:mobile/driver/application/trip_actions.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/widgets/manifest_cash.dart';
import 'package:mobile/driver/presentation/withdraw_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import '../helpers/fakes.dart';
import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;
import 'driver_money_requests_test.dart' show push;
import 'trip_actions_test.dart' show flaky, flakyTrips;

Future<TestWorld> _openTrip(WidgetTester tester, {bool start = true}) async {
  final w = await openDriverHome(tester, overrides: [flakyTrips()]);
  await goOnline(tester);
  await tester.tap(find.text('Open'));
  await settle(tester);
  expect(find.byType(ActiveTripScreen), findsOneWidget);
  if (start) await _tap(tester, find.text('Start Trip'));
  return w;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await settle(tester);
}

void main() {
  testWidgets('before the trip starts, the cash shows without buttons', (
    tester,
  ) async {
    await _openTrip(tester, start: false);
    expect(find.text('Collect ₵14.50 in cash'), findsOneWidget);
    expect(find.text('Received'), findsNothing);
  });

  testWidgets('Received, then changed to Not paid, which asks first', (
    tester,
  ) async {
    await _openTrip(tester);
    await _tap(tester, find.text('Received'));
    expect(find.text('Cash received: ₵14.50'), findsOneWidget);
    expect(find.text('Received'), findsNothing);

    await _tap(tester, find.text('Not paid'));
    expect(find.text('Not paid ₵14.50?'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(find.text('Cash received: ₵14.50'), findsOneWidget);

    await _tap(tester, find.text('Not paid'));
    await _tap(tester, find.text('Not paid').last);
    expect(find.text('Cash not paid: ₵14.50'), findsOneWidget);
    expect(flaky.reached, ['start', 'cashReceived', 'cashNotReceived']);
  });

  testWidgets('completing the trip warns that unanswered cash counts as '
      'received', (tester) async {
    await _openTrip(tester);
    await _tap(tester, find.text('Complete Trip'));
    expect(
      find.textContaining('₵14.50 in cash has no answer yet'),
      findsOneWidget,
    );
    await _tap(tester, find.text('Cancel'));
    await _tap(tester, find.text('Received'));
    await _tap(tester, find.text('Complete Trip'));
    expect(find.textContaining('has no answer yet'), findsNothing);
  });

  testWidgets('offline, Not paid is kept and sent before Complete', (
    tester,
  ) async {
    final w = await _openTrip(tester);
    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Not paid'));
    await _tap(tester, find.text('Not paid').last);
    expect(find.text('Cash not paid: ₵14.50'), findsOneWidget);
    await _tap(tester, find.text('Complete Trip'));
    expect(find.textContaining('has no answer yet'), findsNothing);
    await _tap(tester, find.text('Complete Trip').last);

    flaky.failure = null;
    w.now = w.now.add(TripActions.backOff.last);
    await tester.pump(TripActions.backOff.last);
    await settle(tester);
    expect(flaky.reached, ['start', 'cashNotReceived', 'end']);
  });

  testWidgets('an offline Not paid the server refuses is still told after '
      'Complete works', (tester) async {
    final w = await _openTrip(tester);
    flaky.failure = const NetworkFailure();
    await _tap(tester, find.text('Not paid'));
    await _tap(tester, find.text('Not paid').last);
    await _tap(tester, find.text('Complete Trip'));
    await _tap(tester, find.text('Complete Trip').last);

    // The trip had ended by itself meanwhile, so the cash is settled.
    flaky
      ..failure = null
      ..cashRefusal = const ConflictFailure(
        code: 'CASH_ALREADY_SETTLED',
        message: 'Over.',
      );
    w.now = w.now.add(TripActions.backOff.last);
    await tester.pump(TripActions.backOff.last);
    await settle(tester);
    expect(flaky.reached, ['start', 'end']);
    expect(find.textContaining("cash can't be changed here"), findsOneWidget);
  });

  test('a waiting cash answer survives a restart of the app', () {
    final action = TripAction(
      id: 'a1',
      kind: TripActionKind.cashNotReceived,
      tripId: 't1',
      at: DateTime.utc(2026, 12, 22),
      bookingId: 'b1',
    );
    final read = TripAction.fromJson(action.toJson());
    expect(read.kind, TripActionKind.cashNotReceived);
    expect(read.bookingId, 'b1');
  });

  test("a booking's cash counts once, whatever its seats", () {
    ManifestEntryResponse seat(String booking, CashStatus? status) =>
        ManifestEntryResponse(
          ticketId: 'k',
          bookingPassengerId: 'p',
          bookingReference: 'r',
          seatId: 's',
          seatLabel: '1',
          passengerFullName: 'n',
          phoneNumber: '',
          pickupStopName: 'a',
          dropoffStopName: 'b',
          boarded: true,
          bookingId: booking,
          cashAmount: status == null ? null : '29.00',
          cashStatus: status,
        );
    expect(
      cashDuePesewas([
        seat('b1', CashStatus.due),
        seat('b1', CashStatus.due),
        seat('b2', CashStatus.received),
        seat('b3', null),
      ], toPesewas),
      2900,
    );
  });

  test('someone marked not here offline: the driver collects for the others, '
      'unless the cash was already received', () {
    ManifestEntryResponse seat(String id, CashStatus status) =>
        ManifestEntryResponse(
          ticketId: id,
          bookingPassengerId: id,
          bookingReference: 'r',
          seatId: id,
          seatLabel: '1',
          passengerFullName: 'n',
          phoneNumber: '',
          pickupStopName: 'a',
          dropoffStopName: 'b',
          boarded: false,
          bookingId: 'b1',
          cashAmount: '9.00',
          cashStatus: status,
        );
    final missed = TripAction(
      id: 'a1',
      kind: TripActionKind.noShow,
      tripId: 't1',
      at: DateTime.utc(2026, 12, 23),
      passengerId: 'p2',
    );
    String? left(CashStatus status) => withPassengerActions(
      [seat('p1', status), seat('p2', status)],
      't1',
      [missed],
    ).single.cashAmount;
    expect(left(CashStatus.due), '4.50');
    expect(left(CashStatus.received), '9.00');
  });

  test('a balance below zero is owed and cannot be withdrawn', () {
    expect(owedToTrosky('-12.50'), '12.50');
    expect(owedToTrosky('0.00'), isNull);
    expect(owedToTrosky('-0.00'), isNull);
    expect(owedToTrosky(null), isNull);
    expect(
      checkWithdrawAmount('20', '-12.50'),
      WithdrawAmountProblem.aboveBalance,
    );
  });

  testWidgets('Withdraw says what is owed and why', (tester) async {
    final w = await openDriverHome(tester);
    w.backend.setWalletBalance(MockBackend.driverPhone, -12.5);
    await push(tester, const WithdrawScreen());
    await settle(tester);
    expect(find.text('You owe TroSky'), findsOneWidget);
    expect(find.text('₵12.50'), findsOneWidget);
    expect(find.textContaining('You kept cash fares'), findsOneWidget);
  });
}
