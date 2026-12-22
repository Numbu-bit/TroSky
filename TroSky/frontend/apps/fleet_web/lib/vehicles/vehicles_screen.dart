import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
import 'add_vehicle_dialog.dart';

/// F-05, the fleet's vehicles (derived from A:Fleet's table). A row opens
/// the vehicle.
class VehiclesScreen extends ConsumerStatefulWidget {
  const VehiclesScreen({super.key});

  @override
  ConsumerState<VehiclesScreen> createState() => _VehiclesScreenState();
}

class _VehiclesScreenState extends ConsumerState<VehiclesScreen> {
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
        TelemetryEvent('fleet_list_filtered', {'list': 'vehicles', 'by': by}),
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
    label: l10n.searchVehicles,
    status: _status,
    onQuery: _find,
    onStatus: _pick,
  );

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('fleet_vehicles_opened'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetGate(
      screen: 'vehicles',
      builder: (context, fleet) {
        final vehicles = ref.watch(fleetVehiclesProvider(fleet.id));
        final all = vehicles.value ?? const <VehicleResponse>[];
        final shown = [
          for (final v in all)
            if ((_status == null || v.status == _status) &&
                matchesQuery(_query, [v.registrationNumber, v.make, v.model]))
              v,
        ];
        return FleetPage(
          children: [
            FleetPageTitle(
              title: l10n.navVehicles,
              subtitle: switch (vehicles) {
                AsyncData(:final value) => _counts(l10n, value),
                _ => fleet.name,
              },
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
                    label: l10n.vehicleAdd,
                    onPressed: () => showAddVehicleDialog(context, fleet.id),
                  ),
                ],
              ),
            ),
            if (all.isNotEmpty) _filter(l10n),
            FleetCard(
              child: switch (vehicles) {
                AsyncData(:final value) when value.isEmpty => FleetMessage(
                  title: l10n.vehiclesEmpty,
                  body: l10n.vehiclesEmptyBody,
                ),
                AsyncData() when shown.isEmpty => FleetMessage(
                  title: l10n.searchNone,
                  actionLabel: l10n.searchClear,
                  onAction: _clear,
                ),
                AsyncData() => FleetTable(
                  columns: [
                    l10n.colRegistration,
                    l10n.colType,
                    l10n.colMakeModel,
                    l10n.colSeats,
                    l10n.colStatus,
                  ],
                  flex: const [2, 2, 3, 1, 3],
                  rowLabels: [
                    for (final v in shown)
                      l10n.vehicleRowLabel(
                        v.registrationNumber,
                        approvalLabel(l10n, v.status),
                      ),
                  ],
                  onRowTap: (i) {
                    ref
                        .read(telemetryProvider)
                        .emit(TelemetryEvent('fleet_vehicle_opened'));
                    context.go('/vehicles/${shown[i].id}');
                  },
                  rows: [
                    for (final v in shown)
                      [
                        FleetCell(v.registrationNumber, strong: true),
                        FleetCell(vehicleTypeLabel(l10n, v.vehicleType)),
                        FleetCell(
                          makeModel(l10n, v),
                          muted: v.make == null && v.model == null,
                        ),
                        FleetCell('${v.capacity}'),
                        FleetStatusChip.approval(l10n, v.status),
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
                          TelemetryEvent('fleet_retry', {'screen': 'vehicles'}),
                        );
                    ref.invalidate(fleetVehiclesProvider(fleet.id));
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
  void _export(AppLocalizations l10n, List<VehicleResponse> shown) => exportCsv(
    context,
    ref,
    name: 'vehicles',
    today: ref.read(clockProvider)(),
    rows: [
      [
        l10n.colRegistration,
        l10n.colType,
        l10n.vehicleMake,
        l10n.vehicleModel,
        l10n.vehicleYear,
        l10n.colSeats,
        l10n.colStatus,
      ],
      for (final v in shown)
        [
          v.registrationNumber,
          vehicleTypeLabel(l10n, v.vehicleType),
          v.make ?? '',
          v.model ?? '',
          '${v.year ?? ''}',
          '${v.capacity}',
          approvalLabel(l10n, v.status),
        ],
    ],
  );

  static String _counts(AppLocalizations l10n, List<VehicleResponse> all) {
    final approved = all.where((v) => v.status == ApprovalStatus.approved);
    return l10n.vehiclesCount(all.length, approved.length);
  }
}

/// "Toyota Hiace 2019", or a dash.
String makeModel(AppLocalizations l10n, VehicleResponse v) {
  final parts = [v.make, v.model, v.year?.toString()].nonNulls;
  return parts.isEmpty ? l10n.dash : parts.join(' ');
}
