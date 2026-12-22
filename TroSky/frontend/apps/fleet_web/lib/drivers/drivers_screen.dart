import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/providers.dart';
import '../app/telemetry.dart';
import '../common/csv.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/list_filter.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';
import 'assign_driver_dialog.dart';

/// F-08, the fleet's drivers and their vehicles (derived from A:Drivers'
/// table).
class DriversScreen extends ConsumerStatefulWidget {
  const DriversScreen({super.key});

  @override
  ConsumerState<DriversScreen> createState() => _DriversScreenState();
}

class _DriversScreenState extends ConsumerState<DriversScreen> {
  final _search = TextEditingController();
  String _query = '';
  ApprovalStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _filtered(String by) => ref
      .read(telemetryProvider)
      .emit(
        TelemetryEvent('fleet_list_filtered', {'list': 'drivers', 'by': by}),
      );

  void _find(String query) {
    // Once per search, not per letter.
    if (_query.isEmpty && query.isNotEmpty) _filtered('search');
    setState(() => _query = query);
  }

  void _pick(ApprovalStatus? status) {
    if (status != null) _filtered('status');
    setState(() => _status = status);
  }

  void _clear() {
    _search.clear();
    setState(() {
      _query = '';
      _status = null;
    });
  }

  Widget _filter(AppLocalizations l10n) => ListFilter(
    controller: _search,
    label: l10n.searchDrivers,
    status: _status,
    onQuery: _find,
    onStatus: _pick,
  );

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('fleet_drivers_opened'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetGate(
      screen: 'drivers',
      builder: (context, fleet) {
        final drivers = ref.watch(fleetDriversProvider(fleet.id));
        final vehicles = ref.watch(fleetVehiclesProvider(fleet.id)).value;
        final all = drivers.value ?? const <FleetDriverResponse>[];
        final shown = [
          for (final d in all)
            if ((_status == null || d.approvalStatus == _status) &&
                matchesQuery(_query, [
                  d.fullName,
                  d.phoneNumber,
                  for (final v in d.vehicles) v.registrationNumber,
                ]))
              d,
        ];
        return FleetPage(
          children: [
            FleetPageTitle(
              title: l10n.navDrivers,
              subtitle: fleet.name,
              action: Wrap(
                spacing: TroskySpacing.s12,
                runSpacing: TroskySpacing.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (shown.isNotEmpty)
                    FleetTextButton(
                      label: l10n.exportCsv,
                      onPressed: () => _export(l10n, shown),
                    ),
                  FleetActionButton(
                    label: l10n.driverAssign,
                    onPressed: vehicles == null || vehicles.isEmpty
                        ? null
                        : () => showAssignDriverDialog(
                            context,
                            fleetId: fleet.id,
                            vehicles: vehicles,
                          ),
                  ),
                ],
              ),
            ),
            if (all.isNotEmpty) _filter(l10n),
            FleetCard(
              child: switch (drivers) {
                AsyncData(:final value) when value.isEmpty => FleetMessage(
                  title: l10n.driversEmpty,
                  body: vehicles != null && vehicles.isEmpty
                      ? l10n.driversEmptyNoVehicles
                      : l10n.driversEmptyBody,
                ),
                AsyncData() when shown.isEmpty => FleetMessage(
                  title: l10n.searchNone,
                  actionLabel: l10n.searchClear,
                  onAction: _clear,
                ),
                AsyncData() => FleetTable(
                  columns: [
                    l10n.colDriver,
                    l10n.colPhone,
                    l10n.colVehicles,
                    l10n.colStatus,
                  ],
                  flex: const [3, 3, 3, 2],
                  rows: [
                    for (final d in shown)
                      [
                        FleetCell(
                          d.fullName ?? l10n.driverNoName,
                          strong: true,
                        ),
                        FleetCell(d.phoneNumber, muted: true),
                        FleetCell(
                          d.vehicles
                              .map((v) => v.registrationNumber)
                              .join(', '),
                        ),
                        FleetStatusChip.approval(l10n, d.approvalStatus),
                      ],
                  ],
                ),
                AsyncError(:final error) => FleetMessage(
                  title: failureCopy(l10n, error),
                  actionLabel: l10n.retry,
                  onAction: () {
                    ref
                        .read(telemetryProvider)
                        .emit(
                          TelemetryEvent('fleet_retry', {'screen': 'drivers'}),
                        );
                    ref.invalidate(fleetDriversProvider(fleet.id));
                  },
                ),
                _ => const FleetLoadingRows(),
              },
            ),
          ],
        );
      },
    );
  }

  /// What the table shows, filter included.
  void _export(AppLocalizations l10n, List<FleetDriverResponse> shown) =>
      exportCsv(
        context,
        ref,
        name: 'drivers',
        today: ref.read(clockProvider)(),
        rows: [
          [l10n.colDriver, l10n.colPhone, l10n.colVehicles, l10n.colStatus],
          for (final d in shown)
            [
              d.fullName ?? '',
              d.phoneNumber,
              d.vehicles.map((v) => v.registrationNumber).join(', '),
              approvalLabel(l10n, d.approvalStatus),
            ],
        ],
      );
}
