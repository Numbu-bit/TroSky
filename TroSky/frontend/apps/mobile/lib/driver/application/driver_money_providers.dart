// The driver's money: a trip's payment receipts (D7) and payouts of the
// wallet their earnings are credited to (D9).

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import 'driver_providers.dart';

/// What [tripId]'s passengers paid (D7). Names inside are PII.
final driverTripPaymentsProvider = FutureProvider.autoDispose
    .family<Result<TripPaymentsResponse>, String>((ref, tripId) {
      ref.watch(driverAccountProvider);
      return ref.read(driverTripRepositoryProvider).tripPayments(tripId);
    }, retry: noRetry);

/// The wallet balance, which a payout can't exceed (D9).
final driverWalletProvider = FutureProvider.autoDispose<Result<WalletResponse>>(
  (ref) {
    ref.watch(driverAccountProvider);
    return ref.read(paymentRepositoryProvider).wallet();
  },
  retry: noRetry,
);

/// The driver's recent payouts, newest first (D9).
final driverWithdrawalsProvider =
    FutureProvider.autoDispose<Result<Paginated<WithdrawalResponse>>>((ref) {
      ref.watch(driverAccountProvider);
      return ref.read(paymentRepositoryProvider).withdrawals(limit: 10);
    }, retry: noRetry);

/// The driver's pay waiting for the team, as a ticket wasn't scanned (D9).
final driverHeldEarningsProvider =
    FutureProvider.autoDispose<Result<Paginated<HeldEarningResponse>>>((ref) {
      ref.watch(driverAccountProvider);
      return ref.read(paymentRepositoryProvider).heldEarnings();
    }, retry: noRetry);

/// The driver's saved mobile money numbers: the default one is offered as
/// the payout number (D9).
final driverPayoutMethodsProvider =
    FutureProvider.autoDispose<Result<List<PaymentMethodResponse>>>((ref) {
      ref.watch(driverAccountProvider);
      return ref.read(paymentRepositoryProvider).methods();
    }, retry: noRetry);

/// The smallest payout the backend accepts (`MIN_WITHDRAWAL_AMOUNT_GHS`).
const int minWithdrawalCedis = 10;

/// Why an amount typed on D9 can't be paid out, or null when it can.
enum WithdrawAmountProblem { invalid, belowMinimum, aboveBalance }

/// Checks [text] against the backend's rules: a positive amount with at
/// most two decimal places, at least [minWithdrawalCedis], no more than
/// [balance]. Compares in pesewas so no floating-point error creeps in.
WithdrawAmountProblem? checkWithdrawAmount(String text, String balance) {
  final pesewas = toPesewas(text.trim());
  if (pesewas == null || pesewas <= 0) return WithdrawAmountProblem.invalid;
  if (pesewas < minWithdrawalCedis * 100) {
    return WithdrawAmountProblem.belowMinimum;
  }
  if (owedToTrosky(balance) != null) return WithdrawAmountProblem.aboveBalance;
  final available = toPesewas(balance);
  if (available != null && pesewas > available) {
    return WithdrawAmountProblem.aboveBalance;
  }
  return null;
}

/// What a balance below zero owes TroSky ("-12.50" → "12.50"): the driver
/// kept more cash than their share. Null when nothing is owed.
String? owedToTrosky(String? balance) {
  if (balance == null || !balance.startsWith('-')) return null;
  final owed = toPesewas(balance.substring(1));
  return owed == null || owed == 0 ? null : fromPesewas(owed);
}

/// "12.5" → 1250. Null for anything that isn't a plain amount with at
/// most two decimal places (no signs, exponents or separators).
int? toPesewas(String amount) {
  final match = RegExp(r'^(\d{1,9})(?:\.(\d{0,2}))?$').firstMatch(amount);
  if (match == null) return null;
  final cedis = int.parse(match.group(1)!);
  final fraction = (match.group(2) ?? '').padRight(2, '0');
  return cedis * 100 + int.parse(fraction);
}

/// 1250 → "12.50", the shape the backend's Decimal expects.
String fromPesewas(int pesewas) =>
    '${pesewas ~/ 100}.${(pesewas % 100).toString().padLeft(2, '0')}';
