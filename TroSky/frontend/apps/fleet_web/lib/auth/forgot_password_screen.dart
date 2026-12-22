import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/routes.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../common/password_field.dart';
import '../l10n/app_localizations.dart';
import 'code_fields.dart';

/// F-01, a forgotten password (derived from F-01): a code from
/// `POST /auth/password/forgot`, then the new password with
/// `/auth/password/reset`, which signs every device out.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _identifier = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  /// Who the code was asked for; null until one was.
  String? _target;
  bool _done = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_identifier, _code, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final target = _target ?? _identifier.text.trim();
    if (target.isEmpty) {
      setState(() => _error = l10n.codeIdentifierMissing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('fleet_code_requested', {'for': 'reset'}));
    final result = await ref
        .read(authRepositoryProvider)
        .forgotPassword(ForgotPasswordRequest(identifier: target));
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case Ok():
          _target = target;
          _code.clear();
        case Err(:final failure):
          // Asked again too soon: a code sent before still works, so let
          // them type it.
          if (failure is RateLimitedFailure) _target = target;
          _error = failureCopy(l10n, failure);
      }
    });
  }

  Future<void> _reset() async {
    final l10n = AppLocalizations.of(context);
    final code = _code.text.trim();
    final problem = code.length != codeLength
        ? l10n.codeMissing
        : !meetsPasswordRule(_password.text)
        ? l10n.passwordWeak
        : _confirm.text != _password.text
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
    final telemetry = ref.read(telemetryProvider);
    final result = await ref
        .read(authRepositoryProvider)
        .resetPassword(
          ResetPasswordRequest(
            target: _target,
            code: code,
            newPassword: _password.text,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('fleet_reset_completed'));
        // The browser may offer to save the new password.
        TextInput.finishAutofillContext();
        _password.clear();
        _confirm.clear();
        setState(() {
          _busy = false;
          _done = true;
        });
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('fleet_reset_failed', {
            'reason': failureReason(failure),
          }),
        );
        setState(() {
          _busy = false;
          _error = failure.code == 'PASSWORD_POLICY_VIOLATION'
              ? l10n.passwordWeak
              : codeFailureCopy(l10n, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final target = _target;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: FleetFormFrame(
        title: l10n.forgotTitle,
        subtitle: l10n.codeSubtitle,
        child: _done
            ? FleetMessage(
                title: l10n.forgotDone,
                body: l10n.forgotDoneBody,
                actionLabel: l10n.signInBack,
                onAction: () => context.go(FleetRoute.signIn.path),
              )
            : AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (target == null)
                      IdentifierField(
                        controller: _identifier,
                        enabled: !_busy,
                        onSubmitted: (_) => _send(),
                      )
                    else ...[
                      CodeSentNote(target: target),
                      CodeField(controller: _code, enabled: !_busy),
                      FleetPasswordField(
                        controller: _password,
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
                        onSubmitted: (_) => _reset(),
                      ),
                    ],
                    if (_error != null) FleetFormError(_error!),
                    TroskyButton(
                      label: target == null ? l10n.codeSend : l10n.forgotSave,
                      variant: TroskyButtonVariant.primary,
                      loading: _busy,
                      onPressed: target == null ? _send : _reset,
                    ),
                    const SizedBox(height: TroskySpacing.s8),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        FleetTextButton(
                          label: l10n.signInBack,
                          onPressed: () => context.go(FleetRoute.signIn.path),
                        ),
                        if (target != null)
                          FleetTextButton(
                            label: l10n.codeResend,
                            onPressed: _busy ? null : _send,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
