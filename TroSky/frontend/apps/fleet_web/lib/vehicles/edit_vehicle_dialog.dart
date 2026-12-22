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
import '../common/form_frame.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';

/// F-05, a vehicle's make, model, year and passengers
/// (`PATCH /vehicles/{id}`). [seats] is its seat layout's count, when it
/// has one: the vehicle can't take fewer passengers than that.
Future<void> showEditVehicleDialog(
  BuildContext context, {
  required VehicleResponse vehicle,
  int? seats,
}) => showDialog<void>(
  context: context,
  builder: (_) => EditVehicleDialog(vehicle: vehicle, seats: seats),
);

class EditVehicleDialog extends ConsumerStatefulWidget {
  const EditVehicleDialog({super.key, required this.vehicle, this.seats});

  final VehicleResponse vehicle;
  final int? seats;

  @override
  ConsumerState<EditVehicleDialog> createState() => _EditVehicleDialogState();
}

class _EditVehicleDialogState extends ConsumerState<EditVehicleDialog> {
  VehicleResponse get _vehicle => widget.vehicle;

  late final _make = TextEditingController(text: _vehicle.make ?? '');
  late final _model = TextEditingController(text: _vehicle.model ?? '');
  late final _year = TextEditingController(text: '${_vehicle.year ?? ''}');
  late final _capacity = TextEditingController(text: '${_vehicle.capacity}');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_make, _model, _year, _capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _check(AppLocalizations l10n) {
    final capacity = int.tryParse(_capacity.text.trim());
    if (capacity == null || capacity < 1 || capacity > 200) {
      return l10n.vehicleCapacityInvalid;
    }
    if (widget.seats case final seats? when capacity < seats) {
      return l10n.vehicleCapacityBelowSeats(seats);
    }
    final year = _year.text.trim();
    if (year.isNotEmpty) {
      final value = int.tryParse(year);
      if (value == null || value < 1970 || value > 2100) {
        return l10n.vehicleYearInvalid;
      }
    }
    // The backend skips a null, so a saved value can't be emptied.
    final emptied =
        (_vehicle.make != null && _make.text.trim().isEmpty) ||
        (_vehicle.model != null && _model.text.trim().isEmpty) ||
        (_vehicle.year != null && year.isEmpty);
    return emptied ? l10n.vehicleKeepValue : null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final problem = _check(l10n);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    String? changed(TextEditingController c, String? before) {
      final value = c.text.trim();
      return value.isEmpty || value == before ? null : value;
    }

    final year = int.tryParse(_year.text.trim());
    final capacity = int.parse(_capacity.text.trim());
    final request = VehicleUpdateRequest(
      make: changed(_make, _vehicle.make),
      model: changed(_model, _vehicle.model),
      year: year == _vehicle.year ? null : year,
      capacity: capacity == _vehicle.capacity ? null : capacity,
    );
    if (request == const VehicleUpdateRequest()) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(fleetRepositoryProvider)
        .updateVehicle(_vehicle.id, request);
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('fleet_vehicle_edited'));
        ref
          ..invalidate(vehicleProvider(_vehicle.id))
          ..invalidate(fleetVehiclesProvider(_vehicle.fleetId));
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_vehicle_edit_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = failureCopy(l10n, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final digits = [FilteringTextInputFormatter.digitsOnly];
    return FleetDialog(
      title: l10n.vehicleEditTitle(_vehicle.registrationNumber),
      actionLabel: l10n.save,
      busy: _busy,
      onAction: _submit,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
          child: Text(
            l10n.vehicleEditNote,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ),
        FleetField(
          label: l10n.vehicleCapacity,
          field: FleetInput(
            controller: _capacity,
            label: l10n.vehicleCapacity,
            hint: l10n.vehicleCapacityHint,
            keyboard: TextInputType.number,
            formatters: digits,
            max: 3,
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.vehicleMake,
          field: FleetInput(
            controller: _make,
            label: l10n.vehicleMake,
            hint: l10n.vehicleMakeHint,
            caps: TextCapitalization.words,
            max: 100,
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.vehicleModel,
          field: FleetInput(
            controller: _model,
            label: l10n.vehicleModel,
            hint: l10n.vehicleModelHint,
            caps: TextCapitalization.words,
            max: 100,
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.vehicleYear,
          field: FleetInput(
            controller: _year,
            label: l10n.vehicleYear,
            hint: l10n.vehicleYearHint,
            keyboard: TextInputType.number,
            formatters: digits,
            max: 4,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }
}
