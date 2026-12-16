import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/form_frame.dart';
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
  bool _showPassword = false;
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
          AccountLockedFailure() => l10n.signInLocked,
          AccountSuspendedFailure() => l10n.signInSuspended,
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
              FleetField(
                label: l10n.signInPassword,
                field: TroskyInputField(
                  controller: _password,
                  label: l10n.signInPassword,
                  obscureText: !_showPassword,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.password],
                  enabled: !_busy,
                  onSubmitted: (_) => _submit(),
                  suffix: _ShowHide(
                    shown: _showPassword,
                    onPressed: () =>
                        setState(() => _showPassword = !_showPassword),
                  ),
                ),
              ),
              if (_error != null) FleetFormError(_error!),
              TroskyButton(
                label: l10n.signInButton,
                variant: TroskyButtonVariant.primary,
                loading: _busy,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Show" / "Hide" at the end of the password, as in the TroSky app.
class _ShowHide extends StatelessWidget {
  const _ShowHide({required this.shown, required this.onPressed});

  final bool shown;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = shown ? l10n.signInHidePassword : l10n.signInShowPassword;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              style: TroskyTypography.body13SemiBold.copyWith(
                color: TroskyColors.greenDark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
