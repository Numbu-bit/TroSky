import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/app_language.dart';
import '../../app/app_providers.dart';
import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_history.dart';
import '../application/driver_providers.dart';
import '../application/trip_actions.dart';
import 'widgets/driver_page_footer.dart';
import 'widgets/driver_widgets.dart';

enum _Tab { today, upcoming, past }

/// Trips tab: today's assigned trips, the ones after today, and the ones
/// finished or cancelled (decision 67). A trip opens its screen (D3); a
/// finished one from Past opens its payment receipts (D7). Derived from the
/// D3/D4 lists.
class DriverTripsScreen extends ConsumerStatefulWidget {
  const DriverTripsScreen({super.key});

  @override
  ConsumerState<DriverTripsScreen> createState() => _DriverTripsScreenState();
}

class _DriverTripsScreenState extends ConsumerState<DriverTripsScreen> {
  _Tab _tab = _Tab.today;

  void _select(int index) {
    final tab = _Tab.values[index];
    if (tab == _tab) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_trips_tab', {'tab': tab.name}));
    setState(() => _tab = tab);
  }

  Future<void> _refresh() async {
    switch (_tab) {
      case _Tab.today:
        ref.invalidate(driverTodayTripsProvider);
        await ref.read(driverTodayTripsProvider.future);
      case _Tab.upcoming:
        await _reload(DriverTripsList.upcoming);
      case _Tab.past:
        await _reload(DriverTripsList.past);
    }
  }

  Future<void> _reload(DriverTripsList list) async {
    ref.invalidate(driverTripsListProvider(list));
    await ref.read(driverTripsListProvider(list).future);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: TroskyColors.navy,
              padding: EdgeInsets.fromLTRB(
                TroskySpacing.s18,
                MediaQuery.paddingOf(context).top + TroskySpacing.s8,
                TroskySpacing.s18,
                TroskySpacing.s16,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.driverTripsTitle,
                  style: TroskyTypography.heading22ExtraBold.copyWith(
                    color: TroskyColors.white,
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: _refresh,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    TroskySegmentedTabs(
                      labels: [
                        l10n.driverTripsToday,
                        l10n.tripsTabUpcoming,
                        l10n.tripsTabPast,
                      ],
                      selected: _tab.index,
                      onSelected: _select,
                    ),
                    const SizedBox(height: TroskySpacing.s10),
                    switch (_tab) {
                      _Tab.today => const _Today(),
                      _Tab.upcoming => const _Listed(DriverTripsList.upcoming),
                      _Tab.past => const Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _HistoryFilters(),
                          SizedBox(height: TroskySpacing.s10),
                          _Listed(DriverTripsList.past),
                        ],
                      ),
                    },
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(driverTodayTripsProvider);
    final result = trips.value;
    if (trips.isLoading && result == null) {
      return const DriverCard(child: DriverCardLoading());
    }
    if (result == null || result.failureOrNull != null) {
      return DriverCard(
        child: DriverCardError(
          failure: result?.failureOrNull,
          onRetry: () => ref.invalidate(driverTodayTripsProvider),
        ),
      );
    }
    final items = withDriverActions(
      result.valueOrNull!.items,
      ref.watch(tripActionsProvider).done,
    );
    if (items.isEmpty) {
      return _Empty(AppLocalizations.of(context).driverNoTripToday);
    }
    return _Rows([
      for (final (i, trip) in items.indexed)
        _TripRow(trip: trip, first: i == 0, dated: false),
    ]);
  }
}

class _Listed extends ConsumerWidget {
  const _Listed(this.list);

  final DriverTripsList list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final provider = driverTripsListProvider(list);
    final trips = ref.watch(provider);
    final result = trips.value;
    if (trips.isLoading && result == null) {
      return const DriverCard(child: DriverCardLoading());
    }
    final page = result?.valueOrNull;
    if (page == null) {
      return DriverCard(
        child: DriverCardError(
          failure: result?.failureOrNull,
          onRetry: () => ref.invalidate(provider),
        ),
      );
    }
    if (page.items.isEmpty && !page.hasMore) {
      return _Empty(switch (list) {
        DriverTripsList.upcoming => l10n.driverNoUpcomingTrips,
        DriverTripsList.past =>
          ref.watch(driverHistoryFilterProvider).isEmpty
              ? l10n.driverNoPastTrips
              : l10n.driverHistoryNoMatch,
      });
    }
    return _Rows([
      for (final (i, trip) in page.items.indexed)
        _TripRow(trip: trip, first: i == 0, dated: true),
      DriverPageFooter(
        page: page,
        onMore: () => ref.read(provider.notifier).loadMore(),
      ),
    ]);
  }
}

/// Past: all, completed or cancelled, over the days picked (decision 97).
class _HistoryFilters extends ConsumerWidget {
  const _HistoryFilters();

  void _track(WidgetRef ref) {
    final filter = ref.read(driverHistoryFilterProvider);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_history_filter', {
            'status': filter.status?.name ?? 'all',
            'dates': filter.from != null,
          }),
        );
  }

  Future<void> _pickDates(BuildContext context, WidgetRef ref) async {
    final filter = ref.read(driverHistoryFilterProvider);
    final today = dayAfter(ref.read(clockProvider)(), 0);
    final (from, to) = (filter.from, filter.to);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 3, today.month, today.day),
      lastDate: today,
      currentDate: today,
      initialDateRange: from == null || to == null
          ? null
          : DateTimeRange(start: from, end: to),
    );
    if (picked == null || !context.mounted) return;
    ref
        .read(driverHistoryFilterProvider.notifier)
        .dates(picked.start, picked.end);
    _track(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(driverHistoryFilterProvider);
    final day = DateFormat('d MMM', dateLocale(l10n));
    return Wrap(
      spacing: TroskySpacing.s8,
      children: [
        for (final (status, label) in [
          (null, l10n.driverHistoryAll),
          (TripStatus.completed, l10n.driverTripDone),
          (TripStatus.cancelled, l10n.driverTripCancelled),
        ])
          ChoiceChip(
            label: Text(label),
            selected: filter.status == status,
            onSelected: (_) {
              ref.read(driverHistoryFilterProvider.notifier).status(status);
              _track(ref);
            },
          ),
        InputChip(
          label: Text(switch ((filter.from, filter.to)) {
            (final from?, final to?) =>
              from == to
                  ? day.format(from)
                  : l10n.driverHistoryDates(day.format(from), day.format(to)),
            _ => l10n.driverHistoryAnyDate,
          }),
          selected: filter.from != null,
          showCheckmark: false,
          onPressed: () => _pickDates(context, ref),
          deleteButtonTooltipMessage: l10n.driverHistoryClearDates,
          onDeleted: filter.from == null
              ? null
              : () {
                  ref
                      .read(driverHistoryFilterProvider.notifier)
                      .dates(null, null);
                  _track(ref);
                },
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DriverCard(
    child: Text(
      text,
      style: TroskyTypography.body13Regular.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

class _Rows extends StatelessWidget {
  const _Rows(this.children);

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => DriverCard(
    padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}

class _TripRow extends StatelessWidget {
  const _TripRow({
    required this.trip,
    required this.first,
    required this.dated,
  });

  final DriverTripSummary trip;
  final bool first;

  /// Upcoming and Past name the day; Today doesn't.
  final bool dated;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final route = l10n.driverRouteArrow(
      trip.originStopName,
      trip.destinationStopName,
    );
    final (chip, color) = switch (trip.status) {
      TripStatus.completed => (l10n.driverTripDone, TroskyChipColor.gray),
      TripStatus.cancelled => (l10n.driverTripCancelled, TroskyChipColor.red),
      TripStatus.scheduled => (l10n.driverTripScheduled, TroskyChipColor.blue),
      _ => (l10n.driverTripUnderWay, TroskyChipColor.green),
    };
    final at = dated
        ? dayAndTime(context, trip.scheduledDepartureAt)
        : clockTime(context, trip.scheduledDepartureAt);
    // A cancelled trip of the past has nothing to open: no receipts, and
    // the trip screen only knows today's.
    final target = switch (trip.status) {
      TripStatus.cancelled when dated => null,
      TripStatus.completed when dated => AppRoute.driverReceipts,
      _ => AppRoute.driverTrip,
    };
    return Semantics(
      button: target != null,
      label: '$route, $at, $chip',
      excludeSemantics: true,
      child: InkWell(
        onTap: target == null
            ? null
            : () => context.pushNamed(
                target.name,
                pathParameters: {'tripId': trip.tripId},
              ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
          decoration: BoxDecoration(
            border: first
                ? null
                : Border(top: BorderSide(color: TroskyColors.border)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      route,
                      style: TroskyTypography.body13Medium.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    Text(
                      l10n.driverTimeSeats(
                        at,
                        trip.seatsBooked,
                        trip.seatsTotal,
                      ),
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: TroskySpacing.s8),
              TroskyChip(label: chip, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
