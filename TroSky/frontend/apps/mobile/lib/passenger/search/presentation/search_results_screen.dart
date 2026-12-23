import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/app_language.dart';
import '../../../app/app_providers.dart';
import '../../../app/offline_banner.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../demand/presentation/waiting_list_cards.dart';
import '../../home/application/home_providers.dart';
import '../application/search_providers.dart';
import '../../seats/domain/seat_selection_args.dart';
import '../domain/journey.dart';
import 'search_screen.dart';
import 'trip_view.dart';
import 'widgets/passengers_sheet.dart';
import 'widgets/search_header.dart';

/// What Search Results asks of Search when it closes.
enum ResultsOutcome {
  /// No pickup could be found from the phone's position: choose a stop.
  choosePickup,
}

/// Search Results (P-03, Figma P6): the vehicles for a journey, a page at
/// a time, with the filter pills of decision 22.
///
/// Mock and live mode both show the full design from the backend's data:
/// the fare for the passenger's stretch with the saving (G20), and the
/// vehicles already on the road, approaching or past the stop (G21).
/// Trips that haven't set off show where to board instead.
class SearchResultsScreen extends ConsumerStatefulWidget {
  const SearchResultsScreen({super.key, required this.search});

  final JourneySearch search;

  @override
  ConsumerState<SearchResultsScreen> createState() =>
      _SearchResultsScreenState();
}

class _SearchResultsScreenState extends ConsumerState<SearchResultsScreen> {
  late JourneySearch _search = widget.search;
  SearchSort _sort = SearchSort.departure;

  bool _minibusOnly = false;
  bool _showPassed = false;
  bool _saving = false;
  final _scroll = ScrollController();

  /// Load the next page this close to the end of the list.
  static const double _loadMoreExtent = 400;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_maybeLoadMore);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  TripResultsControllerProvider get _results => tripResultsControllerProvider(
    ResultsRequest(_search, sort: _sort, minibusOnly: _minibusOnly),
  );

  void _maybeLoadMore() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < _loadMoreExtent) {
      unawaited(ref.read(_results.notifier).loadMore());
    }
  }

  void _setWhen(SearchWhen when) => setState(() {
    _search = _search.copyWith(when: when);
    _showPassed = false;
  });

  Future<void> _schedule() async {
    final at = await pickDepartureTime(
      context,
      _search.when.at,
      now: ref.read(clockProvider)(),
    );
    if (at != null && mounted) _setWhen(SearchWhen.at(at));
  }

  Future<void> _choosePassengers() async {
    final count = await pickPassengers(context, _search.passengers);
    if (count == null || !mounted) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('search_passengers_set', {'count': count}));
    setState(() => _search = _search.copyWith(passengers: count));
  }

  /// Where this search boards, for saving it as a favourite: the chosen
  /// stop, or the stop the backend picked from the phone's position.
  SearchStop? _boardingStop(List<TripSearchResultResponse> trips) =>
      switch (_search.origin) {
        StopOrigin(:final stop) => stop,
        CurrentLocationOrigin() => switch (trips
            .where((t) => t.pickupStopId != null)
            .firstOrNull) {
          final trip? => SearchStop(
            id: trip.pickupStopId!,
            name: trip.pickupStopName ?? '',
          ),
          null => null,
        },
      };

  Future<void> _saveRoute(SearchStop origin, bool saved) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
    if (saved) return say(l10n.resultsRouteExists);
    setState(() => _saving = true);
    final result = await ref
        .read(userRepositoryProvider)
        .addFavouriteRoute(
          FavouriteRouteCreateRequest(
            originStopId: origin.id,
            destinationStopId: _search.destination.id,
          ),
        );
    if (!mounted) return;
    setState(() => _saving = false);
    switch (result) {
      case Ok():
        ref.invalidate(favouriteRoutesProvider);
        say(l10n.resultsRouteSaved);
      case Err(:final failure) when failure.code == 'FAVOURITE_ROUTE_EXISTS':
        ref.invalidate(favouriteRoutesProvider);
        say(l10n.resultsRouteExists);
      case Err(:final failure) when failure.code == 'FAVOURITE_ROUTES_LIMIT':
        say(l10n.resultsRouteLimit);
      case Err(:final failure):
        say(failureMessage(context, failure));
    }
  }

  void _open(TripSearchResultResponse trip) {
    final boarding = switch (_search.origin) {
      StopOrigin(:final stop) => (stop.id, stop.name),
      CurrentLocationOrigin() => (trip.pickupStopId, trip.pickupStopName),
    };
    // A "Current location" search books from the same position.
    final position = _search.origin is CurrentLocationOrigin
        ? ref.read(locationControllerProvider).position
        : null;
    context.pushNamed(
      AppRoute.seatSelection.name,
      extra: SeatSelectionArgs(
        trip: trip,
        boardingStopId: boarding.$1,
        boardingStopName:
            boarding.$2 ??
            AppLocalizations.of(context).searchCurrentLocationShort,
        alightingStop: _search.destination,
        pickupLatitude: position?.latitude,
        pickupLongitude: position?.longitude,
        passengers: _search.passengers,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final results = ref.watch(_results);
    final trips = results.value?.trips ?? const <TripSearchResultResponse>[];
    final view = ResultsView.arrange(trips, passengers: _search.passengers);
    final offline = ref.watch(
      sessionControllerProvider.select(
        (s) => switch (s.value) {
          SessionAuthenticated(:final offline) => offline,
          _ => false,
        },
      ),
    );
    final originName = switch (_search.origin) {
      CurrentLocationOrigin() => l10n.searchCurrentLocation,
      StopOrigin(:final stop) => stop.name,
    };

    // After a page arrives the list may not fill the screen: ask for more.
    if (results.value case final loaded? when loaded.hasMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeLoadMore());
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchHeader(
              label: l10n.resultsRouteLabel,
              title: l10n.resultsJourney(switch (_search.origin) {
                CurrentLocationOrigin() =>
                  _boardingStop(trips)?.name ?? originName,
                StopOrigin(:final stop) => stop.name,
              }, _search.destination.name),
              backLabel: l10n.backLabel,
              onBack: () => context.pop(),
              trailing: _saveButton(l10n, trips),
              child: JourneyPanel(
                children: [
                  JourneyCell(
                    dotColor: TroskyColors.green,
                    active: true,
                    child: Text(
                      originName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: journeyText(active: true),
                    ),
                  ),
                  JourneyCell(
                    dotColor: TroskyColors.amber,
                    active: false,
                    child: Text(
                      _search.destination.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: journeyText(active: false),
                    ),
                  ),
                ],
              ),
            ),
            if (offline) const OfflineBanner(),
            if (view.approachKnown)
              TroskyInfoBanner(
                text: l10n.resultsApproaching,
                action: _showPassed
                    ? l10n.resultsHidePassed
                    : l10n.resultsShowAll,
                actionColor: _showPassed
                    ? TroskyColors.textRed
                    : TroskyColors.textSecondary,
                onAction: () => setState(() => _showPassed = !_showPassed),
              ),
            PillBar(
              children: [
                TroskyFilterPill(
                  label: l10n.filterNow,
                  selected: _search.when.isNow,
                  onPressed: () => _setWhen(const SearchWhen.now()),
                ),
                TroskyFilterPill(
                  label: _search.when.at == null
                      ? l10n.filterSchedule
                      : scheduleLabel(_search.when.at!),
                  selected: !_search.when.isNow,
                  onPressed: _schedule,
                ),
                for (final (sort, label) in [
                  (SearchSort.soonest, l10n.filterSoonest),
                  (SearchSort.cheapest, l10n.filterCheapest),
                  (SearchSort.fastest, l10n.filterFastest),
                ])
                  TroskyFilterPill(
                    label: label,
                    selected: _sort == sort,
                    onPressed: () => setState(
                      () => _sort = _sort == sort ? SearchSort.departure : sort,
                    ),
                  ),
                TroskyFilterPill(
                  label: l10n.filterMinibus,
                  selected: _minibusOnly,
                  onPressed: () => setState(() => _minibusOnly = !_minibusOnly),
                ),
                TroskyFilterPill(
                  label: l10n.searchPassengers(_search.passengers),
                  selected: _search.passengers > 1,
                  onPressed: _choosePassengers,
                ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: () => ref
                    .refresh(_results.future)
                    .then((_) {}, onError: (Object _) {}),
                child: _body(l10n, results, view),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _saveButton(
    AppLocalizations l10n,
    List<TripSearchResultResponse> trips,
  ) {
    final origin = _boardingStop(trips);
    if (origin == null) return null;
    final favourites = ref.watch(favouriteRoutesProvider).value ?? const [];
    final saved = favourites.any(
      (f) =>
          f.originStopId == origin.id &&
          f.destinationStopId == _search.destination.id,
    );
    return TroskyHeaderIconButton(
      semanticsLabel: saved
          ? l10n.resultsRouteSavedLabel
          : l10n.resultsSaveRoute,
      selected: saved,
      onPressed: _saving ? null : () => _saveRoute(origin, saved),
      child: TroskyIcons.star(
        color: saved ? TroskyColors.amber : TroskyColors.white,
      ),
    );
  }

  Widget _body(
    AppLocalizations l10n,
    AsyncValue<TripResults> results,
    ResultsView view,
  ) {
    const padding = EdgeInsets.fromLTRB(
      TroskySpacing.s14,
      TroskySpacing.s12,
      TroskySpacing.s14,
      TroskySpacing.s20,
    );
    Widget list(List<Widget> children) => ListView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [
        for (final (i, child) in children.indexed) ...[
          if (i > 0) const SizedBox(height: TroskySpacing.s10),
          child,
        ],
      ],
    );

    if (results.hasError && !results.hasValue) {
      final error = results.error;
      final needsPickup =
          error is LocationUnavailable ||
          (error is AppFailure && error.code == 'NO_PICKUP_NEARBY');
      return list([
        _Message(
          text: switch (error) {
            LocationUnavailable() => l10n.resultsNoLocation,
            AppFailure(code: 'NO_PICKUP_NEARBY') => l10n.resultsNoPickup,
            final AppFailure failure => failureMessage(context, failure),
            // Not a failure the server described: still an error, never
            // "no vehicles" (audit 02).
            _ => l10n.errorGeneric,
          },
          action: needsPickup ? l10n.resultsChoosePickup : l10n.offlineRetry,
          onAction: needsPickup
              ? () => context.pop(ResultsOutcome.choosePickup)
              : () => ref.invalidate(_results),
        ),
      ]);
    }
    final loaded = results.value;
    if (loaded == null || (results.isLoading && results.isReloading)) {
      return list([
        Semantics(
          label: l10n.resultsLoading,
          child: const Column(
            children: [
              _SkeletonCard(),
              SizedBox(height: TroskySpacing.s10),
              _SkeletonCard(),
              SizedBox(height: TroskySpacing.s10),
              _SkeletonCard(),
            ],
          ),
        ),
      ]);
    }
    if (loaded.trips.isEmpty && _minibusOnly) {
      return list([
        _Message(
          text: l10n.resultsNoMinibus,
          action: l10n.resultsShowAllVehicles,
          onAction: () => setState(() => _minibusOnly = false),
        ),
      ]);
    }
    if (loaded.trips.isEmpty && _searchIsForToday()) {
      return _emptyTodayWithTomorrow(l10n, padding);
    }
    if (loaded.trips.isEmpty) {
      return list([
        _Message(
          text: l10n.resultsEmpty,
          action: l10n.resultsTryAnotherTime,
          onAction: _schedule,
        ),
        _waitingOffer(),
      ]);
    }
    Widget card(TripSearchResultResponse trip) => tripCard(
      l10n,
      trip,
      bestMatch: identical(trip, view.bestMatch),
      passengers: _search.passengers,
      onPressed: () => _open(trip),
    );
    // Vehicles with room, but none for the whole party.
    final tooFew =
        !loaded.hasMore &&
        view.upcoming.every((t) => t.availableSeats < _search.passengers);
    // The backend sends vehicles that passed the stop last, so their block
    // closes the list.
    return list([
      for (final trip in view.upcoming) card(trip),
      if (tooFew && !_minibusOnly) _waitingOffer(),
      if (_showPassed)
        for (final trip in view.passed) tripCard(l10n, trip, bestMatch: false)
      else if (view.passed.isNotEmpty)
        TroskyDashedButton(
          label: l10n.resultsShowPassed(view.passed.length),
          onPressed: () => setState(() => _showPassed = true),
        ),
      if (loaded.loadingMore)
        const Padding(
          padding: EdgeInsets.all(TroskySpacing.s12),
          child: Center(
            child: SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: TroskyColors.green,
              ),
            ),
          ),
        )
      else if (loaded.loadMoreError != null)
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.resultsLoadMoreError,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
            TroskyTextLink(
              prompt: '',
              action: l10n.offlineRetry,
              onPressed: () => ref.read(_results.notifier).loadMore(),
            ),
          ],
        ),
    ]);
  }

  Widget _waitingOffer() => WaitingListOffer(
    search: _search,
    onChoosePickup: () => context.pop(ResultsOutcome.choosePickup),
    onSeatsFree: () => ref.invalidate(_results),
  );

  /// The current search is for today (either "now" or a scheduled time
  /// whose local date is today). Tomorrow fallback only fires then.
  bool _searchIsForToday() {
    final now = ref.read(clockProvider)().toLocal();
    final at = (_search.when.at ?? now).toLocal();
    return at.year == now.year && at.month == now.month && at.day == now.day;
  }

  /// Today's results came back empty: show "No more trips today" and
  /// automatically load tomorrow's first trips underneath.
  Widget _emptyTodayWithTomorrow(AppLocalizations l10n, EdgeInsets padding) {
    final now = ref.read(clockProvider)();
    final tomorrow = tomorrowMidnightLocal(now);
    final tomorrowRequest = ResultsRequest(
      _search.copyWith(when: SearchWhen.at(tomorrow)),
      sort: _sort,
      minibusOnly: _minibusOnly,
    );
    final tomorrowResults = ref.watch(
      tripResultsControllerProvider(tomorrowRequest),
    );
    final tomorrowTrips =
        tomorrowResults.value?.trips ?? const <TripSearchResultResponse>[];
    final shortDate = DateFormat(
      'EEE d MMM',
      dateLocale(l10n),
    ).format(tomorrow);
    return ListView(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s10,
            vertical: TroskySpacing.s20,
          ),
          child: Column(
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  l10n.resultsNoMoreToday,
                  textAlign: TextAlign.center,
                  style: TroskyTypography.heading15Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.resultsNoMoreTodaySubline,
                textAlign: TextAlign.center,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        _waitingOffer(),
        const SizedBox(height: TroskySpacing.s20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              label: l10n.resultsTomorrowSemantics(shortDate),
              container: true,
              child: ExcludeSemantics(
                child: TroskyChip(
                  label: l10n.resultsTomorrowChip(shortDate),
                  color: TroskyChipColor.gray,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: TroskySpacing.s10),
        if (tomorrowResults.isLoading && !tomorrowResults.hasValue) ...const [
          _SkeletonCard(),
          SizedBox(height: TroskySpacing.s10),
          _SkeletonCard(),
        ] else if (tomorrowResults.hasError && !tomorrowResults.hasValue)
          // Tomorrow's search failed: say so, with Retry, rather than
          // "no vehicles" (audit 02).
          _Message(
            text: switch (tomorrowResults.error) {
              final AppFailure failure => failureMessage(context, failure),
              _ => l10n.errorGeneric,
            },
            action: l10n.offlineRetry,
            onAction: () =>
                ref.invalidate(tripResultsControllerProvider(tomorrowRequest)),
          )
        else if (tomorrowTrips.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s10,
              vertical: TroskySpacing.s12,
            ),
            child: Text(
              l10n.resultsEmpty,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          )
        else
          for (final (i, trip) in tomorrowTrips.indexed) ...[
            if (i > 0) const SizedBox(height: TroskySpacing.s10),
            tripCard(
              l10n,
              trip,
              bestMatch: false,
              passengers: _search.passengers,
              onPressed: () => _open(trip),
            ),
          ],
      ],
    );
  }
}

/// Local midnight of the day after [now], in the device's local time zone
/// (Africa/Accra on staging, which is UTC+0 year-round; the computation
/// stays correct in other zones since it uses `DateTime` constructor's
/// local-time semantics).
DateTime tomorrowMidnightLocal(DateTime now) {
  final local = now.toLocal();
  return DateTime(
    local.year,
    local.month,
    local.day,
  ).add(const Duration(days: 1));
}

/// A message in place of the results, with one action.
class _Message extends StatelessWidget {
  const _Message({
    required this.text,
    required this.action,
    required this.onAction,
  });

  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s10,
        vertical: TroskySpacing.s32,
      ),
      child: Column(
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: TroskyTypography.heading15Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s16),
          TroskyButton(
            label: action,
            variant: TroskyButtonVariant.outline,
            onPressed: onAction,
          ),
        ],
      ),
    );
  }
}

/// A grey stand-in for a trip card while results load.
class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        TroskySpacing.s14,
        TroskySpacing.s16,
        TroskySpacing.s16,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        boxShadow: TroskyShadows.cardSubtle,
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TroskySkeleton(width: 120, height: 16),
              Spacer(),
              TroskySkeleton(width: 56, height: 18, radius: TroskyRadii.r20),
            ],
          ),
          SizedBox(height: TroskySpacing.s8),
          TroskySkeleton(width: 170, height: 12),
          SizedBox(height: TroskySpacing.s14),
          TroskySkeleton(width: 90, height: 22),
        ],
      ),
    );
  }
}
