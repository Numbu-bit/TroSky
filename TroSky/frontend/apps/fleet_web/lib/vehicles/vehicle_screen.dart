import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/routes.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../drivers/assign_driver_dialog.dart';
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';
import 'edit_vehicle_dialog.dart';
import 'seat_layout_editor.dart';
import 'upload_document_dialog.dart';
import 'vehicles_screen.dart';

/// F-05 to F-08 for one vehicle (derived from A:Drivers' detail cards):
/// its details, documents, seat layout and drivers.
class VehicleScreen extends ConsumerWidget {
  const VehicleScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final back = Align(
      alignment: Alignment.centerLeft,
      child: FleetTextButton(
        label: l10n.backToVehicles,
        onPressed: () => context.go(FleetRoute.vehicles.path),
      ),
    );
    final vehicle = ref.watch(vehicleProvider(vehicleId));
    return switch (vehicle) {
      AsyncData(:final value) => FleetPage(
        children: [
          FleetPageTitle(
            leading: back,
            title: value.registrationNumber,
            subtitle: l10n.vehicleSubtitle(
              vehicleTypeLabel(l10n, value.vehicleType),
              makeModel(l10n, value),
            ),
            action: FleetStatusChip.approval(l10n, value.status),
          ),
          if (value.status != ApprovalStatus.approved)
            FleetNote(l10n.vehicleNotApproved),
          _Details(vehicle: value),
          _Documents(vehicleId: vehicleId),
          _SeatLayout(vehicle: value),
          _Drivers(vehicle: value),
        ],
      ),
      AsyncError(:final error) => FleetPage(
        children: [
          back,
          FleetCard(
            child: FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: error is NotFoundFailure ? null : l10n.retry,
              onAction: () => ref.invalidate(vehicleProvider(vehicleId)),
            ),
          ),
        ],
      ),
      _ => FleetPage(
        children: [
          back,
          const FleetCard(child: FleetLoadingRows()),
        ],
      ),
    };
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.vehicle});

  final VehicleResponse vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final layout = ref.watch(seatLayoutProvider(vehicle.id));
    final facts = [
      (l10n.vehicleType, vehicleTypeLabel(l10n, vehicle.vehicleType)),
      (l10n.vehicleMake, vehicle.make ?? l10n.dash),
      (l10n.vehicleModel, vehicle.model ?? l10n.dash),
      (l10n.vehicleYear, vehicle.year?.toString() ?? l10n.dash),
      (l10n.vehicleCapacity, '${vehicle.capacity}'),
      (l10n.vehicleAdded, date(vehicle.createdAt.toLocal())),
    ];
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.vehicleDetails,
            trailing: FleetTextButton(
              label: l10n.edit,
              spoken: l10n.vehicleEditTitle(vehicle.registrationNumber),
              // The form checks the capacity against the seats, so it
              // waits for them (none is an answer too).
              onPressed: layout.hasValue
                  ? () => showEditVehicleDialog(
                      context,
                      vehicle: vehicle,
                      seats: layout.value?.totalSeats,
                    )
                  : null,
            ),
          ),
          Wrap(
            spacing: TroskySpacing.s32,
            runSpacing: TroskySpacing.s16,
            children: [
              for (final (label, value) in facts)
                MergeSemantics(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                      Text(
                        value,
                        style: TroskyTypography.body14SemiBold.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Documents extends ConsumerWidget {
  const _Documents({required this.vehicleId});

  final String vehicleId;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    VehicleDocumentResponse doc,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('fleet_document_viewed', {
            'type': doc.documentType.name,
          }),
        );
    final result = await ref
        .read(fleetRepositoryProvider)
        .vehicleDocumentDownloadUrl(vehicleId, doc.id);
    final uri = switch (result) {
      Ok(:final value) => Uri.tryParse(value.downloadUrl),
      Err() => null,
    };
    // Only a web address opens: never a javascript: or data: link. Plain
    // http only outside production (local MinIO links).
    final httpAllowed = ref.read(envProvider).deployEnv != DeployEnv.prod;
    final safe =
        uri != null &&
        uri.hasAuthority &&
        (uri.isScheme('https') || (httpAllowed && uri.isScheme('http')));
    if (safe && await launchUrl(uri, webOnlyWindowName: '_blank')) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.failureOrNull == null
              ? l10n.docOpenFailed
              : failureCopy(l10n, result.failureOrNull!),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final docs = ref.watch(vehicleDocumentsProvider(vehicleId));
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.docTitle,
            trailing: FleetTextButton(
              label: l10n.docUpload,
              onPressed: () => showUploadDocumentDialog(context, vehicleId),
            ),
          ),
          switch (docs) {
            AsyncData(:final value) when value.isEmpty => FleetMessage(
              title: l10n.docEmpty,
              body: l10n.docEmptyBody,
            ),
            AsyncData(:final value) => FleetTable(
              columns: [
                l10n.colDocument,
                l10n.colExpires,
                l10n.colUploaded,
                l10n.colStatus,
              ],
              flex: const [3, 2, 2, 3],
              rowLabels: [
                for (final d in value)
                  l10n.docRowLabel(
                    documentTypeLabel(l10n, d.documentType),
                    documentStatusLabel(l10n, d.status),
                  ),
              ],
              onRowTap: (i) => _open(context, ref, value[i]),
              rows: [
                for (final d in value)
                  [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FleetCell(documentTypeLabel(l10n, d.documentType)),
                        if (d.rejectionReason case final reason?)
                          Text(
                            reason,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TroskyTypography.body12Regular.copyWith(
                              color: TroskyColors.textRedOnTint,
                            ),
                          ),
                      ],
                    ),
                    FleetCell(
                      d.expiryDate == null ? l10n.dash : date(d.expiryDate!),
                      muted: true,
                    ),
                    FleetCell(date(d.createdAt.toLocal()), muted: true),
                    FleetStatusChip.document(l10n, d.status),
                  ],
              ],
            ),
            AsyncError(:final error) => FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () =>
                  ref.invalidate(vehicleDocumentsProvider(vehicleId)),
            ),
            _ => const FleetLoadingRows(rows: 2),
          },
        ],
      ),
    );
  }
}

class _SeatLayout extends ConsumerWidget {
  const _SeatLayout({required this.vehicle});

  final VehicleResponse vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final layout = ref.watch(seatLayoutProvider(vehicle.id));
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.seatsTitle,
            trailing: layout.hasValue
                ? FleetTextButton(
                    label: layout.value == null
                        ? l10n.seatsSetUp
                        : l10n.seatsEdit,
                    onPressed: () => showSeatLayoutEditor(
                      context,
                      vehicle: vehicle,
                      layout: layout.value,
                    ),
                  )
                : null,
          ),
          switch (layout) {
            AsyncData(value: null) => FleetMessage(
              title: l10n.seatsEmpty,
              body: l10n.seatsEmptyBody,
            ),
            AsyncData(value: final layout?) => Text(
              l10n.seatsSummary(
                layout.totalSeats,
                layout.rows,
                layout.columns,
                layout.name ?? '',
              ),
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            AsyncError(:final error) => FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () => ref.invalidate(seatLayoutProvider(vehicle.id)),
            ),
            _ => const FleetLoadingRows(rows: 1),
          },
        ],
      ),
    );
  }
}

class _Drivers extends ConsumerWidget {
  const _Drivers({required this.vehicle});

  final VehicleResponse vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final drivers = ref.watch(fleetDriversProvider(vehicle.fleetId));
    final approved = vehicle.status == ApprovalStatus.approved;
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(
            l10n.driversTitle,
            trailing: FleetTextButton(
              label: l10n.driverAssign,
              onPressed: () => showAssignDriverDialog(
                context,
                fleetId: vehicle.fleetId,
                vehicle: vehicle,
              ),
            ),
          ),
          switch (drivers) {
            AsyncData(:final value) => () {
              final here = [
                for (final d in value)
                  if (d.vehicles.any((v) => v.vehicleId == vehicle.id)) d,
              ];
              if (here.isEmpty) {
                return FleetMessage(
                  title: l10n.vehicleNoDrivers,
                  body: approved ? null : l10n.vehicleNoDriversPending,
                );
              }
              return Column(
                children: [
                  for (final d in here)
                    _DriverLine(
                      driver: d,
                      onRemove: () => confirmUnassign(
                        context,
                        ref,
                        fleetId: vehicle.fleetId,
                        vehicleId: vehicle.id,
                        registration: vehicle.registrationNumber,
                        driverId: d.driverId,
                        driverName: d.fullName ?? l10n.driverNoName,
                      ),
                    ),
                ],
              );
            }(),
            AsyncError(:final error) => FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () =>
                  ref.invalidate(fleetDriversProvider(vehicle.fleetId)),
            ),
            _ => const FleetLoadingRows(rows: 2),
          },
        ],
      ),
    );
  }
}

class _DriverLine extends StatelessWidget {
  const _DriverLine({required this.driver, required this.onRemove});

  final FleetDriverResponse driver;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: TroskyColors.dividerSubtle)),
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FleetCell(driver.fullName ?? l10n.driverNoName),
                  FleetCell(driver.phoneNumber, muted: true),
                ],
              ),
            ),
          ),
          FleetStatusChip.approval(l10n, driver.approvalStatus),
          const SizedBox(width: TroskySpacing.s8),
          Semantics(
            label: l10n.unassignLabel(driver.fullName ?? l10n.driverNoName),
            excludeSemantics: true,
            button: true,
            child: FleetTextButton(
              label: l10n.unassign,
              color: TroskyColors.redDark,
              onPressed: onRemove,
            ),
          ),
        ],
      ),
    );
  }
}
