// P-18 Top-up (derived). Preset chips + custom amount, MoMo-first.
// Submits POST /wallet/topups with a UUID v4 Idempotency-Key; polls
// /payments/{id}/sync until successful/failed.
//
// The key belongs to one attempt at one amount: it is kept only to resend
// a request whose answer never arrived (network, timeout, 5xx), so the
// server can't charge twice. After a refused or failed payment, or when
// the amount changes, the next tap is a new attempt with a new key; the
// old one would only bring back the same failed payment (audit 04, P0 #3).
// A MoMo prompt that isn't approved within ~90 s is "still waiting", not
// "failed": the payment may still go through (audit 04, P1 #13).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../driver/application/driver_money_providers.dart'
    show fromPesewas, toPesewas;
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/wallet_providers.dart';
import '../domain/wallet_args.dart';
import 'payment_brand.dart';
import 'wallet_screen.dart' show formatCurrencyGhs;

const List<int> _presets = [20, 50, 100, 200, 500];

class TopUpScreen extends ConsumerStatefulWidget {
  const TopUpScreen({super.key, required this.args});
  final TopUpArgs args;

  @override
  ConsumerState<TopUpScreen> createState() => _TopUpScreenState();
}

class _TopUpScreenState extends ConsumerState<TopUpScreen> {
  late final TextEditingController _amount;
  String? _amountError;
  bool _submitting = false;

  /// The current attempt's key and the amount (pesewas) it was made for.
  String? _idempotencyKey;
  int? _attemptPesewas;

  /// Why the last attempt failed, shown under the amount.
  String? _failure;

  /// The MoMo prompt wasn't approved before polling stopped.
  bool _stillWaiting = false;
  PaymentResponse? _pending;

  @override
  void initState() {
    super.initState();
    _amount = TextEditingController(text: widget.args.presetAmount ?? '100');
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('wallet_topup_opened'));
    });
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// The typed amount in pesewas when it is between ₵1 and ₵1,000.
  /// Money stays an integer here, never a double.
  int? get _amountPesewas {
    final p = toPesewas(_amount.text.trim());
    if (p == null || p < 100 || p > 100000) return null;
    return p;
  }

  String get _buttonLabel {
    final l10n = AppLocalizations.of(context);
    final p = _amountPesewas;
    return p == null
        ? l10n.walletTopUpCta(l10n.walletTopUpAmountFallback)
        : l10n.walletTopUpCta(formatCurrencyGhs(fromPesewas(p)));
  }

  /// The attempt is over: the next tap starts a new one with a new key.
  void _endAttempt() {
    _idempotencyKey = null;
    _attemptPesewas = null;
  }

  /// An attempt is in flight or may have reached the server: the amount
  /// stays fixed so a retry resends the same key for the same amount and
  /// can't start a second MoMo prompt.
  bool get _amountLocked => _idempotencyKey != null;

  /// A failure after which the request may still have reached the server,
  /// so a retry must resend the same key.
  static bool _mayHaveArrived(AppFailure failure) => switch (failure) {
    NetworkFailure() ||
    TimeoutFailure() ||
    ServerFailure() ||
    RateLimitedFailure() ||
    UnknownFailure() => true,
    _ => false,
  };

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    final p = _amountPesewas;
    if (p == null) {
      setState(() => _amountError = l10n.walletTopUpAmountError);
      return;
    }
    setState(() {
      _amountError = null;
      _submitting = true;
      _failure = null;
    });
    if (_attemptPesewas != p) _endAttempt();
    final key = _idempotencyKey ??= uuidV4();
    _attemptPesewas = p;
    final amountString = fromPesewas(p);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('wallet_topup_submitted', {
            'amount': amountString,
            'new_attempt': key != _lastSentKey,
          }),
        );
    _lastSentKey = key;
    final result = await ref
        .read(paymentRepositoryProvider)
        .topUpWallet(
          WalletTopupRequest(
            amount: amountString,
            paymentMethodId: widget.args.method.id,
          ),
          idempotencyKey: key,
        );
    if (!mounted) return;
    switch (result) {
      case Ok(:final value):
        setState(() => _pending = value);
        await _pollUntilDone(value.id);
      case Err(:final failure):
        if (!_mayHaveArrived(failure)) _endAttempt();
        _handleFailure(failure.code, message: failureMessage(context, failure));
    }
  }

  String? _lastSentKey;

  Future<void> _pollUntilDone(String paymentId) async {
    final repo = ref.read(paymentRepositoryProvider);
    const maxTries = 30; // ~90s at 3s intervals
    for (var i = 0; i < maxTries; i++) {
      await Future<void>.delayed(const Duration(seconds: 3));
      if (!mounted) return;
      final r = await repo.sync(paymentId);
      if (!mounted) return;
      if (r case Ok(:final value)) {
        setState(() => _pending = value);
        if (value.status == PaymentStatus.successful) {
          _handleSuccess(value);
          return;
        }
        if (value.status == PaymentStatus.failed ||
            value.status == PaymentStatus.cancelled) {
          _endAttempt();
          _handleFailure(value.failureReason ?? 'failed');
          return;
        }
      }
    }
    _handleStillWaiting();
  }

  /// Polling stopped before MoMo answered. The payment may still succeed,
  /// so this isn't a failure and offers no retry (a retry could charge
  /// twice); the wallet lists it and refreshes the balance on return.
  void _handleStillWaiting() {
    setState(() {
      _submitting = false;
      _stillWaiting = true;
    });
    ref.read(telemetryProvider).emit(TelemetryEvent('wallet_topup_pending'));
  }

  void _done() {
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(expandedTransactionsProvider);
    ref.read(telemetryProvider).emit(TelemetryEvent('wallet_topup_done'));
    context.pop();
  }

  void _handleSuccess(PaymentResponse payment) {
    setState(() => _submitting = false);
    ref.read(telemetryProvider).emit(TelemetryEvent('wallet_topup_success'));
    ref.invalidate(walletBalanceProvider);
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(expandedTransactionsProvider);
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.walletTopUpSuccess(payment.amount))),
    );
    context.pop();
  }

  void _handleFailure(String reason, {String? message}) {
    setState(() {
      _submitting = false;
      _failure = message ?? AppLocalizations.of(context).walletTopUpFailure;
    });
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('wallet_topup_failed', {'reason': reason}));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(
          title: Text(
            l10n.walletTopUpTitle,
            style: TroskyTypography.heading18Bold.copyWith(
              color: TroskyColors.ink,
            ),
          ),
          backgroundColor: TroskyColors.surface,
          foregroundColor: TroskyColors.ink,
          elevation: 0,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            children: [
              _MethodCard(method: widget.args.method),
              const SizedBox(height: TroskySpacing.s16),
              Text(
                l10n.walletTopUpAmount,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.ink,
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              Wrap(
                spacing: TroskySpacing.s8,
                runSpacing: TroskySpacing.s8,
                children: [
                  for (final preset in _presets)
                    ChoiceChip(
                      label: Text(
                        formatCurrencyGhs('$preset.00'),
                        style: TroskyTypography.body14SemiBold.copyWith(
                          color: TroskyColors.ink,
                        ),
                      ),
                      selected: _amountPesewas == preset * 100,
                      // Brand green, not Material's default purple.
                      backgroundColor: TroskyColors.surface,
                      selectedColor: TroskyColors.greenLight,
                      checkmarkColor: TroskyColors.greenDark,
                      side: const BorderSide(color: TroskyColors.border),
                      onSelected: _amountLocked
                          ? null
                          : (_) {
                              _amount.text = preset.toString();
                              setState(() {
                                _amountError = null;
                                _failure = null;
                              });
                              ref
                                  .read(telemetryProvider)
                                  .emit(
                                    TelemetryEvent(
                                      'wallet_topup_preset_picked',
                                      {'amount': preset},
                                    ),
                                  );
                            },
                    ),
                ],
              ),
              const SizedBox(height: TroskySpacing.s16),
              TextField(
                controller: _amount,
                readOnly: _amountLocked,
                style: TroskyTypography.body16Regular.copyWith(
                  color: TroskyColors.ink,
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                onChanged: (_) => setState(() {
                  _amountError = null;
                  _failure = null;
                }),
                decoration: InputDecoration(
                  labelText: l10n.walletTopUpCustomAmount,
                  labelStyle: TroskyTypography.body14Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                  errorText: _amountError,
                  helperText: _amountLocked && _failure != null
                      ? l10n.walletTopUpAmountLocked
                      : null,
                  helperMaxLines: 2,
                  helperStyle: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                  errorStyle: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.red,
                  ),
                  prefixText: '₵ ',
                  prefixStyle: TroskyTypography.body16Regular.copyWith(
                    color: TroskyColors.ink,
                  ),
                ),
              ),
              if (_pending != null && _submitting) ...[
                const SizedBox(height: TroskySpacing.s16),
                Row(
                  children: [
                    const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: TroskySpacing.s12),
                    Expanded(
                      child: Text(
                        l10n.walletTopUpWaiting,
                        style: TroskyTypography.body14Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (_stillWaiting) ...[
                const SizedBox(height: TroskySpacing.s16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.walletTopUpStillWaiting,
                    key: const Key('topUpStillWaiting'),
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ),
              ] else if (_failure case final failure?) ...[
                const SizedBox(height: TroskySpacing.s16),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    failure,
                    key: const Key('topUpFailure'),
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.red,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s24),
              if (_stillWaiting)
                TroskyButton(
                  label: l10n.walletTopUpDone,
                  variant: TroskyButtonVariant.primary,
                  onPressed: _done,
                )
              else
                TroskyButton(
                  label: _failure != null
                      ? l10n.walletTopUpRetry
                      : _buttonLabel,
                  variant: TroskyButtonVariant.primary,
                  onPressed: _submitting ? null : _submit,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  const _MethodCard({required this.method});
  final PaymentMethodResponse method;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r16),
      ),
      child: Row(
        children: [
          PaymentMethodLogo(method.channel),
          const SizedBox(width: TroskySpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  paymentBrandName(l10n, method.channel),
                  style: TroskyTypography.body14SemiBold.copyWith(
                    color: TroskyColors.ink,
                  ),
                ),
                Text(
                  method.maskedNumber,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
