import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';
import '../../home/application/home_providers.dart';
import '../data/search_history_store.dart';
import '../domain/journey.dart';
import '../domain/known_place.dart';

part 'search_providers.g.dart';

/// Wait this long after the last keystroke before searching stops.
const Duration stopSearchDebounce = Duration(milliseconds: 300);

/// Stop names are searched from this many characters (the backend's
/// minimum).
const int stopSearchMinLength = 2;

/// Trips per page of results.
const int tripsPageSize = 20;

/// On the web, in memory only: recent searches say where someone went, and a
/// browser may be shared (WEB.md).
@Riverpod(keepAlive: true)
SearchHistoryStore searchHistoryStore(Ref ref) => kIsWeb
    ? InMemorySearchHistoryStore()
    : SharedPreferencesSearchHistoryStore(SharedPreferencesAsync());

/// The last [SearchHistoryStore.max] searches, newest first.
@Riverpod(keepAlive: true)
class SearchHistory extends _$SearchHistory {
  @override
  Future<List<RecentSearch>> build() =>
      ref.watch(searchHistoryStoreProvider).read();

  /// Puts [search] first, without repeats.
  Future<void> add(RecentSearch search) async {
    final current = await future;
    final next = [
      search,
      ...current.where((s) => s != search),
    ].take(SearchHistoryStore.max).toList();
    state = AsyncData(next);
    await ref.read(searchHistoryStoreProvider).write(next);
  }
}

/// Stops whose name contains [query] (`GET /stops?q=`). The backend matches
/// the text letter by letter, so when it finds none and the app knows the
/// place meant ("Madina, Accra", "Nkrumah Circle"), the place's own names are
/// tried too: a real stop there always wins over the nearest ones.
Future<Result<List<StopResponse>>> searchStopsByName(
  RouteRepository routes,
  String query, {
  int limit = 20,
}) async {
  final typed = await routes.searchStops(query, limit: limit);
  if (typed.valueOrNull?.isNotEmpty ?? true) return typed;
  final place = findKnownPlace(query);
  for (final name in [?place?.name, ...?place?.otherNames]) {
    if (name.length < stopSearchMinLength) continue;
    final found = await routes.searchStops(name, limit: limit);
    if (found case Ok(:final value)) {
      // Whole words only: "La" is also in Lapaz.
      final word = RegExp(
        '(^|[^a-z0-9])${RegExp.escape(name.toLowerCase())}(\$|[^a-z0-9])',
      );
      final stops = [
        for (final s in value)
          if (word.hasMatch(s.name.toLowerCase())) s,
      ];
      if (stops.isNotEmpty) return Ok(stops);
    } else {
      return found;
    }
  }
  return typed;
}

/// The stops [query] finds ([searchStopsByName]). The screen waits
/// [stopSearchDebounce] before asking.
@Riverpod(retry: noRetry)
Future<List<StopResponse>> stopSearch(Ref ref, String query) async =>
    switch (await searchStopsByName(ref.read(routeRepositoryProvider), query)) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };

/// How far from a place without a stop the nearest ones are looked for: the
/// most `GET /stops/nearby` allows.
const int placeStopsRadiusM = 20000;

/// The stops closest to [place], nearest first, for a place TroSky doesn't
/// stop at. Empty when none is within [placeStopsRadiusM].
@Riverpod(retry: noRetry)
Future<List<NearbyStopResponse>> stopsNearPlace(
  Ref ref,
  KnownPlace place,
) async => switch (await ref
    .read(routeRepositoryProvider)
    .nearbyStops(
      latitude: place.latitude,
      longitude: place.longitude,
      radiusM: placeStopsRadiusM,
      limit: 3,
    )) {
  Ok(:final value) => value,
  Err(:final failure) => throw failure,
};

/// Stops within walking distance of the passenger, to choose a pickup.
@Riverpod(retry: noRetry)
Future<List<NearbyStopResponse>> nearbyStopList(Ref ref) async {
  final position = ref.watch(
    locationControllerProvider.select((s) => s.position),
  );
  if (position == null) return const [];
  final result = await ref
      .read(routeRepositoryProvider)
      .nearbyStops(
        latitude: position.latitude,
        longitude: position.longitude,
        limit: 5,
      );
  return switch (result) {
    Ok(:final value) => value,
    Err(:final failure) => throw failure,
  };
}

/// A search with the order and filter its results come in (decision 22).
/// The backend sorts and filters, across every page.
@immutable
class ResultsRequest {
  const ResultsRequest(
    this.search, {
    this.sort = SearchSort.departure,
    this.minibusOnly = false,
  });

  final JourneySearch search;
  final SearchSort sort;
  final bool minibusOnly;

  ResultsRequest copyWith({
    JourneySearch? search,
    SearchSort? sort,
    bool? minibusOnly,
  }) => ResultsRequest(
    search ?? this.search,
    sort: sort ?? this.sort,
    minibusOnly: minibusOnly ?? this.minibusOnly,
  );

  @override
  bool operator ==(Object other) =>
      other is ResultsRequest &&
      other.search == search &&
      other.sort == sort &&
      other.minibusOnly == minibusOnly;

  @override
  int get hashCode => Object.hash(search, sort, minibusOnly);
}

/// The phone gave no position for a "Current location" search.
class LocationUnavailable implements Exception {
  const LocationUnavailable();
}

/// The loaded part of a search's results.
@immutable
class TripResults {
  const TripResults({
    required this.trips,
    required this.total,
    this.loadingMore = false,
    this.loadMoreError,
  });

  /// In the backend's order ([ResultsRequest.sort]; vehicles that passed
  /// the pickup last).
  final List<TripSearchResultResponse> trips;
  final int total;
  final bool loadingMore;
  final AppFailure? loadMoreError;

  bool get hasMore => trips.length < total;

  TripResults copyWith({bool? loadingMore, AppFailure? loadMoreError}) =>
      TripResults(
        trips: trips,
        total: total,
        loadingMore: loadingMore ?? this.loadingMore,
        loadMoreError: loadMoreError,
      );
}

/// The results of a [ResultsRequest] (`GET /trips/search`), a page at a
/// time.
///
/// Fails with an [AppFailure] (e.g. 422 `NO_PICKUP_NEARBY`) or
/// [LocationUnavailable].
@Riverpod(retry: noRetry)
class TripResultsController extends _$TripResultsController {
  late TripSearchQuery _query;

  @override
  Future<TripResults> build(ResultsRequest request) async {
    _query = await _queryFor(request);
    final result = await ref.read(routeRepositoryProvider).searchTrips(_query);
    return switch (result) {
      Ok(:final value) => TripResults(trips: value.items, total: value.total),
      Err(:final failure) => throw failure,
    };
  }

  /// The next page, after the loaded ones. A failure stays on the state
  /// ([TripResults.loadMoreError]); calling again retries.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    final result = await ref
        .read(routeRepositoryProvider)
        .searchTrips(_query.copyWith(offset: current.trips.length));
    // A refresh meanwhile started over: this page belongs to the old list.
    if (!ref.mounted || !identical(state.value?.trips, current.trips)) return;
    state = AsyncData(switch (result) {
      Ok(:final value) => TripResults(
        trips: [...current.trips, ...value.items],
        total: value.total,
      ),
      Err(:final failure) => current.copyWith(loadMoreError: failure),
    });
  }

  Future<TripSearchQuery> _queryFor(ResultsRequest request) async {
    final search = request.search;
    final at = (search.when.at ?? ref.read(clockProvider)()).toUtc();
    double? latitude;
    double? longitude;
    String? originStopId;
    switch (search.origin) {
      case StopOrigin(:final stop):
        originStopId = stop.id;
      case CurrentLocationOrigin():
        var position = ref.read(locationControllerProvider).position;
        if (position == null) {
          await ref.read(locationControllerProvider.notifier).locate();
          position = ref.read(locationControllerProvider).position;
        }
        if (position == null) throw const LocationUnavailable();
        latitude = position.latitude;
        longitude = position.longitude;
    }
    return TripSearchQuery(
      originStopId: originStopId,
      destinationStopId: search.destination.id,
      travelDate: DateTime.utc(at.year, at.month, at.day),
      departureAfter: Duration(hours: at.hour, minutes: at.minute),
      pickupLatitude: latitude,
      pickupLongitude: longitude,
      sort: request.sort,
      vehicleType: request.minibusOnly ? VehicleType.minibus : null,
      seats: search.passengers,
      limit: tripsPageSize,
    );
  }
}
