import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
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
        return FleetPage(
          children: [
            FleetPageTitle(
              title: l10n.navDrivers,
              subtitle: fleet.name,
              action: FleetActionButton(
                label: l10n.driverAssign,
                onPressed: vehicles == null || vehicles.isEmpty
                    ? null
                    : () => showAssignDriverDialog(
                        context,
                        fleetId: fleet.id,
                        vehicles: vehicles,
                      ),
              ),
            ),
            FleetCard(
              child: switch (drivers) {
                AsyncData(:final value) when value.isEmpty => FleetMessage(
                  title: l10n.driversEmpty,
                  body: vehicles != null && vehicles.isEmpty
                      ? l10n.driversEmptyNoVehicles
                      : l10n.driversEmptyBody,
                ),
                AsyncData(:final value) => FleetTable(
                  columns: [
                    l10n.colDriver,
                    l10n.colPhone,
                    l10n.colVehicles,
                    l10n.colStatus,
                  ],
                  flex: const [3, 3, 3, 2],
                  rows: [
                    for (final d in value)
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
}
