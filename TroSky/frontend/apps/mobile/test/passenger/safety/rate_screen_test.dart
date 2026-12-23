// Widget tests for P-14 Rate.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/safety/domain/safety_args.dart';
import 'package:mobile/passenger/safety/presentation/rate_screen.dart';
import 'package:mobile/passenger/trips/application/rate_banner_provider.dart';
import 'package:mobile/passenger/trips/data/rate_banner_cache.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

/// The trip names no driver.
class _FakeRoutes implements RouteRepository {
  @override
  Future<Result<TripDetailResponse>> trip(String tripId) async =>
      const Err(NetworkFailure());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBanners extends RateBannerCache {
  final ratedIds = <String>[];

  @override
  Future<void> rated(String bookingId, {DateTime? now}) async =>
      ratedIds.add(bookingId);

  @override
  Future<Map<String, DateTime>> allDismissals() async => {};
}

class _FakeBookings implements BookingRepository {
  final List<(String, RateBookingRequest)> ratings = [];
  AppFailure? failure;

  @override
  Future<Result<RatingResponse>> rate(
    String bookingId,
    RateBookingRequest request,
  ) async {
    ratings.add((bookingId, request));
    if (failure case final failure?) return Err(failure);
    return Ok(
      RatingResponse(
        id: 'r1',
        bookingId: bookingId,
        tripId: 't1',
        score: request.score,
        comment: request.comment,
        createdAt: DateTime.utc(2026, 11, 18),
      ),
    );
  }

  // Unused for this test.
  @override
  Future<Result<BookingResponse>> create(
    BookingCreateRequest request, {
    required String idempotencyKey,
  }) async => const Err(NetworkFailure());
  @override
  Future<Result<Paginated<BookingResponse>>> list({
    List<BookingStatus>? statuses,
    bool? upcoming,
    int limit = 20,
    int offset = 0,
  }) async => const Err(NetworkFailure());
  @override
  Future<Result<BookingSummaryResponse>> summary({String? month}) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<BookingResponse>> get(String bookingId) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<BookingResponse>> cancel(
    String bookingId, {
    CancelReason? reason,
  }) async => const Err(NetworkFailure());
  @override
  Future<Result<RatingResponse>> getRating(String bookingId) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<TripShareLinkResponse>> mintShareLink(String bookingId) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<void>> revokeShareLinks(String bookingId) async =>
      const Err(NetworkFailure());
  @override
  Future<Result<Uint8List>> receipt(String bookingId) async =>
      const Err(NetworkFailure());
}

class _Tel implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

BookingResponse _booking() => BookingResponse(
  id: 'b1',
  bookingReference: 'TRK-TEST',
  tripId: 't1',
  status: BookingStatus.completed,
  passengerCount: 1,
  fareAmount: '12.00',
  platformFee: '0.00',
  totalAmount: '12.00',
  createdAt: DateTime.utc(2026, 11, 18),
  passengers: const [
    BookingPassengerResponse(id: 'p1', seatId: '4', fullName: 'Kofi'),
  ],
  trip: BookingTripSummaryResponse(
    scheduledDepartureAt: DateTime.utc(2026, 11, 18, 8),
    routeName: 'Madina → Circle',
    originStopName: 'Madina',
    destinationStopName: 'Circle',
    status: TripStatus.completed,
  ),
);

Widget _host({
  required BookingRepository bookings,
  required TelemetryService tel,
  _FakeBanners? banners,
}) => ProviderScope(
  overrides: [
    bookingRepositoryProvider.overrideWithValue(bookings),
    telemetryProvider.overrideWithValue(tel),
    routeRepositoryProvider.overrideWithValue(_FakeRoutes()),
    rateBannerCacheProvider.overrideWithValue(banners ?? _FakeBanners()),
  ],
  child: MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: const [Locale('en')],
    home: RateScreen(args: RateArgs(booking: _booking())),
  ),
);

void main() {
  testWidgets(
    'submit is disabled until a star is tapped; tapping star 4 picks 1–4',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bookings = _FakeBookings();
      final tel = _Tel();
      await tester.pumpWidget(_host(bookings: bookings, tel: tel));
      await tester.pumpAndSettle();
      // Submit while 0 stars -> no call.
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();
      expect(bookings.ratings, isEmpty);
      // Tap the 4th star.
      final stars = find.byIcon(Icons.star_border);
      expect(stars, findsNWidgets(5));
      await tester.tap(stars.at(3));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.star), findsNWidgets(4));
      // Submit with 4 stars.
      await tester.tap(find.text('Submit rating'));
      await tester.pumpAndSettle();
      expect(bookings.ratings.length, 1);
      expect(bookings.ratings.single.$2.score, 4);
    },
  );

  testWidgets('the details are optional, and a second tap takes one back', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bookings = _FakeBookings();
    final banners = _FakeBanners();
    await tester.pumpWidget(
      _host(bookings: bookings, tel: _Tel(), banners: banners),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rate the details (optional)'), findsNothing);
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cleanliness, 2 stars'));
    await tester.tap(find.byTooltip('On time, 4 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('On time, 4 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit rating'));
    await tester.pumpAndSettle();
    final sent = bookings.ratings.single.$2;
    expect(sent.score, 5);
    expect(sent.cleanliness, 2);
    expect(sent.timeliness, isNull);
    expect(sent.safety, isNull);
    expect(banners.ratedIds, ['b1']);
  });

  testWidgets('rated before: says so, and its banner goes', (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final banners = _FakeBanners();
    await tester.pumpWidget(
      _host(
        bookings: _FakeBookings()
          ..failure = const ConflictFailure(code: 'ALREADY_RATED', message: ''),
        tel: _Tel(),
        banners: banners,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit rating'));
    await tester.pumpAndSettle();
    expect(find.text("You've already rated this trip."), findsOneWidget);
    expect(banners.ratedIds, ['b1']);
  });

  testWidgets('a trip not closed yet: says so, and can be rated later', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final banners = _FakeBanners();
    await tester.pumpWidget(
      _host(
        bookings: _FakeBookings()
          ..failure = const ConflictFailure(
            code: 'BOOKING_NOT_COMPLETED',
            message: '',
          ),
        tel: _Tel(),
        banners: banners,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('5 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit rating'));
    await tester.pumpAndSettle();
    expect(find.textContaining("hasn't been closed yet"), findsOneWidget);
    expect(find.byType(RateScreen), findsOneWidget);
    expect(banners.ratedIds, isEmpty);
  });
}
