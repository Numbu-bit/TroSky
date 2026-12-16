import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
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
        return FleetPage(
          children: [
            FleetPageTitle(
              title: l10n.navVehicles,
              subtitle: switch (vehicles) {
                AsyncData(:final value) => _counts(l10n, value),
                _ => fleet.name,
              },
              action: FleetActionButton(
                label: l10n.vehicleAdd,
                onPressed: () => showAddVehicleDialog(context, fleet.id),
              ),
            ),
            FleetCard(
              child: switch (vehicles) {
                AsyncData(:final value) when value.isEmpty => FleetMessage(
                  title: l10n.vehiclesEmpty,
                  body: l10n.vehiclesEmptyBody,
                ),
                AsyncData(:final value) => FleetTable(
                  columns: [
                    l10n.colRegistration,
                    l10n.colType,
                    l10n.colMakeModel,
                    l10n.colSeats,
                    l10n.colStatus,
                  ],
                  flex: const [2, 2, 3, 1, 3],
                  rowLabels: [
                    for (final v in value)
                      l10n.vehicleRowLabel(
                        v.registrationNumber,
                        approvalLabel(l10n, v.status),
                      ),
                  ],
                  onRowTap: (i) {
                    ref
                        .read(telemetryProvider)
                        .emit(TelemetryEvent('fleet_vehicle_opened'));
                    context.go('/vehicles/${value[i].id}');
                  },
                  rows: [
                    for (final v in value)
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
