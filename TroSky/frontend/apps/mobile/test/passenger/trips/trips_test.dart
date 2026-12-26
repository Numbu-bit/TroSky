import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mobile/passenger/booking/presentation/payment_screen.dart';
import 'package:mobile/passenger/search/presentation/search_screen.dart';
import 'package:mobile/passenger/trips/presentation/booking_details_screen.dart';
import 'package:mobile/passenger/trips/presentation/trips_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../entry/auth/auth_helpers.dart';
import '../../helpers/fakes.dart';
import 'trips_helpers.dart';

/// Trip History (P-15) and Booking details with cancel (P-16), in mock
/// mode on Ama Mensah's week of bookings.
void main() {
  /// The routes of the rows on the current tab, top to bottom.
  List<String> routes(WidgetTester tester) => [
    for (final r in tester.widgetList<TroskyBookingRow>(
      find.byType(TroskyBookingRow),
    ))
      r.route,
  ];

  TroskyBookingRow rowOf(WidgetTester tester, String from, String to) =>
      tester.widget<TroskyBookingRow>(row(from, to));

  group('Trip History (P-15)', () {
    testWidgets('Upcoming: open bookings, soonest first; the month card', (
      tester,
    ) async {
      await openTrips(tester);
      expect(routes(tester), [
        'Achimota → Lapaz',
        'Madina → Circle',
        'Legon → Osu',
        'Circle → Tema',
      ]);
      final paid = rowOf(tester, 'Madina', 'Circle');
      expect(
        (paid.when, paid.price, paid.status, paid.struck),
        ('Tomorrow, 07:15', '₵17.00', 'Paid · Upcoming', false),
      );
      expect(rowOf(tester, 'Achimota', 'Lapaz').status, 'Paid · On the way');
      expect(rowOf(tester, 'Legon', 'Osu').status, 'Waiting for driver');
      expect(rowOf(tester, 'Circle', 'Tema').status, 'Pending payment');
      // Paid this month: TS-8KQ2, TS-C2MX and three completed trips.
      final card = tester.widget<TroskySpendingSummaryCard>(
        find.byType(TroskySpendingSummaryCard),
      );
      expect(card.amount, '₵53.00');
      expect(card.stats, [
        ('5', 'Trips'),
        ('₵10.60', 'Avg Fare'),
        ('₵27.50', 'Saved'),
      ]);
    });

    testWidgets('Past: ended bookings, newest first; cancelled ones struck', (
      tester,
    ) async {
      await openTrips(tester);
      await showPast(tester);
      final completed = rowOf(tester, 'Circle', 'Tema');
      final seen = <String>{...routes(tester)};
      await tester.scrollUntilVisible(
        row('Lapaz', 'Madina'),
        200,
        scrollable: find.descendant(
          of: find.byType(TripsScreen),
          matching: find.byType(Scrollable),
        ),
      );
      seen.addAll(routes(tester));
      expect(seen, {
        'Osu → Circle',
        'Circle → Tema',
        'Accra Central → Kaneshie',
        'Madina → Circle',
        'Tema → Circle',
        'Kaneshie → Lapaz',
        'Lapaz → Madina',
      });
      expect(
        (completed.when, completed.status, completed.tone, completed.struck),
        ('Yesterday, 17:15', 'Completed', TroskyTagTone.green, false),
      );
      final cancelled = rowOf(tester, 'Tema', 'Circle');
      expect(
        (cancelled.status, cancelled.tone, cancelled.struck),
        ('Cancelled', TroskyTagTone.red, true),
      );
      expect(rowOf(tester, 'Accra Central', 'Kaneshie').when, 'Tue, 07:45');
      expect(rowOf(tester, 'Kaneshie', 'Lapaz').status, 'Cancelled');
      final expired = rowOf(tester, 'Lapaz', 'Madina');
      expect((expired.status, expired.struck), ('Expired', true));
    });

    testWidgets('a passenger with no bookings: each tab says so; Find a ride', (
      tester,
    ) async {
      await openTrips(tester, world: TestWorld()..now = DateTime(2026, 10, 15));
      expect(
        find.text('No upcoming trips. Book a seat and it shows up here.'),
        findsOneWidget,
      );
      await showPast(tester);
      expect(find.text('No past trips yet.'), findsOneWidget);
      expect(find.byType(TroskyBookingRow), findsNothing);
      await tester.tap(find.text('Find a ride'));
      await tester.pumpAndSettle();
      expect(find.byType(SearchScreen), findsOneWidget);
    });

    testWidgets('loading: skeleton rows; a failure: the reason and Retry', (
      tester,
    ) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world)
        ..listFailures.add(const NetworkFailure());
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      expect(find.byType(TroskyBookingRow), findsNothing);
      expect(find.text('Retry'), findsOneWidget);

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(find.byType(TroskyBookingRowSkeleton), findsNWidgets(3));
      await tester.pumpAndSettle();
      expect(find.byType(TroskyBookingRow), findsNWidgets(4));
    });

    testWidgets('20 a page: the next one loads near the end of the list', (
      tester,
    ) async {
      final world = withHistory();
      final token = world.backend
          .login(
            LoginRequest(
              identifier: '0241234567',
              password: MockBackend.seedPassword,
            ),
          )
          .valueOrNull!
          .accessToken;
      final done = world.backend
          .listBookings(token, statuses: [BookingStatus.completed])
          .valueOrNull!
          .items
          .first;
      final bookings = ScriptedBookings(world)
        ..served = [
          for (var i = 0; i < 25; i++)
            done.copyWith(id: 'b$i', bookingReference: 'TS-P${i + 10}'),
        ];
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      expect(bookings.offsets, [0]);
      await tester.drag(
        find.descendant(
          of: find.byType(TripsScreen),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      expect(bookings.offsets, [0, 20]);
      await tester.drag(
        find.descendant(
          of: find.byType(TripsScreen),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, -2000),
      );
      await tester.pumpAndSettle();
      // All 25 are in: no third request.
      expect(bookings.offsets, [0, 20]);
    });

    testWidgets('scrolling moves only the trips; the card and tabs stay', (
      tester,
    ) async {
      // Owner's phone test, 16 Dec 2026: they scrolled away with the list.
      final world = withHistory();
      final bookings = ScriptedBookings(world);
      await openTrips(
        tester,
        world: world,
        overrides: [bookings.provider],
        size: const Size(360, 640),
      );
      await showPast(tester);
      final top = find.byKey(const Key('tripsPinnedTop'));
      final before = tester.getRect(top);
      final firstRow = find.byType(TroskyBookingRow);
      final rowBefore = tester.getTopLeft(firstRow.first).dy;

      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(tester.getRect(top), before);
      expect(find.text('Upcoming'), findsOneWidget);
      expect(find.text('Past'), findsOneWidget);
      expect(tester.getTopLeft(firstRow.first).dy, isNot(rowBefore));
    });

    testWidgets('switching tabs starts the new tab at its first trip', (
      tester,
    ) async {
      final world = withHistory();
      final token = world.backend
          .login(
            LoginRequest(
              identifier: '0241234567',
              password: MockBackend.seedPassword,
            ),
          )
          .valueOrNull!
          .accessToken;
      final one = world.backend.listBookings(token).valueOrNull!.items.first;
      // Both tabs get 20 rows, so each has far more than 300 px to scroll.
      final bookings = ScriptedBookings(world)
        ..served = [
          for (var i = 0; i < 20; i++)
            one.copyWith(id: 'b$i', bookingReference: 'TS-T${i + 10}'),
        ];
      await openTrips(
        tester,
        world: world,
        overrides: [bookings.provider],
        size: const Size(360, 640),
      );
      // Both tabs have loaded once; back on Past, scroll, then Upcoming.
      await showPast(tester);
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      await showPast(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pumpAndSettle();
      final list = tester.widget<ListView>(find.byType(ListView));
      expect(list.controller!.offset, greaterThan(0));
      await tester.tap(find.text('Upcoming'));
      await tester.pumpAndSettle();
      expect(list.controller!.offset, 0);
    });

    for (final (name, size, scale) in [
      ('a phone on its side', const Size(800, 360), 1.0),
      ('text scale 2.0', const Size(360, 640), 2.0),
    ]) {
      testWidgets('$name: everything scrolls together, no overflow', (
        tester,
      ) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await openTrips(tester, size: size);
        await showPast(tester);
        expect(find.byKey(const Key('tripsPinnedTop')), findsNothing);
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('pull to refresh reads the tab and the card again', (
      tester,
    ) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world);
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await tester.fling(
        find.descendant(
          of: find.byType(TripsScreen),
          matching: find.byType(Scrollable),
        ),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(bookings.offsets, [0, 0]);
    });

    testWidgets('no overflow at 360 x 640 and text scale 1.3', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openTrips(tester, size: const Size(360, 640));
      await showPast(tester);
      expect(tester.takeException(), isNull);
    });
  });

  group('Booking details (P-16)', () {
    testWidgets('paid, upcoming: trip, vehicle, driver, seats, fare', (
      tester,
    ) async {
      await openTrips(tester);
      await openBooking(tester, 'Madina', 'Circle');
      expect(headerChip(tester), 'Paid · Upcoming');
      expect(find.text('TS-8KQ2'), findsOneWidget);
      expect(find.text('FRI 16 OCT'), findsOneWidget);
      expect(find.text('About 40 min'), findsOneWidget);
      expect(find.text('07:15'), findsOneWidget);
      expect(find.text('~07:55'), findsOneWidget);
      expect(find.text('GR 1234-24'), findsOneWidget);
      expect(find.text('Toyota Hiace'), findsOneWidget);
      expect(find.textContaining('★ 4.'), findsOneWidget);
      expect(find.text('3 & 4'), findsOneWidget);
      expect(find.text('2 passengers'), findsOneWidget);
      expect(find.text('2 × ₵8.00'), findsOneWidget);
      expect(find.text('₵16.00'), findsOneWidget);
      expect(find.text('Service fee'), findsOneWidget);
      expect(find.text('₵1.00'), findsOneWidget);
      expect(find.text('₵17.00'), findsOneWidget);
      // Only cancelling: the ticket and tracking aren't built.
      expect(find.byType(TroskyButton), findsNothing);
      expect(link('Cancel booking'), findsOneWidget);
    });

    testWidgets('no fee on top: the fare is the total', (tester) async {
      final world = TestWorld(bookingHistory: true, feePerSeat: '0.00')
        ..now = withHistory().now;
      await openTrips(tester, world: world);
      await openBooking(tester, 'Madina', 'Circle');
      expect(find.text('2 × ₵8.00'), findsOneWidget);
      // The fare and, the same, the total.
      expect(find.text('₵16.00'), findsNWidgets(2));
      expect(find.text('Service fee'), findsNothing);
    });

    testWidgets('every status: its chip, its actions, its refund line', (
      tester,
    ) async {
      await openTrips(tester);
      // (from, to, Past tab, chip, main button, can cancel, refund line)
      const cases = [
        ('Achimota', 'Lapaz', false, 'Paid · On the way', null, true, null),
        (
          'Legon',
          'Osu',
          false,
          'Waiting for driver',
          'View status',
          false,
          null,
        ),
        ('Circle', 'Tema', false, 'Pending payment', 'Pay now', true, null),
        (
          'Osu',
          'Circle',
          true,
          'Cancelled',
          null,
          false,
          'Refund of ₵7.50 requested',
        ),
        ('Circle', 'Tema', true, 'Completed', null, false, null),
        ('Tema', 'Circle', true, 'Cancelled', null, false, null),
        ('Kaneshie', 'Lapaz', true, 'Cancelled', null, false, '₵5.50 refunded'),
        ('Lapaz', 'Madina', true, 'Expired', null, false, null),
      ];
      var onPast = false;
      for (final (from, to, past, chip, button, cancel, refund) in cases) {
        if (past && !onPast) {
          await showPast(tester);
          onPast = true;
        }
        await openBooking(tester, from, to);
        expect(headerChip(tester), chip, reason: '$from → $to');
        expect(
          find.byType(TroskyButton),
          button == null ? findsNothing : findsOneWidget,
          reason: '$from → $to',
        );
        if (button != null) expect(find.text(button), findsOneWidget);
        expect(
          link('Cancel booking'),
          cancel ? findsOneWidget : findsNothing,
          reason: '$from → $to',
        );
        if (refund != null) {
          expect(
            tester.widget<TroskyRefundNote>(find.byType(TroskyRefundNote)).text,
            refund,
          );
        } else {
          expect(find.byType(TroskyRefundNote), findsNothing);
        }
        await back(tester);
      }
    });

    testWidgets('missed the vehicle: which one they are on now, and no '
        'refund when cancelling', (tester) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world)
        ..edit = (b) => b.copyWith(noShowCount: 1);
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Madina', 'Circle');
      expect(find.textContaining('so we moved you to'), findsOneWidget);
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.text('No refund'), findsOneWidget);
      expect(find.text('Refund: ₵17.00'), findsNothing);
    });

    testWidgets('missed it and no vehicle has room yet: says so, no ticket to '
        'show and nothing to board', (tester) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world)
        ..edit = (b) => b.copyWith(noShowCount: 1, awaitingNextVehicle: true);
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Achimota', 'Lapaz');
      expect(headerChip(tester), 'Next vehicle soon');
      expect(find.textContaining('the next one with a free seat'), findsOne);
      expect(find.byType(TroskyButton), findsNothing);
      expect(link('Cancel booking'), findsOneWidget);
    });

    testWidgets('no moves left: until when to cancel, at once, and what comes '
        'back', (tester) async {
      final world = withHistory();
      final cancelBy = world.now.add(const Duration(minutes: 5));
      final bookings = ScriptedBookings(world)
        ..edit = (b) => b.copyWith(
          noShowCount: 4,
          awaitingNextVehicle: true,
          cancelBy: cancelBy,
          missedRefund: '7.65',
        );
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Achimota', 'Lapaz');
      expect(headerChip(tester), 'Missed');
      final time = DateFormat('HH:mm').format(cancelBy.toLocal());
      expect(find.textContaining('Cancel by $time'), findsOneWidget);
      expect(find.textContaining('₵7.65 of the ₵'), findsOneWidget);
      expect(find.byType(TroskyButton), findsNothing);
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.text('Refund: ₵7.65'), findsOneWidget);
      expect(find.text('No refund'), findsNothing);
      expect(find.text('Your trip has started'), findsNothing);
      await tester.tap(find.text('Keep booking'));
      await tester.pumpAndSettle();

      // Not cancelled in time, and the server is late: still theirs to cancel.
      await tester.pump(const Duration(minutes: 5, seconds: 31));
      await tester.pumpAndSettle();
      expect(headerChip(tester), 'Missed');

      // TroSky then does it, and the screen says so.
      bookings.edit = (b) => b.copyWith(
        noShowCount: 4,
        status: BookingStatus.refundPending,
        missedRefund: '7.65',
      );
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(headerChip(tester), 'Cancelled');
      expect(find.textContaining('part of what you paid'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byType(TroskyRefundNote),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        tester.widget<TroskyRefundNote>(find.byType(TroskyRefundNote)).text,
        'Refund of ₵7.65 requested',
      );
      expect(link('Cancel booking'), findsNothing);
    });

    testWidgets('opened after the time to cancel: read again until TroSky has '
        'done it, but not for ever', (tester) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world);
      var reads = 0;
      bookings.edit = (b) {
        reads++;
        return b.copyWith(
          noShowCount: 4,
          awaitingNextVehicle: true,
          cancelBy: world.now.subtract(const Duration(minutes: 1)),
        );
      };
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Achimota', 'Lapaz');
      final opened = reads;
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(reads, greaterThan(opened));

      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 31));
        await tester.pumpAndSettle();
      }
      final stopped = reads;
      await tester.pump(const Duration(minutes: 5));
      expect(reads, stopped);
    });

    testWidgets('Pay now and View status open Payment; back comes here', (
      tester,
    ) async {
      await openTrips(tester);
      await openBooking(tester, 'Circle', 'Tema');
      await tester.tap(find.text('Pay now'));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentScreen), findsOneWidget);
      expect(find.textContaining('Pay within'), findsOneWidget);
      await back(tester);
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      await back(tester);

      await openBooking(tester, 'Legon', 'Osu');
      await tester.tap(find.text('View status'));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(PaymentScreen), findsOneWidget);
      expect(find.text('Waiting for the driver to accept'), findsOneWidget);
    });

    testWidgets('the reference copies', (tester) async {
      String? copied;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await openTrips(tester);
      await openBooking(tester, 'Madina', 'Circle');
      await tester.tap(find.bySemanticsLabel('Copy booking reference'));
      await tester.pump();
      expect(copied, 'TS-8KQ2');
      expect(find.text('Booking reference copied'), findsOneWidget);
    });

    testWidgets('no overflow at 360 x 640 and text scale 1.3', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openTrips(tester, size: const Size(360, 640));
      await openBooking(tester, 'Madina', 'Circle');
      expect(tester.takeException(), isNull);
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('Cancel (P-16)', () {
    Finder confirm() => find.widgetWithText(TroskyButton, 'Cancel booking');

    testWidgets(
      'paid: a reason, the refund, then cancelled; it moves to Past',
      (tester) async {
        final world = withHistory();
        final bookings = ScriptedBookings(world);
        await openTrips(tester, world: world, overrides: [bookings.provider]);
        await openBooking(tester, 'Madina', 'Circle');
        await tester.tap(link('Cancel booking'));
        await tester.pumpAndSettle();
        expect(find.text('Cancel this booking?'), findsOneWidget);
        expect(find.text('Refund: ₵17.00'), findsOneWidget);
        await tester.tap(find.text('Found another ride'));
        await tester.pump();
        await tester.tap(confirm());
        await tester.pumpAndSettle();

        expect(bookings.cancels.single.$2, CancelReason.foundAnotherRide);
        expect(find.text('Booking cancelled'), findsOneWidget);
        expect(find.text('Your seats have been released.'), findsOneWidget);
        expect(
          tester.widget<TroskyRefundNote>(find.byType(TroskyRefundNote)).text,
          'Refund of ₵17.00 requested',
        );
        await tester.tap(find.text('Back to trips'));
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailsScreen), findsNothing);
        expect(row('Madina', 'Circle'), findsNothing);
        await showPast(tester);
        // Next to the completed Madina → Circle of three days ago.
        expect([
          for (final r in tester.widgetList<TroskyBookingRow>(
            row('Madina', 'Circle'),
          ))
            (r.when, r.status),
        ], contains(('Tomorrow, 07:15', 'Cancelled')));
      },
    );

    testWidgets('not paid: "Other" sends reason=other; no refund; cancelled', (
      tester,
    ) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world);
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Circle', 'Tema');
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.byType(TroskyRefundBox), findsNothing);
      // G37 isn't shipped: "Other" has no text field yet — the sheet
      // just sends reason=other.
      expect(find.byType(TextField), findsNothing);
      await tester.tap(find.text('Other'));
      await tester.pump();
      await tester.tap(confirm());
      await tester.pumpAndSettle();
      expect(bookings.cancels.single.$2, CancelReason.other);
      expect(find.text('Booking cancelled'), findsOneWidget);
      expect(find.byType(TroskyRefundNote), findsNothing);
    });

    testWidgets('the trip is under way: TroSky reviews it, nothing changes', (
      tester,
    ) async {
      await openTrips(tester);
      await openBooking(tester, 'Achimota', 'Lapaz');
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(find.text('Your trip has started'), findsOneWidget);
      // No reason is picked by default any more: choose one first.
      await tester.tap(find.text('Change of plans'));
      await tester.pump();
      await tester.tap(confirm());
      await tester.pumpAndSettle();
      expect(find.text('Cancellation requested'), findsOneWidget);
      await tester.tap(find.text('Back to trips'));
      await tester.pumpAndSettle();
      expect(rowOf(tester, 'Achimota', 'Lapaz').status, 'Paid · On the way');
    });

    testWidgets('confirm is disabled until a reason is picked', (tester) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world);
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Madina', 'Circle');
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      expect(tester.widget<TroskyButton>(confirm()).onPressed, isNull);
      await tester.tap(find.text('Change of plans'));
      await tester.pump();
      expect(tester.widget<TroskyButton>(confirm()).onPressed, isNotNull);
    });

    testWidgets('a failure stays in the sheet; Keep booking closes it', (
      tester,
    ) async {
      final world = withHistory();
      final bookings = ScriptedBookings(world)
        ..cancelFailures.add(const NetworkFailure());
      await openTrips(tester, world: world, overrides: [bookings.provider]);
      await openBooking(tester, 'Madina', 'Circle');
      await tester.tap(link('Cancel booking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Change of plans'));
      await tester.pump();
      await tester.tap(confirm());
      await tester.pumpAndSettle();
      expect(find.text('Cancel this booking?'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byWidgetPredicate(
            (w) =>
                w is Text &&
                w.style?.color == TroskyColors.red &&
                (w.data ?? '').isNotEmpty,
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep booking'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this booking?'), findsNothing);
      expect(headerChip(tester), 'Paid · Upcoming');
    });
  });
}
