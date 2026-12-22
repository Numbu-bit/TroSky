import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/providers.dart';
import '../app/telemetry.dart';
import '../common/csv.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../fleet/owner_providers.dart';
import '../l10n/app_localizations.dart';

/// Loads every fleet's totals again: each fleet's analytics, then the
/// sum (a failed one stays cached until it is invalidated itself).
void refreshOwnerTotals(WidgetRef ref) {
  // The fleet list itself may be what failed.
  if (ref.read(fleetsProvider).hasError) ref.invalidate(fleetsProvider);
  for (final f in ref.read(fleetsProvider).value ?? const <FleetResponse>[]) {
    ref.invalidate(fleetSummaryProvider(f.id));
  }
  ref.invalidate(ownerTotalsProvider);
}

/// V4 (Figma "Fleet Earnings"): what the owner's fleets have earned, all
/// fleets combined, then fleet by fleet. The backend reports each fleet's
/// all-time totals (`GET /fleets/{id}/analytics`); V4's daily chart,
/// per-vehicle split and payout breakdown wait for it to report those
/// (decision 43).
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('fleet_earnings_opened'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totals = ref.watch(ownerTotalsProvider);
    return FleetPage(
      children: [
        FleetPageTitle(
          title: l10n.earningsTitle,
          subtitle: l10n.earningsSubtitle,
          action: switch (totals) {
            AsyncData(:final value) when value.isNotEmpty => FleetTextButton(
              label: l10n.exportCsv,
              onPressed: () => _export(l10n, value),
            ),
            _ => null,
          },
        ),
        ...switch (totals) {
          AsyncData(:final value) when value.isEmpty => [
            FleetCard(child: FleetMessage(title: l10n.earningsEmpty)),
          ],
          AsyncData(:final value) => [
            _TotalCard(fleets: value),
            _ByFleet(fleets: value),
            FleetCard(
              child: FleetMessage(
                title: l10n.earningsMoreSoon,
                body: l10n.earningsMoreSoonBody,
              ),
            ),
          ],
          AsyncError(:final error) => [
            FleetCard(
              child: FleetMessage(
                title: failureCopy(l10n, error),
                actionLabel: l10n.retry,
                onAction: () {
                  ref
                      .read(telemetryProvider)
                      .emit(
                        TelemetryEvent('fleet_retry', {'screen': 'earnings'}),
                      );
                  refreshOwnerTotals(ref);
                },
              ),
            ),
          ],
          _ => [const FleetCard(child: FleetLoadingRows(rows: 3))],
        },
      ],
    );
  }

  void _export(AppLocalizations l10n, List<FleetTotals> fleets) => exportCsv(
    context,
    ref,
    name: 'earnings',
    today: ref.read(clockProvider)(),
    rows: [
      [
        l10n.exportFleet,
        l10n.exportFares,
        l10n.earningsTrips,
        l10n.kpiVehicles,
        l10n.exportRating,
      ],
      for (final f in fleets)
        [
          f.fleet.name,
          fromPesewas(f.revenue),
          '${f.summary.completedTrips}',
          '${f.summary.vehicleCount}',
          f.summary.averageRating ?? '',
        ],
    ],
  );
}

/// V4's navy card: total revenue in amber, then trips and vehicles.
class _TotalCard extends StatelessWidget {
  const _TotalCard({required this.fleets});

  final List<FleetTotals> fleets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final revenue = fleets.fold(0, (sum, f) => sum + f.revenue);
    final completed = fleets.fold(0, (s, f) => s + f.summary.completedTrips);
    final vehicles = fleets.fold(0, (s, f) => s + f.summary.vehicleCount);
    final perTrip = completed == 0 ? null : revenue ~/ completed;
    final total = cedis(l10n, fromPesewas(revenue));

    Widget stat(String value, String label) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TroskyTypography.heading16Bold.copyWith(
              color: TroskyColors.white,
            ),
          ),
          Text(
            label,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA70,
            ),
          ),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: '${l10n.earningsTotal}: $total',
      child: Container(
        padding: const EdgeInsets.all(TroskySpacing.s24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [TroskyColors.navy, TroskyColors.navyHeaderEnd],
          ),
          borderRadius: BorderRadius.circular(TroskyRadii.r20),
          boxShadow: TroskyShadows.adminCard,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text(
                l10n.earningsTotal,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.whiteA70,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s4),
            ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  total,
                  style: TroskyTypography.heading38ExtraBoldH100.copyWith(
                    color: TroskyColors.amber,
                  ),
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s4),
            Text(
              l10n.earningsAllTime,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.whiteA70,
              ),
            ),
            const SizedBox(height: TroskySpacing.s20),
            Row(
              children: [
                stat(count(completed), l10n.earningsTrips),
                stat(
                  perTrip == null
                      ? l10n.dash
                      : cedis(l10n, fromPesewas(perTrip)),
                  l10n.earningsPerTrip,
                ),
                stat(count(vehicles), l10n.kpiVehicles),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// V4's "Revenue by Vehicle", by fleet: a coloured dot, the fleet's share
/// as a bar, and its revenue.
class _ByFleet extends StatelessWidget {
  const _ByFleet({required this.fleets});

  final List<FleetTotals> fleets;

  static const _colors = [
    TroskyColors.green,
    TroskyColors.blue,
    TroskyColors.amber,
    TroskyColors.navy,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final amounts = [for (final f in fleets) f.revenue];
    final total = amounts.fold(0, (a, b) => a + b);
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(l10n.earningsByFleet),
          for (final (i, f) in fleets.indexed)
            Semantics(
              container: true,
              label:
                  '${f.fleet.name}: ${cedis(l10n, fromPesewas(amounts[i]))}, '
                  '${l10n.earningsFleetTrips(f.summary.completedTrips)}',
              excludeSemantics: true,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: TroskySpacing.s12,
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
                      width: FleetLayout.dot,
                      height: FleetLayout.dot,
                      decoration: BoxDecoration(
                        color: _colors[i % _colors.length],
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: TroskySpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            f.fleet.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TroskyTypography.body13SemiBold.copyWith(
                              color: TroskyColors.ink,
                            ),
                          ),
                          const SizedBox(height: TroskySpacing.s6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(TroskyRadii.r2),
                            child: LinearProgressIndicator(
                              value: total == 0 ? 0 : amounts[i] / total,
                              minHeight: FleetLayout.shareBar,
                              color: _colors[i % _colors.length],
                              backgroundColor: TroskyColors.border,
                            ),
                          ),
                          const SizedBox(height: TroskySpacing.s4),
                          Text(
                            l10n.earningsFleetTrips(f.summary.completedTrips),
                            style: TroskyTypography.body12Regular.copyWith(
                              color: TroskyColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: TroskySpacing.s16),
                    Text(
                      cedis(l10n, fromPesewas(amounts[i])),
                      style: TroskyTypography.body13Bold.copyWith(
                        color: TroskyColors.navy,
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
