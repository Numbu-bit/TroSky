// The driver's trips beyond today, and earnings for any week or month
// (decision 67).

import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import 'driver_money_providers.dart';
import 'driver_providers.dart';

/// Midnight of the day [days] after [day].
DateTime dayAfter(DateTime day, [int days = 1]) =>
    DateTime(day.year, day.month, day.day + days);

// ---- lists that load more ---------------------------------------------

/// The rows loaded so far, and whether there are more.
@immutable
class DriverPage<T> {
  const DriverPage({
    required this.items,
    required this.hasMore,
    this.total = 0,
    this.loadingMore = false,
    this.moreFailure,
  });

  final List<T> items;
  final bool hasMore;

  /// How many there are on the server, loaded or not.
  final int total;
  final bool loadingMore;

  /// Why the last "Show more" failed. The rows stay.
  final AppFailure? moreFailure;
}

/// A list screen's rows, a page at a time.
abstract class DriverPageNotifier<T>
    extends AsyncNotifier<Result<DriverPage<T>>> {
  static const int pageSize = 20;

  /// Called when the list starts again from its first page.
  void reset();

  /// The next rows. Each call continues where the last one that succeeded
  /// stopped.
  Future<Result<({List<T> items, bool hasMore, int total})>> next();

  Object idOf(T item);

  @override
  Future<Result<DriverPage<T>>> build() async {
    ref.watch(driverAccountProvider);
    reset();
    return (await next()).map(
      (page) => DriverPage(
        items: page.items,
        hasMore: page.hasMore,
        total: page.total,
      ),
    );
  }

  Future<void> loadMore() async {
    final page = state.value?.valueOrNull;
    if (state.isLoading || page == null || !page.hasMore || page.loadingMore) {
      return;
    }
    final loading = AsyncData<Result<DriverPage<T>>>(
      Ok(
        DriverPage(
          items: page.items,
          hasMore: true,
          total: page.total,
          loadingMore: true,
        ),
      ),
    );
    state = loading;
    final more = await next();
    // Refreshed or left meanwhile: these rows belong to the old list.
    if (!ref.mounted || !identical(state, loading)) return;
    state = AsyncData(
      Ok(switch (more) {
        // A trip added or finished meanwhile shifts the pages: a row may
        // come twice.
        Ok(:final value) => DriverPage(
          items: [
            ...page.items,
            for (final item in value.items)
              if (!page.items.any((seen) => idOf(seen) == idOf(item))) item,
          ],
          hasMore: value.hasMore,
          total: value.total,
        ),
        Err(:final failure) => DriverPage(
          items: page.items,
          hasMore: true,
          total: page.total,
          moreFailure: failure,
        ),
      }),
    );
  }
}

// ---- trips ------------------------------------------------------------

enum DriverTripsList { upcoming, past }

/// The driver's trips after today ([DriverTripsList.upcoming], soonest
/// first) or finished and cancelled ([DriverTripsList.past], latest first).
final driverTripsListProvider = AsyncNotifierProvider.autoDispose
    .family<
      DriverTripsListNotifier,
      Result<DriverPage<DriverTripSummary>>,
      DriverTripsList
    >(DriverTripsListNotifier.new, retry: noRetry);

/// `GET /drivers/me/trips` sorts by departure, soonest first, and takes one
/// day at most, so Past is read from the end of the list and Upcoming skips
/// scheduled trips of earlier days that never ran.
class DriverTripsListNotifier extends DriverPageNotifier<DriverTripSummary> {
  DriverTripsListNotifier(this.list);

  final DriverTripsList list;

  /// Upcoming: the next row to read. Past: the row after the next one to
  /// read, null before the total is known.
  int _from = 0;
  int? _before;

  /// The most calls one "Show more" makes when whole pages are skipped.
  static const int _maxCalls = 5;

  @override
  void reset() {
    _from = 0;
    _before = null;
  }

  @override
  Object idOf(DriverTripSummary item) => item.tripId;

  @override
  Future<Result<({List<DriverTripSummary> items, bool hasMore, int total})>>
  next() => switch (list) {
    DriverTripsList.upcoming => _upcoming(),
    DriverTripsList.past => _past(),
  };

  Future<Result<({List<DriverTripSummary> items, bool hasMore, int total})>>
  _upcoming() async {
    final repo = ref.read(driverTripRepositoryProvider);
    final tomorrow = dayAfter(ref.read(clockProvider)());
    for (var call = 1; ; call++) {
      final result = await repo.myTrips(
        statuses: const [TripStatus.scheduled],
        limit: DriverPageNotifier.pageSize,
        offset: _from,
      );
      switch (result) {
        case Err(:final failure):
          return Err(failure);
        case Ok(:final value):
          _from += value.items.length;
          final items = [
            for (final trip in value.items)
              if (!trip.scheduledDepartureAt.toLocal().isBefore(tomorrow)) trip,
          ];
          final hasMore = value.items.isNotEmpty && _from < value.total;
          if (items.isNotEmpty || !hasMore || call == _maxCalls) {
            return Ok((items: items, hasMore: hasMore, total: value.total));
          }
      }
    }
  }

  Future<Result<({List<DriverTripSummary> items, bool hasMore, int total})>>
  _past() async {
    const statuses = [TripStatus.completed, TripStatus.cancelled];
    final repo = ref.read(driverTripRepositoryProvider);
    if (_before == null) {
      final count = await repo.myTrips(statuses: statuses, limit: 1);
      if (count case Err(:final failure)) return Err(failure);
      _before = count.valueOrNull!.total;
    }
    final before = _before!;
    if (before == 0) return const Ok((items: [], hasMore: false, total: 0));
    final offset = math.max(0, before - DriverPageNotifier.pageSize);
    final result = await repo.myTrips(
      statuses: statuses,
      limit: before - offset,
      offset: offset,
    );
    return result.map((page) {
      _before = offset;
      return (
        items: page.items.reversed.toList(),
        hasMore: offset > 0,
        total: page.total,
      );
    });
  }
}

/// [tripId] as today's list, or a list under this screen, knows it: for the
/// route and time in a trip's or its receipts' header.
DriverTripSummary? knownDriverTrip(WidgetRef ref, String tripId) {
  final today = ref.watch(driverTodayTripsProvider).value?.valueOrNull?.items;
  for (final trip in today ?? const <DriverTripSummary>[]) {
    if (trip.tripId == tripId) return trip;
  }
  for (final list in DriverTripsList.values) {
    final provider = driverTripsListProvider(list);
    if (!ref.exists(provider)) continue;
    final items = ref.read(provider).value?.valueOrNull?.items;
    for (final trip in items ?? const <DriverTripSummary>[]) {
      if (trip.tripId == tripId) return trip;
    }
  }
  return null;
}

// ---- earnings ---------------------------------------------------------

enum EarningsRangeKind { week, month }

/// One week (from Monday) or calendar month.
@immutable
class EarningsRange {
  const EarningsRange._(this.kind, this.start);

  factory EarningsRange.containing(EarningsRangeKind kind, DateTime day) =>
      EarningsRange._(kind, switch (kind) {
        EarningsRangeKind.week => weekStart(day),
        EarningsRangeKind.month => DateTime(day.year, day.month),
      });

  final EarningsRangeKind kind;
  final DateTime start;

  /// Its last day.
  DateTime get end => switch (kind) {
    EarningsRangeKind.week => dayAfter(start, 6),
    EarningsRangeKind.month => DateTime(start.year, start.month + 1, 0),
  };

  EarningsRange get previous =>
      EarningsRange.containing(kind, dayAfter(start, -1));
  EarningsRange get next => EarningsRange.containing(kind, dayAfter(end));

  bool contains(DateTime day) =>
      !day.isBefore(start) && day.isBefore(dayAfter(end));

  /// The last day to ask the server for: never a day still to come.
  DateTime lastDay(DateTime now) => contains(now) ? dayAfter(now, 0) : end;

  @override
  bool operator ==(Object other) =>
      other is EarningsRange && other.kind == kind && other.start == start;

  @override
  int get hashCode => Object.hash(kind, start);
}

/// Earnings per day in a range.
final driverEarningsRangeProvider = FutureProvider.autoDispose
    .family<Result<EarningsSummaryResponse>, EarningsRange>((ref, range) {
      ref.watch(driverAccountProvider);
      return ref
          .read(driverTripRepositoryProvider)
          .earnings(
            period: EarningsPeriod.day,
            from: range.start,
            to: range.lastDay(ref.read(clockProvider)()),
          );
    }, retry: noRetry);

/// What each trip in a range earned, latest first.
final driverEarningsRangeTripsProvider = AsyncNotifierProvider.autoDispose
    .family<
      EarningsRangeTripsNotifier,
      Result<DriverPage<EarningsTripResponse>>,
      EarningsRange
    >(EarningsRangeTripsNotifier.new, retry: noRetry);

class EarningsRangeTripsNotifier
    extends DriverPageNotifier<EarningsTripResponse> {
  EarningsRangeTripsNotifier(this.range);

  final EarningsRange range;
  int _from = 0;

  @override
  void reset() => _from = 0;

  @override
  Object idOf(EarningsTripResponse item) => item.tripId;

  @override
  Future<Result<({List<EarningsTripResponse> items, bool hasMore, int total})>>
  next() async {
    final result = await ref
        .read(driverTripRepositoryProvider)
        .earningsTrips(
          from: range.start,
          to: range.lastDay(ref.read(clockProvider)()),
          limit: DriverPageNotifier.pageSize,
          offset: _from,
        );
    return result.map((page) {
      _from += page.items.length;
      return (
        items: page.items,
        hasMore: page.items.isNotEmpty && _from < page.total,
        total: page.total,
      );
    });
  }
}

/// A bar of the chart: some days of a range and what they earned.
@immutable
class EarningsBar {
  const EarningsBar({
    required this.first,
    required this.last,
    required this.pesewas,
  });

  final DateTime first;
  final DateTime last;
  final int pesewas;
}

/// [range]'s chart: a bar per day for a week, and per seven days of the
/// month (1–7, 8–14, …) for a month.
List<EarningsBar> earningsBars(
  EarningsRange range,
  List<EarningsBucketResponse> days,
) {
  final step = range.kind == EarningsRangeKind.week ? 1 : 7;
  final bars = <EarningsBar>[];
  for (
    var first = range.start;
    !first.isAfter(range.end);
    first = dayAfter(first, step)
  ) {
    final wanted = dayAfter(first, step - 1);
    final last = wanted.isAfter(range.end) ? range.end : wanted;
    var pesewas = 0;
    for (final day in days) {
      final start = day.start.toLocal();
      if (!start.isBefore(first) && start.isBefore(dayAfter(last))) {
        pesewas += toPesewas(day.total) ?? 0;
      }
    }
    bars.add(EarningsBar(first: first, last: last, pesewas: pesewas));
  }
  return bars;
}

// ---- statement --------------------------------------------------------

/// The most trips a statement lists: far more than one month holds.
const int _statementMaxPages = 20;

/// Every trip of [range], for its statement.
Future<Result<List<EarningsTripResponse>>> statementTrips(
  DriverTripRepository repo,
  EarningsRange range,
  DateTime now,
) async {
  const limit = 100;
  final trips = <String, EarningsTripResponse>{};
  var offset = 0;
  for (var page = 0; page < _statementMaxPages; page++) {
    final result = await repo.earningsTrips(
      from: range.start,
      to: range.lastDay(now),
      limit: limit,
      offset: offset,
    );
    switch (result) {
      case Err(:final failure):
        return Err(failure);
      case Ok(:final value):
        for (final trip in value.items) {
          trips[trip.tripId] = trip;
        }
        offset += value.items.length;
        if (value.items.isEmpty || offset >= value.total) break;
        continue;
    }
    break;
  }
  return Ok(trips.values.toList());
}

/// The statement as CSV, oldest trip first. No passenger names or phones:
/// a driver may send it to a bank or a vehicle owner.
Uint8List statementCsv(EarningsRange range, List<EarningsTripResponse> trips) {
  final day = DateFormat('yyyy-MM-dd', 'en');
  final time = DateFormat('HH:mm', 'en');
  final rows = <List<String>>[
    ['Date', 'Time', 'From', 'To', 'Passengers', 'Earned (GHS)'],
    for (final trip in [
      ...trips,
    ]..sort((a, b) => a.departureAt.compareTo(b.departureAt)))
      [
        day.format(trip.departureAt.toLocal()),
        time.format(trip.departureAt.toLocal()),
        trip.originStopName,
        trip.destinationStopName,
        '${trip.passengers}',
        trip.amount,
      ],
    [
      'Total',
      '',
      '',
      '',
      '${trips.fold(0, (sum, trip) => sum + trip.passengers)}',
      fromPesewas(
        trips.fold(0, (sum, trip) => sum + (toPesewas(trip.amount) ?? 0)),
      ),
    ],
  ];
  final text = rows.map((row) => row.map(_csvCell).join(',')).join('\r\n');
  // The byte order mark makes Excel read the names as UTF-8.
  return Uint8List.fromList(utf8.encode('\uFEFF$text\r\n'));
}

/// A name of a stop is typed by staff: quoted, and never run as a formula
/// by the spreadsheet that opens the file.
String _csvCell(String value) {
  final safe = RegExp(r'^[=+\-@\t\r]').hasMatch(value) ? "'$value" : value;
  return RegExp('[",\r\n]').hasMatch(safe)
      ? '"${safe.replaceAll('"', '""')}"'
      : safe;
}

String statementFileName(EarningsRange range) {
  final day = DateFormat('yyyy-MM-dd', 'en');
  return 'trosky-earnings-${day.format(range.start)}'
      '-to-${day.format(range.end)}.csv';
}
