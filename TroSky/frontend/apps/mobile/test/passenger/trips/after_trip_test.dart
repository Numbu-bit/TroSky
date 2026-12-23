// Booking details once a trip is paid or over (decision 61): rate it, share
// the receipt, book it again.

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/l10n/app_localizations_en.dart';
import 'package:mobile/passenger/safety/presentation/rate_screen.dart';
import 'package:mobile/passenger/search/presentation/search_results_screen.dart';
import 'package:mobile/passenger/trips/application/rate_banner_provider.dart';
import 'package:mobile/passenger/trips/data/rate_banner_cache.dart';
import 'package:mobile/passenger/trips/domain/receipt.dart';
import 'package:trosky_api/trosky_api.dart';

import '../safety/reports_helpers.dart';
import 'trips_helpers.dart';

/// Dismissals in memory.
class _Banners extends RateBannerCache {
  final Map<String, DateTime> at = {};

  @override
  Future<void> dismiss(String bookingId, {DateTime? now}) async =>
      at[bookingId] = now ?? DateTime.now();

  @override
  Future<Map<String, DateTime>> allDismissals() async => {...at};
}

BookingResponse _booking({
  BookingStatus status = BookingStatus.completed,
  String fee = '1.00',
}) => BookingResponse(
  id: 'b1',
  bookingReference: 'TS-8KQ2',
  tripId: 't1',
  status: status,
  passengerCount: 2,
  fareAmount: '16.00',
  platformFee: fee,
  totalAmount: '17.00',
  createdAt: DateTime(2026, 10, 15),
  boardingStopName: 'Madina',
  alightingStopName: 'Circle',
  passengers: const [
    BookingPassengerResponse(id: 'p1', seatId: 's3', fullName: 'Ama Mensah'),
  ],
  trip: BookingTripSummaryResponse(
    scheduledDepartureAt: DateTime(2026, 10, 16, 7, 15),
    routeName: 'Madina → Circle',
    originStopName: 'Madina',
    destinationStopName: 'Circle',
    status: TripStatus.completed,
    vehicleRegistrationNumber: 'GR 1234-24',
  ),
);

void main() {
  group('receipt text', () {
    setUpAll(() => initializeDateFormatting('en'));
    final l10n = AppLocalizationsEn();

    test('the trip, what was paid and the reference; no names', () {
      final text = receiptText(l10n, _booking());
      expect(text, contains('TS-8KQ2'));
      expect(text, contains('Madina → Circle'));
      expect(text, contains('Fri 16 Oct 2026, 07:15'));
      expect(text, contains('GR 1234-24'));
      expect(text, contains('Fare, 2 seats: ₵16.00'));
      expect(text, contains('Service fee: ₵1.00'));
      expect(text, contains('Total: ₵17.00'));
      expect(text, isNot(contains('Ama')));
    });

    test('no fee line without a fee; a refund says so', () {
      final text = receiptText(
        l10n,
        _booking(status: BookingStatus.refunded, fee: '0.00'),
      );
      expect(text, isNot(contains('Service fee')));
      expect(text, contains('₵17.00 refunded'));
    });

    test('only for bookings that were paid', () {
      expect(hasReceipt(_booking(status: BookingStatus.confirmed)), isTrue);
      expect(hasReceipt(_booking(status: BookingStatus.refunded)), isTrue);
      expect(hasReceipt(_booking(status: BookingStatus.pending)), isFalse);
      expect(hasReceipt(_booking(status: BookingStatus.expired)), isFalse);
    });
  });

  testWidgets('a completed trip: rate it once, then no second Rate', (
    tester,
  ) async {
    final banners = _Banners();
    await openTrips(
      tester,
      overrides: [
        ...afterTripOn(FakeReports()),
        rateBannerCacheProvider.overrideWithValue(banners),
      ],
      size: const Size(390, 1200),
    );
    await showPast(tester);
    await openBooking(tester, 'Circle', 'Tema');
    await tester.tap(find.text('Rate your trip').last);
    await tester.pumpAndSettle();
    expect(find.byType(RateScreen), findsOneWidget);
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit rating'));
    await tester.pumpAndSettle();
    expect(find.byType(RateScreen), findsNothing);
    expect(find.text('Rate your trip'), findsNothing);
    expect(banners.at, hasLength(1));
  });

  testWidgets('Share receipt sends the PDF, named after the booking', (
    tester,
  ) async {
    final phone = PhoneCalls(tester);
    final world = withHistory();
    final bookings = ScriptedBookings(world)
      ..receiptPdf = Uint8List.fromList('%PDF-1.7 receipt'.codeUnits);
    await openTrips(
      tester,
      world: world,
      overrides: [...afterTripOn(FakeReports()), bookings.provider],
      size: const Size(390, 1200),
    );
    await openBooking(tester, 'Madina', 'Circle');
    await tester.runAsync(() async {
      await tester.tap(find.text('Share receipt'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(phone.files.single, endsWith('receipt-TS-8KQ2.pdf'));
    expect(phone.shared, isEmpty);
  });

  testWidgets('no PDF to be had: Share receipt sends the text', (tester) async {
    final phone = PhoneCalls(tester);
    await openTrips(
      tester,
      overrides: afterTripOn(FakeReports()),
      size: const Size(390, 1200),
    );
    await openBooking(tester, 'Madina', 'Circle');
    // Still ahead: nothing to book again.
    expect(find.text('Book this trip again'), findsNothing);
    await tester.tap(find.text('Share receipt'));
    await tester.pumpAndSettle();
    expect(phone.shared.single, contains('TS-8KQ2'));
    expect(phone.shared.single, contains('Total: ₵17.00'));
  });

  testWidgets('Book this trip again searches the same journey', (tester) async {
    await openTrips(
      tester,
      overrides: afterTripOn(FakeReports()),
      size: const Size(390, 1200),
    );
    await showPast(tester);
    await openBooking(tester, 'Kaneshie', 'Lapaz');
    await tester.tap(find.text('Book this trip again'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchResultsScreen), findsOneWidget);
    expect(find.text('Kaneshie'), findsWidgets);
    expect(find.text('Lapaz'), findsWidgets);
  });

  testWidgets('an unpaid booking has no receipt', (tester) async {
    await openTrips(
      tester,
      overrides: afterTripOn(FakeReports()),
      size: const Size(390, 1200),
    );
    await openBooking(tester, 'Circle', 'Tema');
    expect(find.text('Share receipt'), findsNothing);
    expect(find.text('Get help with this trip'), findsOneWidget);
  });
}
