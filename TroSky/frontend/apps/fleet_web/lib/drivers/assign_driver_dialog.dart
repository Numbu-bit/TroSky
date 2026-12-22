import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/fleet_dropdown.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';

/// F-08, a driver for a vehicle: found by the phone number they signed up
/// with (`GET /fleets/driver-lookup`, which shows only part of it), then
/// assigned. With no [vehicle], the owner picks one of [vehicles].
Future<void> showAssignDriverDialog(
  BuildContext context, {
  required String fleetId,
  VehicleResponse? vehicle,
  List<VehicleResponse> vehicles = const [],
}) => showDialog<void>(
  context: context,
  builder: (_) => AssignDriverDialog(
    fleetId: fleetId,
    vehicle: vehicle,
    vehicles: vehicles,
  ),
);

class AssignDriverDialog extends ConsumerStatefulWidget {
  const AssignDriverDialog({
    super.key,
    required this.fleetId,
    this.vehicle,
    this.vehicles = const [],
  });

  final String fleetId;
  final VehicleResponse? vehicle;
  final List<VehicleResponse> vehicles;

  @override
  ConsumerState<AssignDriverDialog> createState() => _AssignDriverDialogState();
}

class _AssignDriverDialogState extends ConsumerState<AssignDriverDialog> {
  final _phone = TextEditingController();
  DriverLookupResponse? _driver;
  late VehicleResponse? _vehicle =
      widget.vehicle ?? widget.vehicles.firstOrNull;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    final l10n = AppLocalizations.of(context);
    final phone = tryNormalizePhoneNumber(_phone.text);
    if (phone == null) {
      setState(() => _error = l10n.driverPhoneInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _driver = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final result = await ref.read(fleetRepositoryProvider).lookupDriver(phone);
    if (!mounted) return;
    telemetry.emit(
      TelemetryEvent('fleet_driver_lookup', {'found': result.isOk}),
    );
    setState(() {
      _busy = false;
      switch (result) {
        case Ok(:final value):
          _driver = value;
        case Err(failure: NotFoundFailure()):
          _error = l10n.driverNotFound;
        case Err(:final failure):
          _error = failureCopy(l10n, failure);
      }
    });
  }

  Future<void> _assign() async {
    final l10n = AppLocalizations.of(context);
    final driver = _driver;
    final vehicle = _vehicle;
    if (driver == null) return _find();
    if (vehicle == null) {
      setState(() => _error = l10n.driverNoVehicle);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(fleetRepositoryProvider)
        .assignDriver(vehicle.id, driver.driverId);
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('fleet_driver_assigned'));
        ref.invalidate(fleetDriversProvider(widget.fleetId));
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_driver_assign_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = failure is ConflictFailure
              ? l10n.driverAlreadyAssigned
              : failureCopy(l10n, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final driver = _driver;
    final fixed = widget.vehicle;
    return FleetDialog(
      title: fixed == null
          ? l10n.driverAssignTitle
          : l10n.driverAssignTo(fixed.registrationNumber),
      actionLabel: driver == null ? l10n.driverFind : l10n.driverAssign,
      busy: _busy,
      onAction: _assign,
      children: [
        FleetField(
          label: l10n.driverPhone,
          field: TroskyInputField(
            controller: _phone,
            label: l10n.driverPhone,
            hintText: l10n.driverPhoneHint,
            helperText: l10n.driverPhoneHelp,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              LengthLimitingTextInputFormatter(16),
            ],
            enabled: !_busy,
            // A new number is a new search.
            onChanged: (_) {
              if (_driver != null) setState(() => _driver = null);
            },
            onSubmitted: (_) => _find(),
          ),
        ),
        if (driver != null)
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
            child: _Found(driver: driver),
          ),
        if (fixed == null && widget.vehicles.isNotEmpty)
          FleetField(
            label: l10n.driverVehicle,
            field: FleetDropdown<VehicleResponse>(
              label: l10n.driverVehicle,
              value: _vehicle!,
              items: widget.vehicles,
              itemLabel: (v) => v.registrationNumber,
              onChanged: _busy ? null : (v) => setState(() => _vehicle = v),
            ),
          ),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }
}

/// The driver the number belongs to: their name, the masked number.
class _Found extends StatelessWidget {
  const _Found({required this.driver});

  final DriverLookupResponse driver;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(TroskySpacing.s14),
        decoration: BoxDecoration(
          color: TroskyColors.background,
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    driver.fullName ?? l10n.driverNoName,
                    style: TroskyTypography.body14SemiBold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                  Text(
                    driver.phoneNumber,
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            FleetStatusChip.approval(l10n, driver.approvalStatus),
          ],
        ),
      ),
    );
  }
}

/// Takes [driver] off [vehicle], after the owner confirms.
Future<void> confirmUnassign(
  BuildContext context,
  WidgetRef ref, {
  required String fleetId,
  required String vehicleId,
  required String registration,
  required String driverId,
  required String driverName,
}) async {
  final l10n = AppLocalizations.of(context);
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: TroskyColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TroskyRadii.r24),
      ),
      title: Text(
        l10n.unassignTitle,
        style: TroskyTypography.heading20ExtraBold.copyWith(
          color: TroskyColors.textPrimary,
        ),
      ),
      content: Text(
        l10n.unassignBody(driverName, registration),
        style: TroskyTypography.body14Regular.copyWith(
          color: TroskyColors.textBody,
        ),
      ),
      actions: [
        FleetTextButton(
          label: l10n.cancel,
          color: TroskyColors.textSecondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
        FleetTextButton(
          label: l10n.unassign,
          color: TroskyColors.redDark,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;
  final telemetry = ref.read(telemetryProvider);
  final messenger = ScaffoldMessenger.of(context);
  final result = await ref
      .read(fleetRepositoryProvider)
      .unassignDriver(vehicleId, driverId);
  if (result case Err(:final failure)) {
    telemetry.emit(
      TelemetryEvent('fleet_driver_assign_failed', {
        'reason': failureReason(failure),
      }),
    );
    messenger.showSnackBar(SnackBar(content: Text(failureCopy(l10n, failure))));
    return;
  }
  telemetry.emit(TelemetryEvent('fleet_driver_unassigned'));
  ref.invalidate(fleetDriversProvider(fleetId));
}
