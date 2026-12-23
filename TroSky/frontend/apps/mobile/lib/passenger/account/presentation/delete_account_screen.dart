// P-25 Delete account. Soft-delete per backend/app/api/v1/users.py:95.
// Type-to-confirm (DELETE) + current password, then wipe local stores
// and sign out.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/push/push_service.dart';
import '../../../app/telemetry.dart';
import '../../../driver/application/driver_money_providers.dart';
import '../../../driver/application/driver_providers.dart';
import '../../../driver/application/trip_actions.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../trips/application/trips_providers.dart';
import '../../wallet/application/wallet_providers.dart';
import '../../wallet/presentation/wallet_screen.dart' show formatCurrencyGhs;

const String _confirmWord = 'DELETE';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirm = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  AppFailure? _failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('account_delete_opened'));
    });
  }

  @override
  void dispose() {
    _confirm.dispose();
    _password.dispose();
    super.dispose();
  }

  bool get _ready =>
      _confirm.text.trim() == _confirmWord && _password.text.isNotEmpty;

  Future<void> _delete() async {
    if (!_ready) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    // Read before the first wait: once the account is gone, the sign-out
    // happens even if the screen was closed meanwhile.
    final telemetry = ref.read(telemetryProvider);
    final push = ref.read(pushServiceProvider);
    final session = ref.read(sessionControllerProvider.notifier);
    final account = ref.read(driverAccountProvider);
    final actions = ref.read(tripActionStoreProvider);
    final result = await ref
        .read(userRepositoryProvider)
        .deleteAccount(AccountDeletionRequest(password: _password.text));
    switch (result) {
      case Ok():
        telemetry.emit(TelemetryEvent('account_delete_confirmed'));
        // The backend forgot this phone's push token with the account; an
        // older one didn't, and Firebase then refuses what is sent to it.
        try {
          await push?.sessionEnded();
        } on Object {
          // Signing out goes on without it.
        }
        // Session sign-out + local store wipe is handled by the session
        // controller's signOut, which clears secure storage and the
        // token store. The app then leaves for Sign in
        // (TroskyMobileApp's session listener).
        await session.signOut();
        // Trip actions a driver never got to send are kept over a sign-out
        // (decision 65), but not once the account is gone.
        if (account != null) {
          try {
            await actions.write(account, const []);
          } on Object {
            // Storage unavailable: nothing readable is left either.
          }
        }
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('account_delete_failed', {'reason': failure.code}),
        );
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _failure = failure;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final driver = ref.watch(appModeControllerProvider).value == AppMode.driver;
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            children: [
              Text(
                l10n.deleteAccountWarning,
                style: TroskyTypography.heading22ExtraBold.copyWith(
                  color: TroskyColors.textRed,
                ),
              ),
              const SizedBox(height: TroskySpacing.s12),
              Text(
                l10n.deleteAccountBody,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
              _BeforeYouGo(driver: driver),
              const SizedBox(height: TroskySpacing.s16),
              // What's deleted — the backend's actual scope is not
              // surfaced on the API today; this list mirrors the client
              // state that gets wiped on sign-out plus the common data a
              // passenger has. Any discrepancy should be flagged in a
              // follow-up once the backend adds a description field.
              Text(
                l10n.deleteAccountScopeTitle,
                style: TroskyTypography.body14SemiBold,
              ),
              const SizedBox(height: TroskySpacing.s4),
              Text(
                driver
                    ? l10n.deleteAccountScopeBulletsDriver
                    : l10n.deleteAccountScopeBullets,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s16),
              Text(l10n.deleteAccountConfirmInstruction),
              const SizedBox(height: TroskySpacing.s8),
              TextField(
                controller: _confirm,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountConfirmLabel,
                ),
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
              ),
              const SizedBox(height: TroskySpacing.s12),
              TextField(
                controller: _password,
                obscureText: true,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: l10n.deleteAccountPasswordLabel,
                ),
              ),
              if (_failure case final failure?) ...[
                const SizedBox(height: TroskySpacing.s8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    switch (failure.code) {
                      'INVALID_CREDENTIALS' => l10n.changePasswordWrongCurrent,
                      'DRIVER_HAS_BALANCE' => _driverMoney(l10n, failure),
                      'ACCOUNT_OWES_MONEY' =>
                        _owed(l10n, failure.details['balance']?.toString()) ??
                            l10n.deleteAccountDriverBalance,
                      'DRIVER_ON_TRIP' => l10n.deleteAccountDriverTrip,
                      'ACCOUNT_HAS_BOOKINGS' => l10n.deleteAccountOpenBookings,
                      'ACCOUNT_HAS_BALANCE' => _walletMoney(l10n, failure),
                      _ when failure is ServerFailure =>
                        l10n.deleteAccountFailure,
                      _ => failureMessage(context, failure),
                    },
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.textRed,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.deleteAccountCta,
                variant: TroskyButtonVariant.danger,
                onPressed: (_ready && !_submitting) ? _delete : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What a driver does about money still in the wallet: withdraw it, or ask
/// the team when it's too little to withdraw. Null when it's empty or not
/// known.
String? _driverBalance(AppLocalizations l10n, String? balance) {
  final pesewas = toPesewas(balance ?? '') ?? 0;
  if (pesewas <= 0) return null;
  final amount = formatCurrencyGhs(balance!);
  return pesewas < minWithdrawalCedis * 100
      ? l10n.deleteAccountDriverSmallBalanceNote(
          amount,
          formatCurrencyGhs('$minWithdrawalCedis.00'),
        )
      : l10n.deleteAccountDriverBalanceNote(amount);
}

/// Cash trips left the balance below zero: paid before the account goes.
String? _owed(AppLocalizations l10n, String? balance) =>
    switch (owedToTrosky(balance)) {
      final owed? => l10n.deleteAccountOwes(formatCurrencyGhs(owed)),
      null => null,
    };

/// Why `DRIVER_HAS_BALANCE` refused, from the amounts it sends.
String _driverMoney(AppLocalizations l10n, AppFailure failure) {
  final balance = _driverBalance(l10n, failure.details['balance']?.toString());
  if (balance != null) return balance;
  if (_above0(failure.details['pending_withdrawals'])) {
    return l10n.deleteAccountDriverPending;
  }
  return _above0(failure.details['held_earnings'])
      ? l10n.deleteAccountDriverHeld
      : l10n.deleteAccountDriverBalance;
}

/// Why `ACCOUNT_HAS_BALANCE` refused, from the amounts it sends.
String _walletMoney(AppLocalizations l10n, AppFailure failure) =>
    _above0(failure.details['balance'])
    ? l10n.deleteAccountWalletBalance(
        formatCurrencyGhs('${failure.details['balance']}'),
      )
    : l10n.deleteAccountDriverPending;

bool _above0(Object? amount) => (toPesewas('${amount ?? ''}') ?? 0) > 0;

/// Money or trips the person would lose sight of. The backend refuses only
/// drivers with earnings or a trip (audit 01 #12), so the app says so before
/// they confirm. When they can't be read, nothing is claimed.
class _BeforeYouGo extends ConsumerStatefulWidget {
  const _BeforeYouGo({required this.driver});

  /// A driver can't delete the account while it has earnings, and a trip
  /// coming up here is one they booked as a passenger.
  final bool driver;

  @override
  ConsumerState<_BeforeYouGo> createState() => _BeforeYouGoState();
}

class _BeforeYouGoState extends ConsumerState<_BeforeYouGo> {
  /// Asked again when the screen opens: a balance read an hour ago says
  /// nothing about a refund since.
  bool _asked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref
        ..invalidate(walletBalanceProvider)
        ..invalidate(tripsControllerProvider(TripsTab.upcoming));
      setState(() => _asked = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_asked) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final wallet = ref.watch(walletBalanceProvider);
    final balance = switch (wallet.value) {
      Ok(:final value) when !wallet.isLoading => value.balance,
      _ => null,
    };
    final upcoming = ref.watch(tripsControllerProvider(TripsTab.upcoming));
    final trips = upcoming.isLoading ? 0 : upcoming.value?.total ?? 0;
    final lines = [
      if (widget.driver)
        _owed(l10n, balance) ??
            _driverBalance(l10n, balance) ??
            l10n.deleteAccountDriverEarningsNote
      else if (balance != null && (double.tryParse(balance) ?? 0) > 0)
        l10n.deleteAccountBalanceNote(formatCurrencyGhs(balance)),
      if (trips > 0)
        widget.driver
            ? l10n.deleteAccountDriverTripsNote(trips)
            : l10n.deleteAccountTripsNote(trips),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(top: TroskySpacing.s12),
            child: Text(
              line,
              style: TroskyTypography.body14SemiBold.copyWith(
                color: TroskyColors.textAmber,
              ),
            ),
          ),
      ],
    );
  }
}
