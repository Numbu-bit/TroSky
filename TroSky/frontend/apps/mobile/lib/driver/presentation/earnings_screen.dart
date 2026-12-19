import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../passenger/wallet/domain/wallet_args.dart' show walletEnabled;
import '../../l10n/app_localizations.dart';
import '../../app/app_providers.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_widgets.dart';

/// Earnings (D4): this week's total, a bar per day, and what each of
/// today's trips earned. "Withdraw to MoMo" opens D9 (behind
/// `WALLET_ENABLED`); a trip opens its payment receipts (D7).
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_earnings_opened'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final week = ref.watch(driverEarningsWeekProvider);
    final trips = ref.watch(driverEarningsTripsProvider);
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
                  l10n.driverEarnings,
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
                  ref
                    ..invalidate(driverEarningsWeekProvider)
                    ..invalidate(driverEarningsTripsProvider);
                  await ref.read(driverEarningsWeekProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    _WeekCard(week: week),
                    const SizedBox(height: TroskySpacing.s14),
                    _Chart(week: week),
                    const SizedBox(height: TroskySpacing.s14),
                    _TodayTrips(trips: trips),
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

class _WeekCard extends ConsumerWidget {
  const _WeekCard({required this.week});

  final AsyncValue<Result<EarningsSummaryResponse>> week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = week.value?.valueOrNull;
    final start = weekStart(ref.read(clockProvider)());
    final range = DateFormat.MMMd().format(start);
    final end = DateFormat.MMMd().format(start.add(const Duration(days: 6)));
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s20),
      decoration: BoxDecoration(
        gradient: TroskyGradients.walletCard,
        borderRadius: BorderRadius.circular(TroskyRadii.r24),
        boxShadow: TroskyShadows.earningsCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.driverThisWeek,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA50,
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          if (week.value?.failureOrNull case final failure?)
            DriverCardError(
              failure: failure,
              onRetry: () => ref.invalidate(driverEarningsWeekProvider),
              dark: true,
            )
          else
            Text(
              summary == null ? '–' : cedis(summary.total),
              style: TroskyTypography.heading38ExtraBoldH100.copyWith(
                color: TroskyColors.amber,
              ),
            ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            summary == null
                ? '$range – $end'
                : l10n.driverWeekTrips(summary.tripsCount, '$range – $end'),
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA40,
            ),
          ),
          if (walletEnabled) ...[
            const SizedBox(height: TroskySpacing.s16),
            Semantics(
              button: true,
              label: l10n.driverWithdrawToMomo,
              excludeSemantics: true,
              child: Material(
                color: TroskyColors.green,
                borderRadius: BorderRadius.circular(TroskyRadii.r20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(TroskyRadii.r20),
                  onTap: () => context.pushNamed(AppRoute.driverWithdraw.name),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s24,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.driverWithdrawToMomo,
                          style: TroskyTypography.body13Bold.copyWith(
                            color: TroskyColors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A bar per day this week; today's in amber (D4).
class _Chart extends ConsumerWidget {
  const _Chart({required this.week});

  final AsyncValue<Result<EarningsSummaryResponse>> week;

  static const double barArea = 88;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final buckets = week.value?.valueOrNull?.buckets ?? const [];
    final today = ref.read(clockProvider)();
    final start = weekStart(today);
    final days = [for (var i = 0; i < 7; i++) start.add(Duration(days: i))];
    double totalOn(DateTime day) => buckets
        .where((b) {
          final local = b.start.toLocal();
          return local.year == day.year &&
              local.month == day.month &&
              local.day == day.day;
        })
        .fold(0, (sum, b) => sum + (double.tryParse(b.total) ?? 0));
    final values = [for (final d in days) totalOn(d)];
    final top = values.fold<double>(0, (a, b) => a > b ? a : b);
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DriverCardTitle(l10n.driverThisWeek, large: true),
          const SizedBox(height: TroskySpacing.s16),
          if (week.isLoading && !week.hasValue)
            const DriverCardLoading()
          else
            SizedBox(
              height: 110,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (var i = 0; i < 7; i++) ...[
                    if (i > 0) const SizedBox(width: TroskySpacing.s8),
                    Expanded(
                      child: Semantics(
                        label:
                            '${DateFormat.EEEE().format(days[i])}: '
                            '${cedis(values[i].toStringAsFixed(2))}',
                        excludeSemantics: true,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Container(
                              height: top == 0
                                  ? 2
                                  : (values[i] / top * barArea).clamp(
                                      2,
                                      barArea,
                                    ),
                              decoration: BoxDecoration(
                                color: _sameDay(days[i], today)
                                    ? TroskyColors.amber
                                    : TroskyColors.green,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(TroskyRadii.r6),
                                ),
                              ),
                            ),
                            const SizedBox(height: TroskySpacing.s6),
                            Text(
                              DateFormat.E().format(days[i]),
                              style: TroskyTypography.body10Medium.copyWith(
                                color: TroskyColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;
}

class _TodayTrips extends ConsumerWidget {
  const _TodayTrips({required this.trips});

  final AsyncValue<Result<Paginated<EarningsTripResponse>>> trips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final result = trips.value;
    final items = result?.valueOrNull?.items;
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DriverCardTitle(
            items == null
                ? l10n.driverToday
                : l10n.driverTodayTrips(items.length),
            large: true,
          ),
          const SizedBox(height: TroskySpacing.s12),
          if (trips.isLoading && result == null)
            const DriverCardLoading()
          else if (result == null || result.failureOrNull != null)
            DriverCardError(
              failure: result?.failureOrNull,
              onRetry: () => ref.invalidate(driverEarningsTripsProvider),
            )
          else if (items!.isEmpty)
            Text(
              l10n.driverNoEarningsToday,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            )
          else
            for (final (i, trip) in items.indexed)
              InkWell(
                onTap: () => context.pushNamed(
                  AppRoute.driverReceipts.name,
                  pathParameters: {'tripId': trip.tripId},
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: TroskySpacing.s10,
                  ),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : const Border(
                            top: BorderSide(color: TroskyColors.border),
                          ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: TroskyColors.greenA08,
                          borderRadius: BorderRadius.circular(TroskyRadii.r10),
                        ),
                        child: Center(
                          child: TroskyIcons.busLarge(
                            color: TroskyColors.green,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: TroskySpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.driverRouteArrow(
                                trip.originStopName,
                                trip.destinationStopName,
                              ),
                              style: TroskyTypography.body13Medium.copyWith(
                                color: TroskyColors.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.driverTimePassengers(
                                clockTime(context, trip.departureAt),
                                trip.passengers,
                              ),
                              style: TroskyTypography.body11Regular.copyWith(
                                color: TroskyColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        cedis(trip.amount),
                        style: TroskyTypography.body13Bold.copyWith(
                          color: TroskyColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
