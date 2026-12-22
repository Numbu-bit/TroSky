import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/routes.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../l10n/app_localizations.dart';
import 'code_fields.dart';

/// F-01, sign in with a 6-digit code instead of the password (derived from
/// F-01): `POST /auth/resend-otp`, then `/auth/otp-login`. The router
/// moves on once the session starts.
class CodeSignInScreen extends ConsumerStatefulWidget {
  const CodeSignInScreen({super.key});

  @override
  ConsumerState<CodeSignInScreen> createState() => _CodeSignInScreenState();
}

class _CodeSignInScreenState extends ConsumerState<CodeSignInScreen> {
  final _identifier = TextEditingController();
  final _code = TextEditingController();

  /// Who the code was asked for; null until one was.
  String? _target;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _code.dispose();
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
        .emit(TelemetryEvent('fleet_code_requested', {'for': 'sign_in'}));
    final result = await ref
        .read(sessionControllerProvider.notifier)
        .requestSignInCode(target);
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

  Future<void> _signIn() async {
    final l10n = AppLocalizations.of(context);
    final code = _code.text.trim();
    if (code.length != codeLength) {
      setState(() => _error = l10n.codeMissing);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider)
      ..emit(TelemetryEvent('fleet_code_sign_in_submitted'));
    final result = await ref
        .read(sessionControllerProvider.notifier)
        .signInWithOtp(target: _target!, code: code);
    if (!mounted) return;
    if (result case Err(:final failure)) {
      telemetry.emit(
        TelemetryEvent('fleet_code_sign_in_failed', {
          'reason': failureReason(failure),
        }),
      );
      setState(() {
        _busy = false;
        _error = codeFailureCopy(l10n, failure);
      });
      return;
    }
    _code.clear();
    setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final target = _target;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: FleetFormFrame(
        title: l10n.codeTitle,
        subtitle: l10n.codeSubtitle,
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
              CodeField(
                controller: _code,
                enabled: !_busy,
                onSubmitted: (_) => _signIn(),
              ),
            ],
            if (_error != null) FleetFormError(_error!),
            TroskyButton(
              label: target == null ? l10n.codeSend : l10n.signInButton,
              variant: TroskyButtonVariant.primary,
              loading: _busy,
              onPressed: target == null ? _send : _signIn,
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
    );
  }
}
