import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/providers.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../fleet/edit_fleet_dialog.dart';
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';
import 'fleet_map.dart';

/// F-04 and F-09 (derived from A:Overview and A:Fleet): the fleet's
/// totals, and its trips on the road, refreshed every
/// [OverviewScreen.refreshEvery].
class OverviewScreen extends ConsumerStatefulWidget {
  const OverviewScreen({super.key});

  /// How often the trips on the road are fetched again while the page is
  /// open. The backend marks a position stale after a minute.
  static const refreshEvery = Duration(seconds: 20);

  @override
  ConsumerState<OverviewScreen> createState() => _OverviewScreenState();
}

class _OverviewScreenState extends ConsumerState<OverviewScreen> {
  Timer? _timer;
  ValueListenable<TickerModeData>? _onScreen;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('fleet_overview_opened'));
    _timer = Timer.periodic(OverviewScreen.refreshEvery, (_) => _refresh());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while another page covers this one.
    _onScreen = TickerMode.getValuesNotifier(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// Skipped while the browser tab is hidden or the page is covered, so a
  /// console left open in a background tab doesn't keep asking the server.
  void _refresh() {
    if (!mounted || !(_onScreen?.value.enabled ?? true)) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    final fleet = ref.read(currentFleetProvider).value;
    if (fleet != null) ref.invalidate(liveTripsProvider(fleet.id));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetGate(
      screen: 'overview',
      builder: (context, fleet) => FleetPage(
        children: [
          FleetPageTitle(
            title: l10n.navOverview,
            subtitle: fleet.name,
            action: FleetTextButton(
              label: l10n.fleetEditTitle,
              spoken: l10n.fleetEditLabel(fleet.name),
              onPressed: () => showEditFleetDialog(context, fleet),
            ),
          ),
          _Totals(fleetId: fleet.id),
          _LiveTrips(fleetId: fleet.id),
        ],
      ),
    );
  }
}

class _Totals extends ConsumerWidget {
  const _Totals({required this.fleetId});

  final String fleetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final summary = ref.watch(fleetSummaryProvider(fleetId));
    return switch (summary) {
      AsyncData(:final value) => _KpiGrid(
        tiles: [
          _Kpi(
            icon: (c) => TroskyIcons.vehicle(color: c),
            accent: TroskyColors.green,
            tint: TroskyColors.greenTint18,
            value: count(value.vehicleCount),
            label: l10n.kpiVehicles,
          ),
          _Kpi(
            icon: (c) => TroskyIcons.map(color: c, size: FleetLayout.iconSize),
            accent: TroskyColors.blue,
            tint: TroskyColors.blueTint18,
            value: count(value.completedTrips),
            label: l10n.kpiTrips(count(value.totalTrips)),
          ),
          _Kpi(
            icon: (c) =>
                TroskyIcons.wallet(color: c, size: FleetLayout.iconSize),
            // Amber text doesn't read at AA on white: the value is ink.
            accent: TroskyColors.goldText,
            tint: TroskyColors.amberTint18,
            value: cedis(l10n, value.totalRevenue),
            label: l10n.kpiRevenue,
          ),
          _Kpi(
            icon: (c) => TroskyIcons.star(color: c),
            accent: TroskyColors.green,
            tint: TroskyColors.greenTint18,
            value: value.averageRating == null
                ? l10n.kpiNoRating
                : groupedDecimal(value.averageRating!, places: 1) ??
                      value.averageRating!,
            label: l10n.kpiRating(count(value.ratingCount)),
          ),
        ],
      ),
      AsyncError(:final error) => FleetCard(
        child: FleetMessage(
          title: failureCopy(l10n, error),
          actionLabel: l10n.retry,
          onAction: () {
            ref
                .read(telemetryProvider)
                .emit(TelemetryEvent('fleet_retry', {'screen': 'totals'}));
            ref.invalidate(fleetSummaryProvider(fleetId));
          },
        ),
      ),
      _ => const FleetCard(child: FleetLoadingRows(rows: 2)),
    };
  }
}

class _KpiGrid extends StatelessWidget {
  const _KpiGrid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // A:Overview's four across; two, then one, as the page narrows.
      final across = constraints.maxWidth >= 880
          ? 4
          : constraints.maxWidth >= 440
          ? 2
          : 1;
      const gap = TroskySpacing.s16;
      final width = (constraints.maxWidth - gap * (across - 1)) / across;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final tile in tiles) SizedBox(width: width, child: tile),
        ],
      );
    },
  );
}

/// One of A:Overview's KPI cards: a tinted icon tile, the value, a label.
class _Kpi extends StatelessWidget {
  const _Kpi({
    required this.icon,
    required this.accent,
    required this.tint,
    required this.value,
    required this.label,
  });

  final Widget Function(Color color) icon;
  final Color accent;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label: $value',
    excludeSemantics: true,
    child: FleetCard(
      padding: const EdgeInsets.all(TroskySpacing.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: FleetLayout.kpiTile,
            height: FleetLayout.kpiTile,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: tint,
              borderRadius: BorderRadius.circular(TroskyRadii.r12),
            ),
            child: icon(accent),
          ),
          const SizedBox(height: TroskySpacing.s14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TroskyTypography.heading28ExtraBoldH100.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            label,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

class _LiveTrips extends ConsumerWidget {
  const _LiveTrips({required this.fleetId});

  final String fleetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.listen(liveTripsProvider(fleetId), (_, next) {
      if (next case AsyncData(:final value)) {
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('fleet_live_refreshed', {'count': value.length}),
            );
      }
    });
    final trips = ref.watch(liveTripsProvider(fleetId));
    final now = ref.watch(clockProvider)();
    final placed = FleetMap.placed(trips.value ?? const []);
    // A refresh that fails keeps the last list on screen and says so.
    final Widget body = switch (trips) {
      AsyncValue(hasValue: true, value: final trips!) when trips.isEmpty =>
        FleetMessage(title: l10n.liveEmpty, body: l10n.liveEmptyBody),
      AsyncValue(hasValue: true, value: final trips!) => FleetTable(
        columns: [
          l10n.colVehicle,
          l10n.colDriver,
          l10n.colRoute,
          l10n.colStatus,
          l10n.colLastSeen,
        ],
        flex: const [2, 3, 3, 3, 2],
        rows: [
          for (final trip in trips)
            [
              FleetCell(
                trip.vehicleRegistrationNumber ?? l10n.dash,
                strong: true,
              ),
              FleetCell(trip.driverName ?? l10n.noDriver),
              FleetCell(trip.routeName, muted: true),
              FleetStatusChip.trip(
                l10n,
                trip.status,
                stale: trip.isStale ?? false,
              ),
              FleetCell(
                trip.updatedAt == null
                    ? l10n.dash
                    : when(l10n, trip.updatedAt!, now: now),
                muted: true,
              ),
            ],
        ],
      ),
      AsyncError(:final error) => FleetMessage(
        title: failureCopy(l10n, error),
        actionLabel: l10n.retry,
        onAction: () {
          ref
              .read(telemetryProvider)
              .emit(TelemetryEvent('fleet_retry', {'screen': 'live'}));
          ref.invalidate(liveTripsProvider(fleetId));
        },
      ),
      _ => const FleetLoadingRows(),
    };
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.liveTitle,
            trailing: FleetTextButton(
              label: l10n.refresh,
              onPressed: () => ref.invalidate(liveTripsProvider(fleetId)),
            ),
          ),
          if (trips.hasError && trips.hasValue) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                l10n.liveOutOfDate,
                style: TroskyTypography.body13SemiBold.copyWith(
                  color: TroskyColors.amberTextDeep,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
          ],
          if (placed.isNotEmpty) ...[
            FleetMap(
              key: ValueKey(fleetId),
              trips: placed,
              outOfDate: trips.hasError,
            ),
            if (placed.length < trips.value!.length)
              Padding(
                padding: const EdgeInsets.only(top: TroskySpacing.s8),
                child: Text(
                  l10n.mapSomeMissing(placed.length, trips.value!.length),
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(height: TroskySpacing.s16),
          ],
          body,
        ],
      ),
    );
  }
}
