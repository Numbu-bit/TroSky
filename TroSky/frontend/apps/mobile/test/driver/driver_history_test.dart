// The driver's upcoming and past trips, earnings by week or month, and the
// statement (decision 67).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mobile/app/app_providers.dart';
import 'package:mobile/driver/application/driver_history.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/driver_trips_screen.dart';
import 'package:mobile/driver/presentation/earnings_screen.dart';
import 'package:mobile/driver/presentation/trip_receipts_screen.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'driver_money_requests_test.dart' show reveal;
import 'driver_screens_test.dart' show openDriverHome, settle;

/// Wednesday 16 December 2026.
final _now = DateTime(2026, 12, 16, 10);

DriverTripSummary _trip(int n, DateTime at, TripStatus status) =>
    DriverTripSummary(
      tripId: 'trip-$n',
      routeId: 'r',
      routeName: 'Madina – Circle',
      originStopName: 'Madina',
      destinationStopName: 'Circle',
      scheduledDepartureAt: at,
      status: status,
      seatsTotal: 14,
      seatsBooked: 5,
      boardedCount: 0,
    );

/// The server's list: sorted by departure, narrowed by status, paged.
class _Repo implements DriverTripRepository {
  _Repo(this.trips);

  List<DriverTripSummary> trips;
  AppFailure? failure;
  final calls = <(int offset, int limit)>[];

  @override
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) async {
    calls.add((offset, limit));
    if (failure case final failure?) return Err(failure);
    final all = [
      for (final t in trips)
        if (statuses!.contains(t.status) &&
            (from == null || !t.scheduledDepartureAt.isBefore(from)) &&
            (to == null || t.scheduledDepartureAt.isBefore(dayAfter(to))))
          t,
    ]..sort((a, b) => a.scheduledDepartureAt.compareTo(b.scheduledDepartureAt));
    if (latestFirst) all.setAll(0, all.reversed.toList());
    return Ok(
      Paginated(
        items: all.skip(offset).take(limit).toList(),
        total: all.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ProviderContainer _container(_Repo repo) {
  final container = ProviderContainer(
    overrides: [
      driverTripRepositoryProvider.overrideWithValue(repo),
      driverAccountProvider.overrideWithValue('driver'),
      clockProvider.overrideWithValue(() => _now),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('past trips', () {
    final provider = driverTripsListProvider(DriverTripsList.past);
    List<DriverTripSummary> days(int count) => [
      for (var i = 1; i <= count; i++)
        _trip(
          i,
          _now.subtract(Duration(days: i)),
          i.isEven ? TripStatus.completed : TripStatus.cancelled,
        ),
    ];

    test('latest first, page by page, to the very first one', () async {
      final container = _container(_Repo(days(45)));
      container.listen(provider, (_, _) {});
      var page = (await container.read(provider.future)).valueOrNull!;
      expect(page.items.first.tripId, 'trip-1');
      expect(page.items, hasLength(20));
      expect(page.hasMore, isTrue);

      await container.read(provider.notifier).loadMore();
      await container.read(provider.notifier).loadMore();
      page = container.read(provider).value!.valueOrNull!;
      expect(page.items.map((t) => t.tripId), [
        for (var i = 1; i <= 45; i++) 'trip-$i',
      ]);
      expect(page.hasMore, isFalse);
    });

    test('none: asks once, shows an empty list', () async {
      final repo = _Repo([]);
      final container = _container(repo);
      container.listen(provider, (_, _) {});
      final page = (await container.read(provider.future)).valueOrNull!;
      expect(page.items, isEmpty);
      expect(page.hasMore, isFalse);
      expect(repo.calls, hasLength(1));
    });

    test('a failed "Show more" keeps the rows, and the next try continues '
        'from the same place', () async {
      final repo = _Repo(days(30));
      final container = _container(repo);
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
      repo.failure = const NetworkFailure();
      await container.read(provider.notifier).loadMore();
      var page = container.read(provider).value!.valueOrNull!;
      expect(page.items, hasLength(20));
      expect(page.moreFailure, isA<NetworkFailure>());

      repo.failure = null;
      await container.read(provider.notifier).loadMore();
      page = container.read(provider).value!.valueOrNull!;
      expect(page.items, hasLength(30));
      expect(page.moreFailure, isNull);
    });

    test('a refresh during "Show more" wins', () async {
      final container = _container(_Repo(days(45)));
      container.listen(provider, (_, _) {});
      await container.read(provider.future);
      final more = container.read(provider.notifier).loadMore();
      container.invalidate(provider);
      await container.read(provider.future);
      await more;
      final page = container.read(provider).value!.valueOrNull!;
      expect(page.items.first.tripId, 'trip-1');
      expect(
        page.items.map((t) => t.tripId).toSet(),
        hasLength(page.items.length),
      );
      expect(page.loadingMore, isFalse);

      // The late answer didn't move the new list on: no page is skipped.
      await container.read(provider.notifier).loadMore();
      await container.read(provider.notifier).loadMore();
      expect(
        container.read(provider).value!.valueOrNull!.items.map((t) => t.tripId),
        [for (var i = 1; i <= 45; i++) 'trip-$i'],
      );
    });
  });

  test(
    'past trips by status and day, both days included; cleared again',
    () async {
      final provider = driverTripsListProvider(DriverTripsList.past);
      final container = _container(
        _Repo([
          for (var i = 1; i <= 6; i++)
            _trip(
              i,
              _now.subtract(Duration(days: i)),
              i.isEven ? TripStatus.completed : TripStatus.cancelled,
            ),
        ]),
      );
      container.listen(provider, (_, _) {});
      Future<List<String>> shown() async => [
        for (final trip in (await container.read(
          provider.future,
        )).valueOrNull!.items)
          trip.tripId,
      ];
      final filter = container.read(driverHistoryFilterProvider.notifier);
      filter.status(TripStatus.completed);
      expect(await shown(), ['trip-2', 'trip-4', 'trip-6']);
      filter.dates(DateTime(2026, 12, 12), DateTime(2026, 12, 14));
      expect(await shown(), ['trip-2', 'trip-4']);
      filter.status(null);
      expect(await shown(), ['trip-2', 'trip-3', 'trip-4']);
      filter.dates(null, null);
      expect(await shown(), hasLength(6));
    },
  );

  test('upcoming: only trips after today; old ones that never ran are '
      'skipped', () async {
    final provider = driverTripsListProvider(DriverTripsList.upcoming);
    final container = _container(
      _Repo([
        for (var i = 1; i <= 25; i++)
          _trip(i, _now.subtract(Duration(days: i)), TripStatus.scheduled),
        _trip(50, _now.add(const Duration(hours: 5)), TripStatus.scheduled),
        _trip(51, DateTime(2026, 12, 17, 6), TripStatus.scheduled),
        _trip(52, DateTime(2026, 12, 18, 6), TripStatus.scheduled),
      ]),
    );
    container.listen(provider, (_, _) {});
    final page = (await container.read(provider.future)).valueOrNull!;
    expect(page.items.map((t) => t.tripId), ['trip-51', 'trip-52']);
    expect(page.hasMore, isFalse);
  });

  group('earnings ranges', () {
    test('weeks run Monday to Sunday, across a new year', () {
      final week = EarningsRange.containing(
        EarningsRangeKind.week,
        DateTime(2027, 1, 1, 9),
      );
      expect(week.start, DateTime(2026, 12, 28));
      expect(week.end, DateTime(2027, 1, 3));
      expect(week.previous.end, DateTime(2026, 12, 27));
      expect(week.previous.next, week);
    });

    test('months, February included; today is the last day asked for', () {
      final month = EarningsRange.containing(EarningsRangeKind.month, _now);
      expect(month.lastDay(_now), DateTime(2026, 12, 16));
      expect(month.previous.lastDay(_now), DateTime(2026, 11, 30));
      expect(
        EarningsRange.containing(
          EarningsRangeKind.month,
          DateTime(2027, 2, 9),
        ).end,
        DateTime(2027, 2, 28),
      );
    });

    test('a month has a bar per seven days; the bars add up exactly', () {
      final month = EarningsRange.containing(EarningsRangeKind.month, _now);
      final bars = earningsBars(month, [
        for (var d = 1; d <= 31; d++)
          EarningsBucketResponse(
            start: DateTime(2026, 12, d),
            total: '0.10',
            tripsCount: 1,
          ),
      ]);
      expect(bars.map((b) => b.pesewas), [70, 70, 70, 70, 30]);
      expect(bars.last.last, DateTime(2026, 12, 31));
    });
  });

  setUpAll(() => initializeDateFormatting('en'));

  test('the statement: oldest first, a total, no formulas', () {
    EarningsTripResponse trip(int day, String from, String amount) =>
        EarningsTripResponse(
          tripId: 't$day',
          routeName: 'r',
          originStopName: from,
          destinationStopName: 'Circle, Accra',
          departureAt: DateTime(2026, 12, day, 7, 30),
          passengers: 6,
          amount: amount,
        );
    final range = EarningsRange.containing(EarningsRangeKind.week, _now);
    final csv = utf8.decode(
      statementCsv(range, [
        trip(16, '=HYPERLINK("x")', '10.10'),
        trip(14, 'Madina', '0.20'),
      ]),
    );
    expect(const LineSplitter().convert(csv.replaceFirst('\uFEFF', '')), [
      'Date,Time,From,To,Passengers,Earned (GHS)',
      '2026-12-14,07:30,Madina,"Circle, Accra",6,0.20',
      '2026-12-16,07:30,"\'=HYPERLINK(""x"")","Circle, Accra",6,10.10',
      'Total,,,,12,10.30',
    ]);
    expect(
      statementFileName(range),
      'trosky-earnings-2026-12-14-to-2026-12-20.csv',
    );
  });

  testWidgets('Trips tab: Upcoming names the day and opens the trip; Past '
      'opens the receipts', (tester) async {
    await openDriverHome(tester, now: _now);
    await tester.tap(find.text('Trips'));
    await settle(tester);
    await tester.tap(find.text('Upcoming'));
    await settle(tester);
    expect(find.textContaining('Thu 17 Dec'), findsOneWidget);
    await tester.tap(find.textContaining('Thu 17 Dec'));
    await settle(tester);
    expect(find.byType(ActiveTripScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await settle(tester);

    await tester.tap(find.text('Past'));
    await settle(tester);
    // The filter, and the trip.
    expect(find.text('Cancelled'), findsNWidgets(2));
    await reveal(tester, find.text('Show more'), DriverTripsScreen);
    await tester.ensureVisible(find.text('Show more'));
    await tester.pump();
    await tester.tap(find.text('Show more'));
    await settle(tester);
    await reveal(tester, find.textContaining('22 Nov'), DriverTripsScreen);
    await tester.ensureVisible(find.textContaining('22 Nov'));
    await tester.pump();
    await tester.tap(find.textContaining('22 Nov'));
    await settle(tester);
    expect(find.byType(TripReceiptsScreen), findsOneWidget);
    expect(find.textContaining('22 Nov'), findsWidgets);
  });

  testWidgets('Earnings: go back a week, switch to the month, share the '
      'statement; fits large text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final shared = <ShareParams>[];
    await openDriverHome(
      tester,
      now: _now,
      overrides: [
        earningsShareProvider.overrideWithValue((params) async {
          shared.add(params);
        }),
      ],
    );
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
    expect(find.text('This Week'), findsWidgets);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Later'),
              matching: find.byType(IconButton),
            ),
          )
          .onPressed,
      isNull,
    );

    await tester.tap(find.byTooltip('Earlier'));
    await settle(tester);
    expect(find.text('This Week'), findsNothing);
    expect(find.textContaining('Dec 7 – Dec 13'), findsWidgets);

    await tester.tap(find.text('Month'));
    await settle(tester);
    expect(find.textContaining('December 2026'), findsWidgets);
    await reveal(tester, find.text('Share statement'), EarningsScreen);
    await tester.ensureVisible(find.text('Share statement'));
    await tester.pump();
    await tester.tap(find.text('Share statement'));
    await settle(tester);
    expect(shared.single.fileNameOverrides, [
      'trosky-earnings-2026-12-01-to-2026-12-31.csv',
    ]);
    expect(tester.takeException(), isNull);
  });
}
