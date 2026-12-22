// Change phone number (derived from P-24 Change email, decision 93): the
// new number and the current password, then the 6-digit code. The code is
// texted to the new number, or emailed to the account's address while the
// server sends codes by email; the answer says which.
//
// Both screens are [TroskySecureScreen]s. Analytics never carry a number,
// password or code; only stable `reason` slugs.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/routes.dart';
import '../../../app/secure_window.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/account_telemetry.dart';
import '../application/identity_providers.dart';
import '../application/pending_email_change.dart' show maskEmail;
import 'profile_screen.dart' show formatGhanaPhone;
import 'widgets/change_fields.dart';

/// Opens the code screen. The password is held only in memory, so Resend
/// needs no retyping.
class ChangePhoneVerifyArgs {
  const ChangePhoneVerifyArgs({required this.request, required this.started});

  final ChangePhoneRequest request;
  final PhoneChangeStartedResponse started;

  /// Never prints the number or the password.
  @override
  String toString() => 'ChangePhoneVerifyArgs';
}

void _track(WidgetRef ref, String name, [AppFailure? failure]) => ref
    .read(telemetryProvider)
    .emit(
      TelemetryEvent(name, {
        if (failure != null) 'reason': reasonForChangePhoneFailure(failure),
      }),
    );

class ChangePhoneScreen extends ConsumerStatefulWidget {
  const ChangePhoneScreen({super.key});

  @override
  ConsumerState<ChangePhoneScreen> createState() => _ChangePhoneScreenState();
}

class _ChangePhoneScreenState extends ConsumerState<ChangePhoneScreen> {
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _showPassword = false;
  bool _submitting = false;
  String? _phoneError;
  String? _passwordError;
  String? _bannerError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _track(ref, 'phone_change_opened'),
    );
  }

  @override
  void dispose() {
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit(String? current) async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final number = tryNormalizePhoneNumber(_phone.text);
    setState(() {
      _phoneError = number == null
          ? l10n.errorPhoneInvalid
          : number == current
          ? l10n.changePhoneSame
          : null;
      _passwordError = null;
      _bannerError = null;
    });
    if (number == null || _phoneError != null) return;
    setState(() => _submitting = true);
    _track(ref, 'phone_change_submitted');
    final request = ChangePhoneRequest(
      newPhoneNumber: number,
      currentPassword: _password.text,
    );
    final result = await ref.read(phoneChangeRepositoryProvider).start(request);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        context.pushReplacementNamed(
          AppRoute.changePhoneVerify.name,
          extra: ChangePhoneVerifyArgs(request: request, started: value),
        );
      case Err(:final failure):
        _track(ref, 'phone_change_failed', failure);
        setState(() {
          _submitting = false;
          switch (failure.code) {
            case 'INVALID_CREDENTIALS':
              _passwordError = l10n.changeEmailWrongPassword;
            case 'PHONE_UNCHANGED':
              _phoneError = l10n.changePhoneSame;
            case 'PHONE_ALREADY_REGISTERED':
              _phoneError = l10n.changePhoneTaken;
            case 'INVALID_PHONE_NUMBER':
              _phoneError = l10n.errorPhoneInvalid;
            case 'EMAIL_REQUIRED':
              _bannerError = l10n.changePhoneEmailNeeded;
            default:
              _bannerError = failureMessage(context, failure);
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final current = switch (ref.watch(sessionControllerProvider).value) {
      SessionAuthenticated(:final user) => user.phoneNumber,
      _ => null,
    };
    return _Page(
      title: l10n.changePhoneTitle,
      children: [
        Text(l10n.changePhoneIntro, style: TroskyTypography.body14Regular),
        const SizedBox(height: TroskySpacing.s16),
        if (_bannerError case final error?) ...[
          ChangeBanner(message: error),
          const SizedBox(height: TroskySpacing.s12),
        ],
        ChangeCurrentValue(
          label: l10n.changePhoneCurrentLabel,
          value: current == null ? l10n.piiNotSet : formatGhanaPhone(current),
        ),
        const SizedBox(height: TroskySpacing.s12),
        TextField(
          key: const Key('changePhoneNumber'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          inputFormatters: [LengthLimitingTextInputFormatter(20)],
          onChanged: (_) => setState(() => _phoneError = null),
          decoration: InputDecoration(
            labelText: l10n.changePhoneNewLabel,
            errorText: _phoneError,
          ),
        ),
        const SizedBox(height: TroskySpacing.s12),
        ChangePasswordField(
          controller: _password,
          labelText: l10n.changeEmailPasswordLabel,
          obscured: !_showPassword,
          onToggle: () => setState(() => _showPassword = !_showPassword),
          errorText: _passwordError,
          obscuredSemantics: l10n.changePasswordObscuredSemantics,
          showSemantics: l10n.changePasswordRevealShow,
          hideSemantics: l10n.changePasswordRevealHide,
          onChanged: (_) => setState(() => _passwordError = null),
        ),
        const SizedBox(height: TroskySpacing.s24),
        TroskyButton(
          label: l10n.changeEmailRequestCta,
          variant: TroskyButtonVariant.primary,
          onPressed:
              _phone.text.trim().isEmpty ||
                  _password.text.isEmpty ||
                  _submitting
              ? null
              : () => _submit(current),
        ),
      ],
    );
  }
}

/// Enter the code; the account then signs in with the new number.
class ChangePhoneVerifyScreen extends ConsumerStatefulWidget {
  const ChangePhoneVerifyScreen({super.key, required this.args});

  final ChangePhoneVerifyArgs args;

  @override
  ConsumerState<ChangePhoneVerifyScreen> createState() =>
      _ChangePhoneVerifyScreenState();
}

class _ChangePhoneVerifyScreenState
    extends ConsumerState<ChangePhoneVerifyScreen> {
  static const int _cooldown = 60;

  final _code = TextEditingController();
  late PhoneChangeStartedResponse _started = widget.args.started;
  bool _submitting = false;
  bool _resending = false;
  String? _codeError;
  String? _bannerError;
  int _resendIn = _cooldown;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_resendIn > 0) setState(() => _resendIn--);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    setState(() {
      _resending = true;
      _codeError = null;
      _bannerError = null;
    });
    final result = await ref
        .read(phoneChangeRepositoryProvider)
        .start(widget.args.request);
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        _track(ref, 'phone_change_code_resent');
        setState(() {
          _resending = false;
          _started = value;
          _resendIn = _cooldown;
        });
      case Err(:final failure):
        _track(ref, 'phone_change_failed', failure);
        setState(() {
          _resending = false;
          _bannerError = failureMessage(context, failure);
        });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _codeError = null;
      _bannerError = null;
    });
    final result = await ref
        .read(phoneChangeRepositoryProvider)
        .confirm(
          ChangePhoneConfirmRequest(
            newPhoneNumber: widget.args.request.newPhoneNumber,
            code: _code.text.trim(),
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        _track(ref, 'phone_change_confirmed');
        try {
          await ref
              .read(sessionControllerProvider.notifier)
              .applyUpdatedUser(value);
        } on Object {
          // The server has the new number; a failed write to the phone's
          // cache must not leave Confirm spinning.
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).changePhoneDone),
            ),
          );
        // As for the email: a driver goes back to the driver Profile.
        final driver =
            ref.read(appModeControllerProvider).value == AppMode.driver;
        context.goNamed(
          driver ? AppRoute.driverProfile.name : AppRoute.personalInfo.name,
        );
      case Err(:final failure):
        _track(ref, 'phone_change_failed', failure);
        final message = failureMessage(context, failure);
        setState(() {
          _submitting = false;
          if (failure.code.startsWith('OTP_')) {
            _codeError = message;
          } else {
            _bannerError = message;
          }
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final byEmail = _started.channel == PhoneChangeChannel.email;
    return _Page(
      title: l10n.changePhoneVerifyTitle,
      children: [
        Text(
          l10n.changeEmailVerifySentTo(
            byEmail
                ? maskEmail(_started.otpSentTo)
                : formatGhanaPhone(_started.otpSentTo),
          ),
          style: TroskyTypography.body14Regular,
        ),
        const SizedBox(height: TroskySpacing.s16),
        if (_bannerError case final error?) ...[
          ChangeBanner(message: error),
          const SizedBox(height: TroskySpacing.s12),
        ],
        TextField(
          key: const Key('changePhoneCode'),
          controller: _code,
          keyboardType: TextInputType.number,
          autofillHints: const [AutofillHints.oneTimeCode],
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6),
          ],
          onChanged: (_) => setState(() => _codeError = null),
          decoration: InputDecoration(
            labelText: l10n.changeEmailVerifyCodeLabel,
            errorText: _codeError,
          ),
        ),
        const SizedBox(height: TroskySpacing.s12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton(
            onPressed: _resendIn == 0 && !_resending ? _resend : null,
            child: Text(
              _resendIn == 0
                  ? l10n.changeEmailVerifyResend
                  : l10n.changeEmailVerifyResendIn(_resendIn),
            ),
          ),
        ),
        const SizedBox(height: TroskySpacing.s16),
        TroskyButton(
          label: l10n.changePhoneConfirm,
          variant: TroskyButtonVariant.primary,
          onPressed: _code.text.trim().length >= 4 && !_submitting
              ? _submit
              : null,
        ),
      ],
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => TroskySecureScreen(
    child: AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(title: Text(title)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            children: children,
          ),
        ),
      ),
    ),
  );
}
