import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/fleet_dropdown.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/form_frame.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_providers.dart';
import '../l10n/app_localizations.dart';
import 'document_picker.dart';

/// F-06, a document for a vehicle: its kind, when it expires, the file.
/// TroSky reviews it before the vehicle is approved.
Future<void> showUploadDocumentDialog(BuildContext context, String vehicleId) =>
    showDialog<void>(
      context: context,
      builder: (_) => UploadDocumentDialog(vehicleId: vehicleId),
    );

/// The kinds a vehicle has; the others are a driver's.
const vehicleDocumentTypes = [
  DocumentType.vehicleRegistration,
  DocumentType.vehicleInsurance,
  DocumentType.roadworthinessCertificate,
  DocumentType.other,
];

class UploadDocumentDialog extends ConsumerStatefulWidget {
  const UploadDocumentDialog({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  ConsumerState<UploadDocumentDialog> createState() =>
      _UploadDocumentDialogState();
}

class _UploadDocumentDialogState extends ConsumerState<UploadDocumentDialog> {
  DocumentType _type = vehicleDocumentTypes.first;
  DateTime? _expiry;
  PickedDocument? _file;
  bool _busy = false;

  /// A big photo is being made smaller; the file before it is gone.
  bool _preparing = false;
  String? _error;

  Future<void> _choose() async {
    final l10n = AppLocalizations.of(context);
    final picked = await ref
        .read(documentPickerProvider)
        .pick(
          onPreparing: () {
            if (!mounted) return;
            setState(() {
              _preparing = true;
              _file = null;
              _error = null;
            });
          },
        );
    if (!mounted || picked == null) return;
    setState(() {
      _preparing = false;
      _error = picked.wrongType
          ? l10n.docWrongType
          : picked.tooLarge
          ? l10n.docTooLarge
          : null;
      _file = _error == null ? picked : null;
    });
  }

  Future<void> _chooseExpiry() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 20),
    );
    if (picked != null && mounted) setState(() => _expiry = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (_preparing) return;
    final file = _file;
    if (file == null) {
      setState(() => _error = l10n.docChooseFirst);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final repository = ref.read(fleetRepositoryProvider);
    Result<VehicleDocumentResponse> result;
    try {
      final bytes = await file.read();
      result = await repository.uploadVehicleDocument(
        widget.vehicleId,
        documentType: _type,
        bytes: bytes,
        filename: file.filename,
        contentType: file.contentType,
        expiryDate: _expiry,
      );
    } on Object {
      // The browser couldn't read the file (moved, or no permission).
      result = const Err(
        UnknownFailure(code: 'FILE_UNREADABLE', message: 'unreadable'),
      );
    }
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(
          TelemetryEvent('fleet_document_uploaded', {'type': _type.name}),
        );
        ref.invalidate(vehicleDocumentsProvider(widget.vehicleId));
        Navigator.of(context).pop();
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_document_upload_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = failure.code == 'FILE_UNREADABLE'
              ? l10n.docUnreadable
              : failureCopy(l10n, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final file = _file;
    final expiry = _expiry;
    return FleetDialog(
      title: l10n.docUploadTitle,
      actionLabel: l10n.docUpload,
      busy: _busy || _preparing,
      onAction: _submit,
      children: [
        FleetField(
          label: l10n.docType,
          field: FleetDropdown<DocumentType>(
            label: l10n.docType,
            value: _type,
            items: vehicleDocumentTypes,
            itemLabel: (t) => documentTypeLabel(l10n, t),
            onChanged: _busy ? null : (t) => setState(() => _type = t),
          ),
        ),
        FleetField(
          label: l10n.docExpiry,
          field: _PickRow(
            text: expiry == null ? l10n.docNoExpiry : date(expiry),
            action: l10n.docExpiryChoose,
            onPressed: _busy ? null : _chooseExpiry,
          ),
        ),
        FleetField(
          label: l10n.docFile,
          field: _PickRow(
            text: _preparing
                ? l10n.docPreparing
                : file == null
                ? l10n.docFileHint
                : l10n.docFileChosen(file.filename, _size(l10n, file.size)),
            action: l10n.docFileChoose,
            onPressed: _busy || _preparing ? null : _choose,
          ),
        ),
        if (_error != null) FleetFormError(_error!),
      ],
    );
  }

  static String _size(AppLocalizations l10n, int bytes) => bytes >= 1024 * 1024
      ? l10n.sizeMb((bytes / (1024 * 1024)).toStringAsFixed(1))
      : l10n.sizeKb((bytes / 1024).ceil());
}

/// A value and a button that changes it, in the input's box.
class _PickRow extends StatelessWidget {
  const _PickRow({
    required this.text,
    required this.action,
    required this.onPressed,
  });

  final String text;
  final String action;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: FleetLayout.fieldHeight),
    padding: const EdgeInsets.only(left: TroskySpacing.s16),
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      borderRadius: BorderRadius.circular(TroskyRadii.r14),
      border: Border.all(color: TroskyColors.border, width: TroskyBorders.w1p5),
      boxShadow: TroskyShadows.input,
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
        FleetTextButton(label: action, onPressed: onPressed),
      ],
    ),
  );
}
