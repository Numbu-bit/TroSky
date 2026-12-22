import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/signed_in_user.dart';
import '../../shared/paged_list.dart';
import '../domain/wallet_args.dart';

/// Saved payment methods, newest-default first. Keep-alive so moving
/// between tabs doesn't re-fetch. Invalidate after add / update / delete.
final paymentMethodsProvider =
    FutureProvider<Result<List<PaymentMethodResponse>>>((ref) async {
      ref.watch(signedInUserIdProvider);
      return ref.read(paymentRepositoryProvider).methods();
    });

/// Recent transactions for the home card: the last 5 (newest first).
final recentTransactionsProvider =
    FutureProvider<Result<Paginated<WalletTransactionResponse>>>((ref) async {
      ref.watch(signedInUserIdProvider);
      return ref.read(paymentRepositoryProvider).transactions(limit: 5);
    });

/// Which filter chip the user has active on the expanded list.
class TransactionFilterController extends Notifier<TransactionFilter> {
  @override
  TransactionFilter build() => TransactionFilter.all;
  void set(TransactionFilter filter) => state = filter;
}

final transactionFilterProvider =
    NotifierProvider<TransactionFilterController, TransactionFilter>(
      TransactionFilterController.new,
    );

/// Expanded transactions, 50 at a time, filtered on the phone. The filter
/// looks only at what is loaded, so "Show more" stays under an empty one.
class ExpandedTransactions extends PagedNotifier<WalletTransactionResponse> {
  @override
  int get pageSize => 50;

  @override
  Future<Result<Paginated<WalletTransactionResponse>>> fetch({
    required int limit,
    required int offset,
  }) => ref
      .read(paymentRepositoryProvider)
      .transactions(limit: limit, offset: offset);

  @override
  String idOf(WalletTransactionResponse item) => item.id;
}

final expandedTransactionsProvider =
    AsyncNotifierProvider<
      ExpandedTransactions,
      Result<Paginated<WalletTransactionResponse>>
    >(ExpandedTransactions.new);

/// The current wallet balance, listed on the Top-up screen's success path
/// (not shown on P-17 per the design). Refreshes after a successful top-up.
final walletBalanceProvider = FutureProvider<Result<WalletResponse>>((
  ref,
) async {
  ref.watch(signedInUserIdProvider);
  return ref.read(paymentRepositoryProvider).wallet();
});
