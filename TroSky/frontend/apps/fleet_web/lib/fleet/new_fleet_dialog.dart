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
import '../l10n/app_localizations.dart';
import 'fleet_providers.dart';

/// F-03, a new fleet: its name and what it runs. It becomes the fleet the
/// pages show.
Future<void> showNewFleetDialog(BuildContext context) =>
    showDialog<void>(context: context, builder: (_) => const NewFleetDialog());

class NewFleetDialog extends ConsumerStatefulWidget {
  const NewFleetDialog({super.key});

  @override
  ConsumerState<NewFleetDialog> createState() => _NewFleetDialogState();
}

class _NewFleetDialogState extends ConsumerState<NewFleetDialog> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    if (name.length < 2 || name.length > 200) {
      setState(() => _error = l10n.fleetNameInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final description = _description.text.trim();
    final repository = ref.read(fleetRepositoryProvider);
    final before = {
      for (final fleet in ref.read(fleetsProvider).value ?? <FleetResponse>[])
        fleet.id,
    };
    var result = await repository.createFleet(
      FleetCreateRequest(
        name: name,
        description: description.isEmpty ? null : description,
      ),
    );
    // The backend takes no Idempotency-Key here (gap G37): when the answer
    // is lost, look for the fleet before the owner presses again and makes
    // a second one.
    if (result case Err(failure: NetworkFailure() || TimeoutFailure())) {
      final created = await _findCreated(repository, name, before);
      if (created != null) result = Ok(created);
    }
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        telemetry.emit(TelemetryEvent('fleet_created'));
        ref.invalidate(fleetsProvider);
        ref.read(selectedFleetIdProvider.notifier).select(value.id);
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_create_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = failureCopy(l10n, failure);
        });
    }
  }

  static Future<FleetResponse?> _findCreated(
    FleetRepository repository,
    String name,
    Set<String> before,
  ) async {
    final fleets = await repository.listFleets();
    if (fleets case Ok(:final value)) {
      for (final fleet in value) {
        if (!before.contains(fleet.id) && fleet.name == name) return fleet;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FleetDialog(
      title: l10n.fleetNewTitle,
      actionLabel: l10n.fleetCreate,
      busy: _busy,
      onAction: _submit,
      children: [
        FleetField(
          label: l10n.fleetName,
          field: TroskyInputField(
            controller: _name,
            label: l10n.fleetName,
            hintText: l10n.fleetNameHint,
            textCapitalization: TextCapitalization.words,
            inputFormatters: [LengthLimitingTextInputFormatter(200)],
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.fleetDescription,
          field: TroskyInputField(
            controller: _description,
            label: l10n.fleetDescription,
            hintText: l10n.fleetDescriptionHint,
            helperText: l10n.optional,
            textCapitalization: TextCapitalization.sentences,
            inputFormatters: [LengthLimitingTextInputFormatter(1000)],
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }
}
