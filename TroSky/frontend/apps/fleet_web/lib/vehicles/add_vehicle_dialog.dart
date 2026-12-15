import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/fleet_dropdown.dart';
import '../common/form_frame.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';

/// F-05, a new vehicle in [fleetId]: TroSky checks it before it can run
/// trips. Opens the vehicle once it is added.
Future<void> showAddVehicleDialog(BuildContext context, String fleetId) =>
    showDialog<void>(
      context: context,
      builder: (_) => AddVehicleDialog(fleetId: fleetId),
    );

class AddVehicleDialog extends ConsumerStatefulWidget {
  const AddVehicleDialog({super.key, required this.fleetId});

  final String fleetId;

  @override
  ConsumerState<AddVehicleDialog> createState() => _AddVehicleDialogState();
}

class _AddVehicleDialogState extends ConsumerState<AddVehicleDialog> {
  final _registration = TextEditingController();
  final _make = TextEditingController();
  final _model = TextEditingController();
  final _year = TextEditingController();
  final _capacity = TextEditingController();
  VehicleType _type = VehicleType.minibus;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_registration, _make, _model, _year, _capacity]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _check(AppLocalizations l10n) {
    final registration = _registration.text.trim();
    if (registration.length < 3 || registration.length > 20) {
      return l10n.vehicleRegistrationInvalid;
    }
    final capacity = int.tryParse(_capacity.text.trim());
    if (capacity == null || capacity < 1 || capacity > 200) {
      return l10n.vehicleCapacityInvalid;
    }
    final year = _year.text.trim();
    if (year.isNotEmpty) {
      final value = int.tryParse(year);
      if (value == null || value < 1970 || value > 2100) {
        return l10n.vehicleYearInvalid;
      }
    }
    return null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final problem = _check(l10n);
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String? text(TextEditingController c) {
      final value = c.text.trim();
      return value.isEmpty ? null : value;
    }

    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(fleetRepositoryProvider)
        .createVehicle(
          widget.fleetId,
          VehicleCreateRequest(
            registrationNumber: _registration.text.trim().toUpperCase(),
            vehicleType: _type,
            make: text(_make),
            model: text(_model),
            year: int.tryParse(_year.text.trim()),
            capacity: int.parse(_capacity.text.trim()),
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        telemetry.emit(
          TelemetryEvent('fleet_vehicle_added', {'type': _type.name}),
        );
        ref
          ..invalidate(fleetVehiclesProvider(widget.fleetId))
          ..invalidate(fleetSummaryProvider(widget.fleetId));
        final router = GoRouter.of(context);
        Navigator.of(context).pop();
        router.go('/vehicles/${value.id}');
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_vehicle_add_failed', {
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
      title: l10n.vehicleAddTitle,
      actionLabel: l10n.vehicleAdd,
      busy: _busy,
      onAction: _submit,
      children: [
        FleetField(
          label: l10n.vehicleRegistration,
          field: FleetInput(
            controller: _registration,
            label: l10n.vehicleRegistration,
            hint: l10n.vehicleRegistrationHint,
            caps: TextCapitalization.characters,
            max: 20,
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.vehicleType,
          field: FleetDropdown<VehicleType>(
            label: l10n.vehicleType,
            value: _type,
            items: VehicleType.values,
            itemLabel: (t) => vehicleTypeLabel(l10n, t),
            onChanged: _busy ? null : (t) => setState(() => _type = t),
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
            helper: l10n.optional,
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
            helper: l10n.optional,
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
            helper: l10n.optional,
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
