import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/form_frame.dart';
import '../l10n/app_localizations.dart';
import 'fleet_providers.dart';

/// F-03, a fleet's name and what it runs (`PATCH /fleets/{id}`).
Future<void> showEditFleetDialog(BuildContext context, FleetResponse fleet) =>
    showDialog<void>(
      context: context,
      builder: (_) => EditFleetDialog(fleet: fleet),
    );

class EditFleetDialog extends ConsumerStatefulWidget {
  const EditFleetDialog({super.key, required this.fleet});

  final FleetResponse fleet;

  @override
  ConsumerState<EditFleetDialog> createState() => _EditFleetDialogState();
}

class _EditFleetDialogState extends ConsumerState<EditFleetDialog> {
  late final _name = TextEditingController(text: widget.fleet.name);
  late final _description = TextEditingController(
    text: widget.fleet.description ?? '',
  );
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
    final description = _description.text.trim();
    final request = FleetUpdateRequest(
      name: name == widget.fleet.name ? null : name,
      // An empty one is saved as empty.
      description: description == (widget.fleet.description ?? '')
          ? null
          : description,
    );
    if (request == const FleetUpdateRequest()) {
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
        .updateFleet(widget.fleet.id, request);
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('fleet_edited'));
        ref.invalidate(fleetsProvider);
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_edit_failed', {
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
    return FleetDialog(
      title: l10n.fleetEditTitle,
      actionLabel: l10n.save,
      busy: _busy,
      onAction: _submit,
      children: [
        FleetField(
          label: l10n.fleetName,
          field: FleetInput(
            controller: _name,
            label: l10n.fleetName,
            hint: l10n.fleetNameHint,
            caps: TextCapitalization.words,
            max: 200,
            enabled: !_busy,
          ),
        ),
        FleetField(
          label: l10n.fleetDescription,
          field: FleetInput(
            controller: _description,
            label: l10n.fleetDescription,
            hint: l10n.fleetDescriptionHint,
            helper: l10n.optional,
            caps: TextCapitalization.sentences,
            max: 1000,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
        ),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }
}
