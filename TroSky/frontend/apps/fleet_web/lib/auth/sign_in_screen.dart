import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/idle_sign_out.dart';
import '../app/routes.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../common/password_field.dart';
import '../l10n/app_localizations.dart';

/// F-01, sign in (derived from A:Login). Phone number or email and the
/// password of a TroSky account; the account is created in the TroSky
/// app. The router moves on once the session starts.
class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final identifier = _identifier.text.trim();
    if (identifier.isEmpty || _password.text.isEmpty) {
      setState(() => _error = l10n.signInMissing);
      return;
    }
    final telemetry = ref.read(telemetryProvider)
      ..emit(TelemetryEvent('fleet_sign_in_submitted'));
    setState(() {
      _busy = true;
      _error = null;
    });
    final result = await ref
        .read(sessionControllerProvider.notifier)
        .signIn(identifier: identifier, password: _password.text);
    if (!mounted) return;
    if (result case Err(:final failure)) {
      telemetry.emit(
        TelemetryEvent('fleet_sign_in_failed', {
          'reason': failureReason(failure),
        }),
      );
      setState(() {
        _busy = false;
        _error = switch (failure) {
          // One message for a wrong number and a wrong password: which one
          // was wrong is not said.
          UnauthorizedFailure() || NotFoundFailure() => l10n.signInWrong,
          _ => failureCopy(l10n, failure),
        };
      });
      return;
    }
    _password.clear();
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: FleetFormFrame(
        title: l10n.signInTitle,
        subtitle: l10n.signInSubtitle,
        footer: Text(
          l10n.signInNoAccount,
          textAlign: TextAlign.center,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.whiteA70,
          ),
        ),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (ref.watch(signedOutForIdleProvider))
                Padding(
                  padding: const EdgeInsets.only(bottom: TroskySpacing.s16),
                  child: FleetNote(
                    l10n.signInIdle(IdleSignOut.limit.inMinutes),
                  ),
                ),
              FleetField(
                label: l10n.signInIdentifier,
                field: TroskyInputField(
                  controller: _identifier,
                  label: l10n.signInIdentifier,
                  hintText: l10n.signInIdentifierHint,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [
                    AutofillHints.username,
                    AutofillHints.telephoneNumber,
                  ],
                  enabled: !_busy,
                ),
              ),
              FleetPasswordField(
                controller: _password,
                label: l10n.signInPassword,
                enabled: !_busy,
                onSubmitted: (_) => _submit(),
              ),
              if (_error != null) FleetFormError(_error!),
              TroskyButton(
                label: l10n.signInButton,
                variant: TroskyButtonVariant.primary,
                loading: _busy,
                onPressed: _submit,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  FleetTextButton(
                    label: l10n.signInWithCode,
                    onPressed: _busy
                        ? null
                        : () => context.go(FleetRoute.signInCode.path),
                  ),
                  FleetTextButton(
                    label: l10n.signInForgot,
                    onPressed: _busy
                        ? null
                        : () => context.go(FleetRoute.forgotPassword.path),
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
