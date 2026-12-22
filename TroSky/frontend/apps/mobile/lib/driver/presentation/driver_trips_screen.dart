import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_providers.dart';
import '../application/trip_actions.dart';
import 'widgets/driver_widgets.dart';

/// Trips tab: today's assigned trips, each opening the trip (D3).
/// Derived from the D3/D4 lists.
class DriverTripsScreen extends ConsumerWidget {
  const DriverTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final trips = ref.watch(driverTodayTripsProvider);
    final result = trips.value;
    final Widget body;
    if (trips.isLoading && result == null) {
      body = const DriverCard(child: DriverCardLoading());
    } else if (result == null || result.failureOrNull != null) {
      body = DriverCard(
        child: DriverCardError(
          failure: result?.failureOrNull,
          onRetry: () => ref.invalidate(driverTodayTripsProvider),
        ),
      );
    } else if (result.valueOrNull!.items.isEmpty) {
      body = DriverCard(
        child: Text(
          l10n.driverNoTripToday,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      );
    } else {
      final items = withDriverActions(
        result.valueOrNull!.items,
        ref.watch(tripActionsProvider).done,
      );
      body = DriverCard(
        padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s16),
        child: Column(
          children: [
            for (final (i, trip) in items.indexed)
              _TripRow(trip: trip, first: i == 0),
          ],
        ),
      );
    }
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
                  l10n.driverTodaysTrips,
                  style: TroskyTypography.heading22ExtraBold.copyWith(
                    color: TroskyColors.white,
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: () async {
                  ref.invalidate(driverTodayTripsProvider);
                  await ref.read(driverTodayTripsProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [body],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripRow extends StatelessWidget {
  const _TripRow({required this.trip, required this.first});

  final DriverTripSummary trip;
  final bool first;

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
    return Semantics(
      button: true,
      label: '$route, ${clockTime(context, trip.scheduledDepartureAt)}, $chip',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => context.pushNamed(
          AppRoute.driverTrip.name,
          pathParameters: {'tripId': trip.tripId},
        ),
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
          decoration: BoxDecoration(
            border: first
                ? null
                : const Border(top: BorderSide(color: TroskyColors.border)),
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
                        clockTime(context, trip.scheduledDepartureAt),
                        trip.seatsBooked,
                        trip.seatsTotal,
                      ),
                      style: TroskyTypography.body11Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TroskyChip(label: chip, color: color),
            ],
          ),
        ),
      ),
    );
  }
}
