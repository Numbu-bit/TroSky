import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/amount_input.dart';
import '../../app/routes.dart';
import '../../passenger/wallet/domain/wallet_args.dart' show TopUpArgs;
import '../../app/app_lock.dart';
import '../../app/secure_window.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/wallet/domain/mobile_network.dart';
import '../application/driver_money_providers.dart';
import '../application/driver_providers.dart';
import 'trip_receipts_screen.dart' show channelName;
import 'widgets/confirm_payout_number_sheet.dart';
import 'widgets/driver_widgets.dart';

/// Withdraw earnings (Figma D9): pay part of the wallet the driver's
/// earnings are credited to out to a mobile money number
/// (`POST /wallet/withdrawals`). TroSky operations approve each payout,
/// so it shows as pending until then; nothing leaves the wallet before.
///
/// Behind `WALLET_ENABLED`. Differences from D9: the payout number is
/// typed (saved numbers come masked from the backend, so they can't be
/// sent), and the note says payouts are reviewed instead of "arrives
/// instantly".
class WithdrawScreen extends ConsumerStatefulWidget {
  const WithdrawScreen({super.key});

  /// D9's quick amounts, in cedis.
  static const List<int> quickAmounts = [100, 200, 500, 1000];

  @override
  ConsumerState<WithdrawScreen> createState() => _WithdrawScreenState();
}

class _WithdrawScreenState extends ConsumerState<WithdrawScreen> {
  final _amount = TextEditingController();
  final _phone = TextEditingController();
  PaymentChannel _channel = PaymentChannel.mtnMomo;
  bool _tried = false;
  bool _sending = false;

  /// One key per ask: kept while the server's answer is unknown or the
  /// number still has to be confirmed, so asking again can't pay twice (G40).
  String? _key;
  RequestWithdrawalRequest? _keyFor;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_withdraw_opened'));
    // Most drivers are paid on the number they signed up with.
    if (ref.read(sessionControllerProvider).value case SessionAuthenticated(
      :final user,
    )) {
      _phone.text = _local(user.phoneNumber);
      if (networkOf(user.phoneNumber) == MobileNetwork.telecel) {
        _channel = PaymentChannel.telecelCash;
      }
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _phone.dispose();
    super.dispose();
  }

  /// "+233551234567" → "0551234567", as people write it in Ghana.
  static String _local(String e164) =>
      e164.startsWith('+233') ? '0${e164.substring(4)}' : e164;

  String? _amountError(String balance) {
    final l10n = AppLocalizations.of(context);
    return switch (checkWithdrawAmount(_amount.text, balance)) {
      null => null,
      WithdrawAmountProblem.invalid => l10n.driverWithdrawAmountInvalid,
      WithdrawAmountProblem.belowMinimum => l10n.driverWithdrawMinimum(
        cedis('$minWithdrawalCedis'),
      ),
      WithdrawAmountProblem.aboveBalance => l10n.driverWithdrawAboveBalance,
    };
  }

  String? get _phoneError => tryNormalizePhoneNumber(_phone.text) == null
      ? AppLocalizations.of(context).driverWithdrawPhoneInvalid
      : null;

  Future<void> _submit(String balance) async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _tried = true);
    if (_amountError(balance) != null || _phoneError != null) return;
    final amount = fromPesewas(toPesewas(_amount.text.trim())!);
    final number = tryNormalizePhoneNumber(_phone.text)!;
    final network = _channel == PaymentChannel.telecelCash
        ? l10n.walletBrandTelecelCash
        : l10n.walletBrandMtnMomo;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.driverWithdrawConfirmTitle(cedis(amount))),
        content: Text(l10n.driverWithdrawConfirmBody(network, _local(number))),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.driverWithdrawConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _sending = true);
    // Money leaves the wallet: the phone's owner has to be the one asking
    // (decision 69). A phone without a screen lock has nothing to ask with.
    final lock = ref.read(appLockProvider.notifier);
    if (await lock.supported()) {
      final check = await lock.confirm(l10n.driverWithdrawProve(cedis(amount)));
      if (!mounted) return;
      if (check != AppLockAuthResult.matched) {
        setState(() => _sending = false);
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('driver_withdraw_check_failed', {
                'reason': check.name,
              }),
            );
        if (check == AppLockAuthResult.unavailable) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.appLockUnavailable)));
        }
        return;
      }
    }
    if (!mounted) return;
    final request = RequestWithdrawalRequest(
      amount: amount,
      channel: _channel,
      destinationPhoneNumber: number,
    );
    if (_key == null || _keyFor != request) {
      _key = uuidV4();
      _keyFor = request;
    }
    final repository = ref.read(paymentRepositoryProvider);
    var result = await repository.requestWithdrawal(
      request,
      idempotencyKey: _key!,
    );
    if (!mounted) return;
    if (result.failureOrNull?.code == 'PAYOUT_NUMBER_NOT_CONFIRMED') {
      final proven = await confirmPayoutNumber(
        context,
        channel: request.channel,
        number: number,
        shown: _local(number),
      );
      if (!mounted) return;
      if (!proven) {
        setState(() => _sending = false);
        return;
      }
      result = await repository.requestWithdrawal(
        request,
        idempotencyKey: _key!,
      );
      if (!mounted) return;
    }
    if (result case Ok() || Err(failure: ConflictFailure())) _key = null;
    setState(() => _sending = false);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_withdraw_requested', {
            'channel': _channel.name,
            'ok': result.failureOrNull == null,
            if (result.failureOrNull case final failure?)
              'reason': failure.code,
          }),
        );
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Ok():
        ref
          ..invalidate(driverWithdrawalsProvider)
          ..invalidate(driverWalletProvider);
        setState(() {
          _tried = false;
          _amount.clear();
        });
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.driverWithdrawSent)));
      case Err(failure: NetworkFailure() || TimeoutFailure()):
        // The request may have reached the server: show the latest list.
        // Asking again for the same payout is safe, as the key is kept.
        ref.invalidate(driverWithdrawalsProvider);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(l10n.driverWithdrawUnconfirmed)),
          );
      case Err(:final failure):
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(_failureText(failure))));
    }
  }

  /// Pays what is owed: a wallet top-up, then the balance is read again.
  Future<void> _topUp(PaymentMethodResponse method) async {
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_owed_top_up'));
    await context.pushNamed(
      AppRoute.topUp.name,
      extra: TopUpArgs(method: method),
    );
    if (mounted) ref.invalidate(driverWalletProvider);
  }

  String _failureText(AppFailure failure) {
    final l10n = AppLocalizations.of(context);
    return switch (failure.code) {
      'WITHDRAWAL_BELOW_MINIMUM' => l10n.driverWithdrawMinimum(
        cedis('$minWithdrawalCedis'),
      ),
      'WITHDRAWAL_EXCEEDS_BALANCE' => l10n.driverWithdrawAboveBalance,
      'WALLET_FROZEN' => l10n.driverWithdrawFrozen,
      _ => driverFailureMessage(context, failure),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final wallet = ref.watch(driverWalletProvider);
    final balance = wallet.value?.valueOrNull?.balance;
    // A top-up is paid from a saved MTN MoMo number.
    final topUpFrom = ref
        .watch(driverPayoutMethodsProvider)
        .value
        ?.valueOrNull
        ?.where((m) => m.channel == PaymentChannel.mtnMomo)
        .firstOrNull;
    final today = ref
        .watch(driverEarningsTodayProvider)
        .value
        ?.valueOrNull
        ?.total;
    final week = ref
        .watch(driverEarningsWeekProvider)
        .value
        ?.valueOrNull
        ?.total;
    final amountText = _amount.text.trim();
    final pesewas = toPesewas(amountText);
    final buttonAmount = pesewas == null || pesewas <= 0
        ? null
        : cedis(fromPesewas(pesewas));

    // Balance and payout number: no screenshots, hidden in the app switcher.
    return TroskySecureScreen(
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: TroskySystemUi.lightIcons,
        child: Scaffold(
          backgroundColor: TroskyColors.background,
          body: RefreshIndicator(
            color: TroskyColors.green,
            onRefresh: () async {
              ref
                ..invalidate(driverWalletProvider)
                ..invalidate(driverHeldEarningsProvider)
                ..invalidate(driverWithdrawalsProvider);
              await ref.read(driverWalletProvider.future);
            },
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                const _Header(),
                Transform.translate(
                  offset: const Offset(0, -TroskySpacing.s16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _BalanceCard(
                          wallet: wallet,
                          today: today,
                          week: week,
                          onRetry: () => ref.invalidate(driverWalletProvider),
                        ),
                        if (owedToTrosky(balance) case final owed?)
                          _OwedNote(
                            owed: owed,
                            onTopUp: topUpFrom == null
                                ? null
                                : () => _topUp(topUpFrom),
                          ),
                        // Below the card, which overlaps the header: above it,
                        // the card would cover the banner.
                        const DriverOfflineBanner(),
                        const _HeldEarnings(),
                        const SizedBox(height: TroskySpacing.s18),
                        _FieldLabel(l10n.driverWithdrawAmount),
                        const SizedBox(height: TroskySpacing.s8),
                        _AmountField(
                          controller: _amount,
                          error: _tried && balance != null
                              ? _amountError(balance)
                              : null,
                          onChanged: () => setState(() {}),
                          onMax:
                              balance == null || owedToTrosky(balance) != null
                              ? null
                              : () {
                                  _amount.text = fromPesewas(
                                    toPesewas(balance) ?? 0,
                                  );
                                  setState(() {});
                                  ref
                                      .read(telemetryProvider)
                                      .emit(
                                        TelemetryEvent('driver_withdraw_max'),
                                      );
                                },
                        ),
                        const SizedBox(height: TroskySpacing.s14),
                        Row(
                          children: [
                            for (final (i, cedisValue)
                                in WithdrawScreen.quickAmounts.indexed) ...[
                              if (i > 0)
                                const SizedBox(width: TroskySpacing.s8),
                              Expanded(
                                child: _QuickAmount(
                                  label: cedis(
                                    '$cedisValue',
                                  ).replaceFirst(RegExp(r'[.,]00(?=\D*$)'), ''),
                                  selected: pesewas == cedisValue * 100,
                                  onTap: () {
                                    _amount.text = '$cedisValue';
                                    setState(() {});
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: TroskySpacing.s18),
                        _FieldLabel(l10n.driverWithdrawNumber),
                        const SizedBox(height: TroskySpacing.s8),
                        _NumberCard(
                          controller: _phone,
                          channel: _channel,
                          error: _tried ? _phoneError : null,
                          onChannel: (c) => setState(() => _channel = c),
                          onChanged: () {
                            // Follow the number's network as it is typed; the
                            // driver can still switch it for a ported number.
                            final number = tryNormalizePhoneNumber(_phone.text);
                            final channel = switch (number == null
                                ? null
                                : networkOf(number)) {
                              MobileNetwork.mtn => PaymentChannel.mtnMomo,
                              MobileNetwork.telecel =>
                                PaymentChannel.telecelCash,
                              _ => null,
                            };
                            if (_tried ||
                                (channel != null && channel != _channel)) {
                              setState(() => _channel = channel ?? _channel);
                            }
                          },
                        ),
                        const SizedBox(height: TroskySpacing.s8),
                        Padding(
                          padding: const EdgeInsets.only(
                            left: TroskySpacing.s4,
                          ),
                          child: Text(
                            l10n.driverWithdrawNote,
                            style: TroskyTypography.body12Regular.copyWith(
                              color: TroskyColors.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s16),
                        TroskyButton(
                          label: buttonAmount == null
                              ? l10n.driverWithdraw
                              : l10n.driverWithdrawAmountCta(buttonAmount),
                          variant: TroskyButtonVariant.primary,
                          loading: _sending,
                          onPressed: _sending || balance == null
                              ? null
                              : () => _submit(balance),
                        ),
                        const SizedBox(height: TroskySpacing.s18),
                        _FieldLabel(l10n.driverRecentWithdrawals),
                        const SizedBox(height: TroskySpacing.s10),
                        const _History(),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s4,
        MediaQuery.paddingOf(context).top + TroskySpacing.s4,
        TroskySpacing.s20,
        TroskySpacing.s24 + TroskySpacing.s16,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
            icon: TroskyIcons.back(color: TroskyColors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.driverWithdrawTitle,
                    style: TroskyTypography.heading20ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Text(
                  l10n.driverWithdrawSubtitle,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.whiteA60,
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

/// Pay the driver has earned but not received, as a ticket wasn't scanned.
/// Nothing when there is none, or when it can't be read.
class _HeldEarnings extends ConsumerWidget {
  const _HeldEarnings();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(driverHeldEarningsProvider).value?.valueOrNull;
    if (page == null || page.items.isEmpty) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final held = page.items.fold(
      0,
      (sum, e) => sum + (toPesewas(e.amount) ?? 0),
    );
    final passengers = page.items.fold(
      0,
      (sum, e) => e.cashWithOtherDriver ? sum : sum + e.passengersNotScanned,
    );
    return Padding(
      padding: const EdgeInsets.only(top: TroskySpacing.s12),
      child: MergeSemantics(
        child: DriverCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.driverHeldTitle(cedis(fromPesewas(held))),
                style: TroskyTypography.body13SemiBold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s4),
              Text(
                [
                  if (passengers > 0) l10n.driverHeldBody(passengers),
                  if (page.items.any((e) => e.cashWithOtherDriver))
                    l10n.driverHeldOtherCash,
                ].join('\n'),
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: TroskyTypography.body11BoldLs5.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

/// D9's amber card: the wallet balance, with today's and this week's
/// earnings under it.
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.wallet,
    required this.today,
    required this.week,
    required this.onRetry,
  });

  final AsyncValue<Result<WalletResponse>> wallet;
  final String? today;
  final String? week;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = wallet.value;
    final balance = result?.valueOrNull?.balance;
    final owed = owedToTrosky(balance);
    final label = owed == null
        ? l10n.driverAvailableBalance
        : l10n.driverOwedLabel;
    final amount = owed ?? balance;
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s20),
      decoration: BoxDecoration(
        gradient: TroskyGradients.amberAvatar,
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        boxShadow: TroskyShadows.amberButton,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.navyA70,
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          if (result?.failureOrNull case final failure?)
            DriverCardError(failure: failure, onRetry: onRetry)
          else
            Semantics(
              label:
                  '$label: '
                  '${amount == null ? '–' : cedis(amount)}',
              excludeSemantics: true,
              child: Text(
                amount == null ? '–' : cedis(amount),
                style: TroskyTypography.heading38ExtraBold.copyWith(
                  color: TroskyColors.onAmberNavy,
                ),
              ),
            ),
          const SizedBox(height: TroskySpacing.s12),
          Row(
            children: [
              _MiniStat(value: today, label: l10n.driverTodaysEarnings),
              const SizedBox(width: TroskySpacing.s20),
              _MiniStat(value: week, label: l10n.driverThisWeek),
            ],
          ),
        ],
      ),
    );
  }
}

/// Under the balance when it is below zero: why, and how it is paid.
class _OwedNote extends StatelessWidget {
  const _OwedNote({required this.owed, required this.onTopUp});

  final String owed;

  /// Null without a saved MTN MoMo number.
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: TroskySpacing.s14),
      child: DriverCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.driverOwedBody(cedis(owed)),
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            if (onTopUp != null) ...[
              const SizedBox(height: TroskySpacing.s12),
              TroskyButton(
                label: l10n.driverOwedTopUp,
                variant: TroskyButtonVariant.outline,
                onPressed: onTopUp,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final String? value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final shown = value == null ? '–' : cedis(value!);
    return Semantics(
      label: '$label: $shown',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            shown,
            style: TroskyTypography.heading14Bold.copyWith(
              color: TroskyColors.onAmberNavy,
            ),
          ),
          Text(
            label,
            style: TroskyTypography.body11Regular.copyWith(
              color: TroskyColors.navyA60,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.controller,
    required this.error,
    required this.onChanged,
    required this.onMax,
  });

  final TextEditingController controller;
  final String? error;
  final VoidCallback onChanged;
  final VoidCallback? onMax;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s16,
            vertical: TroskySpacing.s6,
          ),
          decoration: BoxDecoration(
            color: TroskyColors.surface,
            borderRadius: BorderRadius.circular(TroskyRadii.r16),
            border: error == null
                ? null
                : Border.all(
                    color: TroskyColors.red,
                    width: TroskyBorders.w1p5,
                  ),
          ),
          child: Row(
            children: [
              Text(
                '₵',
                style: TroskyTypography.heading24ExtraBold.copyWith(
                  color: TroskyColors.textGreen,
                ),
              ),
              const SizedBox(width: TroskySpacing.s8),
              Expanded(
                child: Semantics(
                  label: l10n.driverWithdrawAmount,
                  child: TextField(
                    controller: controller,
                    onChanged: (_) => onChanged(),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      ...decimalCommaFormatters(context),
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      LengthLimitingTextInputFormatter(12),
                    ],
                    style: TroskyTypography.heading24ExtraBold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: '0.00',
                      border: InputBorder.none,
                      isDense: true,
                      hintStyle: TroskyTypography.heading24ExtraBold.copyWith(
                        color: TroskyColors.border,
                      ),
                    ),
                  ),
                ),
              ),
              TextButton(
                onPressed: onMax,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  backgroundColor: TroskyColors.background,
                  foregroundColor: TroskyColors.textSecondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(TroskyRadii.r8),
                  ),
                ),
                child: Text(
                  l10n.driverWithdrawMax,
                  style: TroskyTypography.body12SemiBold,
                ),
              ),
            ],
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: TroskySpacing.s6),
          Text(
            error!,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.textRed,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuickAmount extends StatelessWidget {
  const _QuickAmount({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: selected ? TroskyColors.greenA08 : TroskyColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TroskyRadii.r10),
        side: BorderSide(
          color: selected ? TroskyColors.green : TroskyColors.border,
          width: TroskyBorders.w1p5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(TroskyRadii.r10),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TroskyTypography.body12SemiBold.copyWith(
                  color: selected
                      ? TroskyColors.textGreenOnTint
                      : TroskyColors.textSecondary,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The payout number: the network (MTN MoMo or Telecel Cash, each with
/// its logo) and the number itself.
class _NumberCard extends StatelessWidget {
  const _NumberCard({
    required this.controller,
    required this.channel,
    required this.error,
    required this.onChannel,
    required this.onChanged,
  });

  final TextEditingController controller;
  final PaymentChannel channel;
  final String? error;
  final ValueChanged<PaymentChannel> onChannel;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget network(PaymentChannel value, PaymentBrand brand, String label) {
      final on = channel == value;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: on ? TroskyColors.greenA08 : TroskyColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TroskyRadii.r12),
              side: BorderSide(
                color: on ? TroskyColors.green : TroskyColors.border,
                width: TroskyBorders.w1p5,
              ),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(TroskyRadii.r12),
              onTap: () => onChannel(value),
              child: Padding(
                padding: const EdgeInsets.all(TroskySpacing.s8),
                child: Row(
                  children: [
                    TroskyPaymentBrandLogo(brand, size: 32),
                    const SizedBox(width: TroskySpacing.s8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TroskyTypography.body13SemiBold.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s14),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              network(
                PaymentChannel.mtnMomo,
                PaymentBrand.mtnMomo,
                l10n.walletBrandMtnMomo,
              ),
              const SizedBox(width: TroskySpacing.s8),
              network(
                PaymentChannel.telecelCash,
                PaymentBrand.telecelCash,
                l10n.walletBrandTelecelCash,
              ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s16),
          TextField(
            controller: controller,
            onChanged: (_) => onChanged(),
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
              LengthLimitingTextInputFormatter(16),
            ],
            decoration: InputDecoration(
              labelText: l10n.driverWithdrawPhoneLabel,
              hintText: '024 123 4567',
              errorText: error,
            ),
          ),
        ],
      ),
    );
  }
}

class _History extends ConsumerWidget {
  const _History();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(driverWithdrawalsProvider);
    final result = history.value;
    if (history.isLoading && result == null) {
      return const DriverCard(child: DriverCardLoading());
    }
    if (result == null || result.failureOrNull != null) {
      return DriverCard(
        child: DriverCardError(
          failure: result?.failureOrNull,
          onRetry: () => ref.invalidate(driverWithdrawalsProvider),
        ),
      );
    }
    final items = result.valueOrNull!.items;
    if (items.isEmpty) {
      return DriverCard(
        child: Text(
          l10n.driverNoWithdrawals,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      );
    }
    return Column(
      children: [
        for (final w in items) ...[
          _HistoryRow(withdrawal: w),
          const SizedBox(height: TroskySpacing.s8),
        ],
      ],
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.withdrawal});

  final WithdrawalResponse withdrawal;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (status, color) = switch (withdrawal.status) {
      WithdrawalStatus.pending => (
        l10n.driverWithdrawalPending,
        TroskyColors.textAmber,
      ),
      WithdrawalStatus.approved => (
        l10n.driverWithdrawalApproved,
        TroskyColors.textLink,
      ),
      WithdrawalStatus.completed => (
        l10n.driverWithdrawalCompleted,
        TroskyColors.textGreenOnTint,
      ),
      WithdrawalStatus.rejected => (
        l10n.driverWithdrawalRejected,
        TroskyColors.textRed,
      ),
      WithdrawalStatus.failed => (
        l10n.driverWithdrawalFailed,
        TroskyColors.textRed,
      ),
    };
    final network = channelName(l10n, withdrawal.channel);
    final when = DateFormat.MMMd().add_jm().format(
      withdrawal.createdAt.toLocal(),
    );
    return Semantics(
      container: true,
      label: '$network, ${cedis(withdrawal.amount)}, $status, $when',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s14,
          vertical: TroskySpacing.s11,
        ),
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r13),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: TroskyColors.greenA08,
                borderRadius: BorderRadius.circular(TroskyRadii.r10),
              ),
              child: Center(
                child: TroskyIcons.arrowUp(color: TroskyColors.green, size: 18),
              ),
            ),
            const SizedBox(width: TroskySpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    network,
                    style: TroskyTypography.body13SemiBold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                  Text(
                    when,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  cedis(withdrawal.amount),
                  style: TroskyTypography.heading13Bold.copyWith(
                    color: TroskyColors.textGreen,
                  ),
                ),
                Text(
                  status,
                  style: TroskyTypography.body11Regular.copyWith(color: color),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
