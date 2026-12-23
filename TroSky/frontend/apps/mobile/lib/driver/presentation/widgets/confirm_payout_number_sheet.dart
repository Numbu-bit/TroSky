import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/verify_code_screen.dart'
    show resendCooldown;
import '../../../l10n/app_localizations.dart';
import 'driver_widgets.dart';

/// Proves [number] is the driver's with a code texted to it (G69). True once
/// it is confirmed; false when the driver closes the sheet.
Future<bool> confirmPayoutNumber(
  BuildContext context, {
  required PaymentChannel channel,
  required String number,
  required String shown,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (_) => _ConfirmPayoutNumberSheet(
        channel: channel,
        number: number,
        shown: shown,
      ),
    ) ??
    false;

class _ConfirmPayoutNumberSheet extends ConsumerStatefulWidget {
  const _ConfirmPayoutNumberSheet({
    required this.channel,
    required this.number,
    required this.shown,
  });

  final PaymentChannel channel;
  final String number;

  /// The number as people write it: "0241234567".
  final String shown;

  @override
  ConsumerState<_ConfirmPayoutNumberSheet> createState() =>
      _ConfirmPayoutNumberSheetState();
}

class _ConfirmPayoutNumberSheetState
    extends ConsumerState<_ConfirmPayoutNumberSheet> {
  final _code = TextEditingController();
  Timer? _ticker;
  int _wait = 0;
  bool _sending = true;
  bool _checking = false;
  bool _sent = false;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    unawaited(_send());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startCooldown(Duration wait) {
    _ticker?.cancel();
    setState(() => _wait = wait.inSeconds);
    _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _wait--);
      if (_wait <= 0) timer.cancel();
    });
  }

  Future<void> _send() async {
    final result = await ref
        .read(paymentRepositoryProvider)
        .sendPayoutNumberCode(
          channel: widget.channel,
          phoneNumber: widget.number,
        );
    if (!mounted) return;
    setState(() {
      _sending = false;
      switch (result) {
        case Ok():
          _sent = true;
          _code.clear();
          _startCooldown(resendCooldown);
        case Err(:final failure):
          _failure = failure;
          // A code went out a moment ago: it still works. A longer wait is
          // the day's limit, and nothing was sent.
          if (failure case RateLimitedFailure(
            :final retryAfter?,
          ) when retryAfter <= resendCooldown) {
            _sent = true;
            _startCooldown(retryAfter);
          }
      }
    });
  }

  void _resend() {
    setState(() {
      _sending = true;
      _failure = null;
    });
    unawaited(_send());
  }

  Future<void> _confirm() async {
    if (_checking || _code.text.length < 6) return;
    setState(() {
      _checking = true;
      _failure = null;
    });
    final result = await ref
        .read(paymentRepositoryProvider)
        .confirmPayoutNumber(
          channel: widget.channel,
          phoneNumber: widget.number,
          code: _code.text,
        );
    if (!mounted) return;
    final failure = result.failureOrNull;
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_payout_number_confirm', {
            'ok': failure == null,
            if (failure != null) 'reason': failure.code,
          }),
        );
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _checking = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          0,
          TroskySpacing.s20,
          TroskySpacing.s20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.payoutCodeTitle,
                style: TroskyTypography.heading22ExtraBold,
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            if (_sent || _sending)
              Text(
                _sent
                    ? l10n.payoutCodeBody(widget.shown)
                    : l10n.payoutCodeSending(widget.shown),
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            const SizedBox(height: TroskySpacing.s16),
            TroskyOtpInput(
              controller: _code,
              label: l10n.codeFieldLabel,
              hasError: _failure != null && _sent,
              enabled: _sent && !_checking,
              onCompleted: (_) => _confirm(),
            ),
            if (_failure case final failure?) ...[
              const SizedBox(height: TroskySpacing.s8),
              Semantics(
                liveRegion: true,
                child: Text(
                  driverFailureMessage(context, failure),
                  textAlign: TextAlign.center,
                  style: TroskyTypography.body13Regular.copyWith(
                    color: TroskyColors.textRed,
                  ),
                ),
              ),
            ],
            const SizedBox(height: TroskySpacing.s16),
            ListenableBuilder(
              listenable: _code,
              builder: (context, _) => TroskyButton(
                label: l10n.payoutCodeConfirm,
                variant: TroskyButtonVariant.primary,
                loading: _checking,
                onPressed: _sent && _code.text.length == 6 ? _confirm : null,
              ),
            ),
            if (_wait > 0)
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Center(
                  child: Text(
                    l10n.codeResendIn(_wait),
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              TroskyTextLink(
                prompt: l10n.codeResendPrompt,
                action: l10n.codeResend,
                onPressed: _sending ? null : _resend,
              ),
          ],
        ),
      ),
    );
  }
}
