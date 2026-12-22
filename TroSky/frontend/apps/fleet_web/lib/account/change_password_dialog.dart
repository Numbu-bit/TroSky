import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_dialog.dart';
import '../common/form_frame.dart';
import '../common/password_field.dart';
import '../l10n/app_localizations.dart';
import 'security_providers.dart';

/// `POST /users/me/change-password`: signs every other device out; this
/// browser stays signed in.
Future<void> showChangePasswordDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const ChangePasswordDialog(),
);

class ChangePasswordDialog extends ConsumerStatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  ConsumerState<ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<ChangePasswordDialog> {
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  /// One key per pair of passwords, so pressing again after a lost answer
  /// repeats the same request (once the backend uses it, G72).
  ({String key, String passwords})? _attempt;

  @override
  void dispose() {
    for (final c in [_current, _new, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final current = _current.text;
    final next = _new.text;
    final problem = current.isEmpty
        ? l10n.passwordCurrentMissing
        : !meetsPasswordRule(next)
        ? l10n.passwordWeak
        : next == current
        ? l10n.passwordSame
        : _confirm.text != next
        ? l10n.passwordMismatch
        : null;
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final passwords = '$current\n$next';
    if (_attempt?.passwords != passwords) {
      _attempt = (key: uuidV4(), passwords: passwords);
    }
    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(userRepositoryProvider)
        .changePassword(
          ChangePasswordRequest(currentPassword: current, newPassword: next),
          idempotencyKey: _attempt!.key,
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('fleet_credential_changed'));
        TextInput.finishAutofillContext();
        ref.invalidate(deviceSessionsProvider);
        final messenger = ScaffoldMessenger.of(context);
        Navigator.of(context).pop();
        messenger.showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_credential_change_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = switch (failure) {
            // The backend doesn't use the Idempotency-Key here yet (G72).
            NetworkFailure() || TimeoutFailure() => l10n.passwordChangeUnsure,
            AppFailure(code: 'INVALID_CREDENTIALS') =>
              l10n.passwordCurrentWrong,
            AppFailure(code: 'PASSWORD_UNCHANGED') => l10n.passwordSame,
            AppFailure(code: 'PASSWORD_POLICY_VIOLATION') => l10n.passwordWeak,
            _ => failureCopy(l10n, failure),
          };
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AutofillGroup(
      child: FleetDialog(
        title: l10n.passwordChange,
        actionLabel: l10n.save,
        busy: _busy,
        onAction: _submit,
        children: [
          FleetPasswordField(
            controller: _current,
            label: l10n.passwordCurrent,
            enabled: !_busy,
          ),
          FleetPasswordField(
            controller: _new,
            label: l10n.passwordNew,
            helper: l10n.passwordRule,
            autofillHint: AutofillHints.newPassword,
            enabled: !_busy,
          ),
          FleetPasswordField(
            controller: _confirm,
            label: l10n.passwordConfirm,
            autofillHint: AutofillHints.newPassword,
            enabled: !_busy,
            onSubmitted: (_) => _submit(),
          ),
          if (_error != null) FleetFormError(_error!),
        ],
      ),
    );
  }
}
