// P-17 Wallet home. Dark navy header, then the balance card with Top up
// (derived from the driver's D4 earnings card, decision 50: a wallet
// that hides its balance isn't trusted; audit 04, P0 #2), then two white
// cards on a light surface: Payment Methods and Recent Transactions.
// "See all" expands the transactions list in-page — no new route — into
// a filter-chip + larger-page view. Pull down to refresh all three.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/money_text.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../shared/paged_list.dart';
import '../application/wallet_providers.dart';
import '../domain/mobile_network.dart';
import '../domain/wallet_args.dart';
import 'payment_brand.dart';

class WalletScreen extends ConsumerStatefulWidget {
  const WalletScreen({super.key});

  @override
  ConsumerState<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends ConsumerState<WalletScreen> {
  bool _expanded = false;
  bool _openedTracked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_openedTracked) return;
    _openedTracked = true;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('wallet_opened', {'from': 'tab'}));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        // The navy header runs up behind the status bar and pads itself
        // below it (as on Profile); the side insets stay for a cutout.
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(key: const Key('walletHeader'), title: l10n.walletTitle),
              Expanded(
                child: RefreshIndicator(
                  color: TroskyColors.green,
                  onRefresh: () async {
                    ref
                      ..invalidate(walletBalanceProvider)
                      ..invalidate(paymentMethodsProvider)
                      ..invalidate(recentTransactionsProvider)
                      ..invalidate(expandedTransactionsProvider);
                    await ref.read(walletBalanceProvider.future);
                  },
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      TroskySpacing.s16,
                      TroskySpacing.s16,
                      TroskySpacing.s16,
                      TroskySpacing.s24,
                    ),
                    children: [
                      const _BalanceCard(),
                      const SizedBox(height: TroskySpacing.s16),
                      _PaymentMethodsCard(),
                      const SizedBox(height: TroskySpacing.s16),
                      _TransactionsCard(
                        expanded: _expanded,
                        onToggleExpanded: () {
                          final nowExpanded = !_expanded;
                          setState(() => _expanded = nowExpanded);
                          ref
                              .read(telemetryProvider)
                              .emit(
                                TelemetryEvent(
                                  nowExpanded
                                      ? 'wallet_transactions_expanded'
                                      : 'wallet_transactions_collapsed',
                                ),
                              );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({super.key, required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        MediaQuery.paddingOf(context).top + TroskySpacing.s16,
        TroskySpacing.s16,
        TroskySpacing.s20,
      ),
      color: TroskyColors.navyDeep,
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: TroskyTypography.heading22ExtraBold.copyWith(
            color: TroskyColors.white,
          ),
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────── Balance

/// The balance and a Top up button, styled as the driver's D4 earnings
/// card (decision 50). Top up uses the default MoMo number, or asks for
/// one first when none is saved.
class _BalanceCard extends ConsumerWidget {
  const _BalanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(walletBalanceProvider);
    // Reloading is another person signing in: not the last one's money.
    final balance = async.isReloading ? null : async.value?.valueOrNull;
    final failed =
        async.hasError ||
        (async.value?.failureOrNull != null && !async.isLoading);
    final amount = balance == null ? null : formatCurrencyGhs(balance.balance);
    return Container(
      key: const Key('walletBalanceCard'),
      padding: const EdgeInsets.all(TroskySpacing.s20),
      decoration: BoxDecoration(
        gradient: TroskyGradients.walletCard,
        borderRadius: BorderRadius.circular(TroskyRadii.r24),
        boxShadow: TroskyShadows.walletCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Read once, with the amount, below.
          ExcludeSemantics(
            excluding: !failed,
            child: Text(
              l10n.walletBalanceLabel,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.whiteA50,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          if (failed)
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.walletBalanceError,
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(walletBalanceProvider),
                  style: TextButton.styleFrom(
                    foregroundColor: TroskyColors.amber,
                    minimumSize: const Size(48, 48),
                  ),
                  child: Text(l10n.walletRetry),
                ),
              ],
            )
          else
            Semantics(
              container: true,
              label: amount == null
                  ? l10n.walletBalanceLoading
                  : l10n.walletBalanceSemantics(amount),
              excludeSemantics: true,
              child: Text(
                amount ?? '–',
                key: const Key('walletBalanceAmount'),
                style: TroskyTypography.heading38ExtraBoldH100.copyWith(
                  color: TroskyColors.amber,
                ),
              ),
            ),
          const SizedBox(height: TroskySpacing.s16),
          Semantics(
            button: true,
            label: l10n.walletTopUpTitle,
            excludeSemantics: true,
            child: Material(
              color: TroskyColors.buttonGreen,
              borderRadius: BorderRadius.circular(TroskyRadii.r20),
              child: InkWell(
                key: const Key('walletTopUpButton'),
                borderRadius: BorderRadius.circular(TroskyRadii.r20),
                onTap: () => _topUp(context, ref),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s24,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.walletTopUpTitle,
                        style: TroskyTypography.body13Bold.copyWith(
                          color: TroskyColors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _topUp(BuildContext context, WidgetRef ref) async {
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('wallet_topup_tapped', const {'from': 'balance'}));
    final result = await ref.read(paymentMethodsProvider.future);
    if (!context.mounted) return;
    // A failed load isn't "no numbers saved": say so and let the next tap
    // try again, rather than asking someone with a number to add one.
    if (result case Err(:final failure)) {
      ref.invalidate(paymentMethodsProvider);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failureMessage(context, failure))));
      return;
    }
    final methods = result.valueOrNull ?? const <PaymentMethodResponse>[];
    final momo = methods.where(_canTopUpFrom).toList();
    final method =
        momo.where((m) => m.isDefault).firstOrNull ?? momo.firstOrNull;
    if (method == null) {
      _openAddMethodPicker(context, ref);
      return;
    }
    unawaitedGo(context, AppRoute.topUp.name, extra: TopUpArgs(method: method));
  }
}

/// Only mobile money numbers can fund the wallet.
bool _canTopUpFrom(PaymentMethodResponse m) => switch (m.channel) {
  PaymentChannel.mtnMomo ||
  PaymentChannel.telecelCash ||
  PaymentChannel.airteltigoMoney => true,
  PaymentChannel.card || PaymentChannel.wallet || PaymentChannel.cash => false,
};

// ──────────────────────────────────────────────────────────────── Methods

class _PaymentMethodsCard extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final asyncMethods = ref.watch(paymentMethodsProvider);
    return _Card(
      title: l10n.walletPaymentMethodsTitle,
      child: asyncMethods.when(
        loading: () => TroskyLoadingBlocks(
          label: l10n.driverLoading,
          count: 2,
          itemHeight: 20,
          radius: TroskyRadii.r8,
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s16),
        ),
        error: (_, _) => TroskyInlineError(
          message: l10n.walletErrorLoad,
          retryLabel: l10n.walletRetry,
          onRetry: () {
            ref.invalidate(paymentMethodsProvider);
          },
        ),
        data: (result) => switch (result) {
          Err() => TroskyInlineError(
            message: l10n.walletErrorLoad,
            retryLabel: l10n.walletRetry,
            onRetry: () => ref.invalidate(paymentMethodsProvider),
          ),
          Ok(:final value) => _MethodsList(methods: value),
        },
      ),
    );
  }
}

class _MethodsList extends ConsumerWidget {
  const _MethodsList({required this.methods});
  final List<PaymentMethodResponse> methods;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (methods.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.walletNoPaymentMethods,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          _AddMethodButton(),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in methods) _MethodRow(method: m),
        Divider(height: TroskySpacing.s16, color: TroskyColors.dividerSubtle),
        _AddMethodButton(),
      ],
    );
  }
}

class _MethodRow extends ConsumerWidget {
  const _MethodRow({required this.method});
  final PaymentMethodResponse method;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final brandName = paymentBrandName(l10n, method.channel);
    final semantics =
        '$brandName, ${l10n.walletEndingIn(_last4(method.maskedNumber))}'
        '${method.isDefault ? ', ${l10n.walletDefault}' : ''}';
    return Semantics(
      label: semantics,
      button: true,
      child: InkWell(
        onTap: method.isDefault
            ? null
            : () => _openMethodSheet(context, ref, method),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s10),
          child: Row(
            children: [
              PaymentMethodLogo(method.channel),
              const SizedBox(width: TroskySpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      brandName,
                      style: TroskyTypography.body14SemiBold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      method.maskedNumber,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (method.isDefault) _DefaultPill(label: l10n.walletDefault),
            ],
          ),
        ),
      ),
    );
  }
}

class _DefaultPill extends StatelessWidget {
  const _DefaultPill({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.background,
        borderRadius: BorderRadius.circular(TroskyRadii.r12),
      ),
      child: Text(
        label,
        style: TroskyTypography.body12SemiBoldH133.copyWith(
          color: TroskyColors.textPrimary,
        ),
      ),
    );
  }
}

class _AddMethodButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return TextButton(
      onPressed: () {
        ref
            .read(telemetryProvider)
            .emit(TelemetryEvent('wallet_add_method_opened'));
        _openAddMethodPicker(context, ref);
      },
      child: Text(l10n.walletAddMethod),
    );
  }
}

// ──────────────────────────────────────────────────────────── Transactions

class _TransactionsCard extends ConsumerWidget {
  const _TransactionsCard({
    required this.expanded,
    required this.onToggleExpanded,
  });
  final bool expanded;
  final VoidCallback onToggleExpanded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return _Card(
      title: l10n.walletRecentTransactions,
      trailing: TextButton(
        onPressed: onToggleExpanded,
        child: Text(expanded ? l10n.walletSeeLess : l10n.walletSeeAll),
      ),
      child: expanded ? _ExpandedTransactions() : _RecentTransactions(),
    );
  }
}

class _RecentTransactions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final async = ref.watch(recentTransactionsProvider);
    return async.when(
      loading: () => TroskyLoadingBlocks(
        label: l10n.driverLoading,
        count: 2,
        itemHeight: 20,
        radius: TroskyRadii.r8,
        padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s16),
      ),
      error: (_, _) => TroskyInlineError(
        message: l10n.walletErrorLoad,
        retryLabel: l10n.walletRetry,
        onRetry: () => ref.invalidate(recentTransactionsProvider),
      ),
      data: (result) => switch (result) {
        Err() => TroskyInlineError(
          message: l10n.walletErrorLoad,
          retryLabel: l10n.walletRetry,
          onRetry: () => ref.invalidate(recentTransactionsProvider),
        ),
        Ok(:final value) when value.items.isEmpty => _EmptyTransactions(),
        Ok(:final value) => Column(
          children: [for (final t in value.items) _TransactionRow(txn: t)],
        ),
      },
    );
  }
}

class _ExpandedTransactions extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final filter = ref.watch(transactionFilterProvider);
    final async = ref.watch(expandedTransactionsProvider);
    final transactions = ref.read(expandedTransactionsProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FilterChips(selected: filter),
        const SizedBox(height: TroskySpacing.s8),
        async.when(
          loading: () => TroskyLoadingBlocks(
            label: l10n.driverLoading,
            count: 2,
            itemHeight: 20,
            radius: TroskyRadii.r8,
            padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s16),
          ),
          error: (_, _) => TroskyInlineError(
            message: l10n.walletErrorLoad,
            retryLabel: l10n.walletRetry,
            onRetry: () => ref.invalidate(expandedTransactionsProvider),
          ),
          data: (result) => switch (result) {
            Err() => TroskyInlineError(
              message: l10n.walletErrorLoad,
              retryLabel: l10n.walletRetry,
              onRetry: () => ref.invalidate(expandedTransactionsProvider),
            ),
            Ok(:final value) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildGrouped(context, value.items, filter, l10n),
                if (transactions.hasMore)
                  ShowMoreButton(onMore: transactions.loadMore),
              ],
            ),
          },
        ),
      ],
    );
  }

  Widget _buildGrouped(
    BuildContext context,
    List<WalletTransactionResponse> items,
    TransactionFilter filter,
    AppLocalizations l10n,
  ) {
    final filtered = items
        .where((t) => filterIncludes(filter, kindFor(t)))
        .toList();
    if (filtered.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s16),
        child: Text(
          l10n.walletNoMatches,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      );
    }
    // Simple day grouping; the design uses "Today / Yesterday / EEE d MMM".
    final grouped = <String, List<WalletTransactionResponse>>{};
    for (final t in filtered) {
      final key = _dayHeader(l10n, t.createdAt);
      (grouped[key] ??= []).add(t);
    }
    return Column(
      children: [
        for (final entry in grouped.entries) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                entry.key,
                style: TroskyTypography.body12SemiBoldH133.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
          ),
          for (final t in entry.value) _TransactionRow(txn: t),
        ],
      ],
    );
  }
}

class _FilterChips extends ConsumerWidget {
  const _FilterChips({required this.selected});
  final TransactionFilter selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    Widget chip(TransactionFilter f, String label) {
      final active = selected == f;
      return Padding(
        padding: const EdgeInsets.only(right: TroskySpacing.s8),
        child: ChoiceChip(
          label: Text(label),
          selected: active,
          onSelected: (_) {
            ref.read(transactionFilterProvider.notifier).set(f);
            ref
                .read(telemetryProvider)
                .emit(
                  TelemetryEvent('wallet_filter_changed', {'type': f.name}),
                );
          },
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        children: [
          chip(TransactionFilter.all, l10n.walletFilterAll),
          chip(TransactionFilter.topUps, l10n.walletFilterTopUps),
          chip(TransactionFilter.trips, l10n.walletFilterTrips),
          chip(TransactionFilter.refunds, l10n.walletFilterRefunds),
        ],
      ),
    );
  }
}

class _TransactionRow extends ConsumerWidget {
  const _TransactionRow({required this.txn});
  final WalletTransactionResponse txn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final kind = kindFor(txn);
    final isCredit = txn.entryType == WalletEntryType.credit;
    final amountText = '${isCredit ? '+' : ''}${formatCurrencyGhs(txn.amount)}';
    final amountColor = isCredit
        ? TroskyColors.textSuccess
        : TroskyColors.textPrimary;
    final (iconData, bg) = _kindIcon(kind);
    return Semantics(
      label:
          '${_kindLabel(l10n, kind)}, $amountText, ${_timeLabel(l10n, txn.createdAt)}',
      button: true,
      child: InkWell(
        onTap: () {
          ref
              .read(telemetryProvider)
              .emit(
                TelemetryEvent('wallet_transaction_opened', {
                  'type': kind.name,
                }),
              );
          _openTransactionDetail(context, txn);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s10),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(TroskyRadii.r8),
                ),
                alignment: Alignment.center,
                child: Icon(
                  iconData,
                  size: 20,
                  color: TroskyColors.textPrimary,
                ),
              ),
              const SizedBox(width: TroskySpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      txn.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.body14SemiBold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _timeLabel(l10n, txn.createdAt),
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                amountText,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: amountColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s16),
      child: Text(
        l10n.walletTransactionsEmpty,
        textAlign: TextAlign.center,
        style: TroskyTypography.body14Regular.copyWith(
          color: TroskyColors.textSecondary,
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────── Primitives

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child, this.trailing});
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r16),
      ),
      padding: const EdgeInsets.all(TroskySpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TroskyTypography.heading18Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: TroskySpacing.s8),
          child,
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────── Formatters

final NumberFormat _currencyGhs = NumberFormat.currency(
  locale: 'en_GH',
  symbol: '₵',
  decimalDigits: 2,
);

/// Public so unit tests can import and assert the output.
String formatCurrencyGhs(String amountDecimalString) {
  final v = double.tryParse(amountDecimalString) ?? 0;
  return moneyText(_currencyGhs.format(v));
}

String _timeLabel(AppLocalizations l10n, DateTime at) {
  final now = DateTime.now();
  final local = at.toLocal();
  final localDay = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(localDay).inDays;
  final hhmm = DateFormat('HH:mm').format(local);
  if (diff == 0) return '${l10n.paymentToday} $hhmm';
  if (diff == 1) return '${l10n.tripsYesterday} $hhmm';
  return DateFormat('EEE d MMM').format(local);
}

String _dayHeader(AppLocalizations l10n, DateTime at) {
  final now = DateTime.now();
  final local = at.toLocal();
  final localDay = DateTime(local.year, local.month, local.day);
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(localDay).inDays;
  if (diff == 0) return l10n.paymentToday;
  if (diff == 1) return l10n.tripsYesterday;
  return DateFormat('EEE d MMM').format(local);
}

String _last4(String maskedNumber) {
  final digits = maskedNumber.replaceAll(RegExp(r'\D'), '');
  return digits.length <= 4 ? digits : digits.substring(digits.length - 4);
}

(IconData, Color) _kindIcon(TransactionKind kind) => switch (kind) {
  TransactionKind.topUp => (Icons.add_circle_outline, TroskyColors.background),
  TransactionKind.trip => (
    Icons.directions_bus_outlined,
    TroskyColors.background,
  ),
  TransactionKind.refund => (Icons.undo_rounded, TroskyColors.background),
  TransactionKind.earning => (Icons.payments_outlined, TroskyColors.background),
  TransactionKind.withdrawal => (
    Icons.account_balance_wallet_outlined,
    TroskyColors.background,
  ),
  TransactionKind.adjustment => (Icons.tune_rounded, TroskyColors.background),
  TransactionKind.cashCollected => (
    Icons.payments_outlined,
    TroskyColors.background,
  ),
};

String _kindLabel(AppLocalizations l10n, TransactionKind kind) =>
    switch (kind) {
      TransactionKind.topUp => l10n.walletKindTopUp,
      TransactionKind.trip => l10n.walletKindTrip,
      TransactionKind.refund => l10n.walletKindRefund,
      TransactionKind.earning => l10n.walletKindEarning,
      TransactionKind.withdrawal => l10n.walletKindWithdrawal,
      TransactionKind.adjustment => l10n.walletKindAdjustment,
      TransactionKind.cashCollected => l10n.walletKindCashCollected,
    };

// ─────────────────────────────────────────────────────────────── Sheets

void _openMethodSheet(
  BuildContext context,
  WidgetRef ref,
  PaymentMethodResponse method,
) {
  final l10n = AppLocalizations.of(context);
  // The row this sheet came from may be rebuilt or gone by the time the
  // request answers, so keep the provider container and the messenger.
  final container = ProviderScope.containerOf(context);
  final messenger = ScaffoldMessenger.of(context);
  void failed(String action, AppFailure failure) {
    container
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('wallet_payment_method_action_failed', {
            'action': action,
            'type': method.channel.name,
          }),
        );
    if (!messenger.mounted) return;
    messenger.showSnackBar(
      SnackBar(content: Text(failureMessage(messenger.context, failure))),
    );
  }

  ref
      .read(telemetryProvider)
      .emit(
        TelemetryEvent('wallet_payment_method_tapped', {
          'type': method.channel.name,
        }),
      );
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: TroskyColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(TroskyRadii.r24),
      ),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(TroskySpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s12),
            Text(
              method.maskedNumber,
              style: TroskyTypography.heading18Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
            TroskyButton(
              label: l10n.walletSetAsDefault,
              variant: TroskyButtonVariant.outline,
              onPressed: () async {
                Navigator.of(sheetCtx).pop();
                final res = await container
                    .read(paymentRepositoryProvider)
                    .updateMethod(
                      method.id,
                      const PaymentMethodUpdateRequest(isDefault: true),
                    );
                if (res case Err(:final failure)) {
                  failed('set_default', failure);
                }
                if (res is Ok) {
                  container
                      .read(telemetryProvider)
                      .emit(
                        TelemetryEvent('wallet_payment_method_set_default', {
                          'type': method.channel.name,
                        }),
                      );
                  container.invalidate(paymentMethodsProvider);
                }
              },
            ),
            const SizedBox(height: TroskySpacing.s8),
            TroskyButton(
              label: l10n.walletRemoveMethod,
              variant: TroskyButtonVariant.danger,
              onPressed: () async {
                // Removing a number can't be undone, so ask first (as
                // Favourites does; audit 04, P1 #15).
                final confirmed = await _confirmRemove(sheetCtx, method);
                if (confirmed != true || !sheetCtx.mounted) return;
                Navigator.of(sheetCtx).pop();
                final res = await container
                    .read(paymentRepositoryProvider)
                    .deleteMethod(method.id);
                // It used to check the closed sheet's context here, so the
                // list was never refreshed and a removed number stayed until
                // the app restarted (owner's phone test, 17 Dec 2026).
                if (res case Err(:final failure)) {
                  failed('remove', failure);
                }
                if (res is Ok) {
                  container
                      .read(telemetryProvider)
                      .emit(
                        TelemetryEvent('wallet_payment_method_removed', {
                          'type': method.channel.name,
                        }),
                      );
                  container.invalidate(paymentMethodsProvider);
                }
              },
            ),
          ],
        ),
      ),
    ),
  );
}

Future<bool?> _confirmRemove(
  BuildContext context,
  PaymentMethodResponse method,
) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<bool>(
    context: context,
    backgroundColor: TroskyColors.surface,
    showDragHandle: true,
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          TroskySpacing.s8,
          TroskySpacing.s20,
          TroskySpacing.s20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.walletRemoveConfirmTitle,
              style: TroskyTypography.heading22ExtraBold,
            ),
            const SizedBox(height: TroskySpacing.s8),
            Text(
              l10n.walletRemoveConfirmBody(method.maskedNumber),
              style: TroskyTypography.body14Regular,
            ),
            const SizedBox(height: TroskySpacing.s16),
            TroskyButton(
              key: const Key('walletRemoveConfirm'),
              label: l10n.walletRemoveMethod,
              variant: TroskyButtonVariant.danger,
              onPressed: () => Navigator.of(sheetCtx).pop(true),
            ),
            const SizedBox(height: TroskySpacing.s8),
            TroskyButton(
              label: l10n.walletRemoveKeep,
              variant: TroskyButtonVariant.outline,
              onPressed: () => Navigator.of(sheetCtx).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
}

void _openAddMethodPicker(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: TroskyColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(TroskyRadii.r24),
      ),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(TroskySpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s12),
            Text(
              l10n.walletAddMethodTitle,
              style: TroskyTypography.heading18Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
            _PickerRow(
              brand: PaymentBrand.mtnMomo,
              label: l10n.walletBrandMtnMomo,
              enabled: true,
              onTap: () {
                Navigator.of(sheetCtx).pop();
                _showMomoForm(context, ref);
              },
            ),
            _PickerRow(
              brand: PaymentBrand.telecelCash,
              label: l10n.walletBrandTelecelCash,
              enabled: false,
              comingSoon: l10n.walletComingSoon,
            ),
            _PickerRow(
              brand: PaymentBrand.visa,
              label: l10n.walletBrandVisa,
              enabled: false,
              comingSoon: l10n.walletComingSoon,
            ),
          ],
        ),
      ),
    ),
  );
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.brand,
    required this.label,
    required this.enabled,
    this.onTap,
    this.comingSoon,
  });
  final PaymentBrand brand;
  final String label;
  final bool enabled;
  final VoidCallback? onTap;
  final String? comingSoon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: comingSoon == null || enabled ? label : '$label, $comingSoon',
      // excludeSemantics drops the InkWell's own tap: give it back here.
      onTap: enabled ? onTap : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
            child: Row(
              children: [
                TroskyPaymentBrandLogo(brand),
                const SizedBox(width: TroskySpacing.s12),
                Expanded(
                  child: Text(
                    label,
                    style: TroskyTypography.body14SemiBold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                ),
                if (!enabled)
                  if (comingSoon case final text?)
                    Text(
                      text,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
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

void _showMomoForm(BuildContext context, WidgetRef ref) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TroskyColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(TroskyRadii.r24),
      ),
    ),
    builder: (sheetCtx) => Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(sheetCtx).bottom,
      ),
      child: SafeArea(
        child: _MomoForm(
          onAdded: (method) {
            Navigator.of(sheetCtx).pop();
            unawaitedGo(
              context,
              AppRoute.topUp.name,
              extra: TopUpArgs(method: method),
            );
          },
        ),
      ),
    ),
  );
}

/// Add an MTN MoMo number. A number that isn't valid is refused with a
/// reason; one from another network gets a friendly warning first, and
/// "Add anyway" for a number moved to MTN.
class _MomoForm extends ConsumerStatefulWidget {
  const _MomoForm({required this.onAdded});

  final void Function(PaymentMethodResponse method) onAdded;

  @override
  ConsumerState<_MomoForm> createState() => _MomoFormState();
}

class _MomoFormState extends ConsumerState<_MomoForm> {
  final _controller = TextEditingController();
  String? _error;

  /// The other-network note: advice, so it isn't shown in red.
  String? _warning;

  /// The number the passenger was warned about; pressing Add again for
  /// the same number saves it.
  String? _warnedFor;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final e164 = tryNormalizePhoneNumber(_controller.text);
    final network = e164 == null ? null : networkOf(e164);
    // A landline or an unknown prefix can't hold mobile money.
    if (e164 == null || network == null) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('wallet_add_method_refused', {
              'type': 'mtn_momo',
              'reason': 'invalid_number',
            }),
          );
      setState(() {
        _warning = null;
        _error = l10n.walletMomoFormInvalid;
      });
      return;
    }
    final other = switch (network) {
      MobileNetwork.telecel => l10n.walletBrandTelecelCash,
      MobileNetwork.airteltigo => l10n.walletBrandAirteltigo,
      MobileNetwork.mtn => null,
    };
    if (other != null && _warnedFor != e164) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('wallet_add_method_network_warned', {
              'type': 'mtn_momo',
            }),
          );
      setState(() {
        _warnedFor = e164;
        _error = null;
        _warning = l10n.walletMomoFormOtherNetwork(other);
      });
      return;
    }
    setState(() => _busy = true);
    final res = await ref
        .read(paymentRepositoryProvider)
        .addMethod(
          PaymentMethodCreateRequest(
            channel: PaymentChannel.mtnMomo,
            phoneNumber: e164,
          ),
        );
    if (!mounted) return;
    setState(() => _busy = false);
    switch (res) {
      case Ok(:final value):
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('wallet_add_method_submitted', {
                'type': 'mtn_momo',
              }),
            );
        ref.invalidate(paymentMethodsProvider);
        widget.onAdded(value);
      case Err(:final failure):
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('wallet_add_method_refused', {
                'type': 'mtn_momo',
                'reason': 'server',
              }),
            );
        setState(() {
          _warning = null;
          _error = failureMessage(context, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final warned =
        _warnedFor != null &&
        tryNormalizePhoneNumber(_controller.text) == _warnedFor;
    return Padding(
      padding: const EdgeInsets.all(TroskySpacing.s20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: TroskySheetHandle()),
          const SizedBox(height: TroskySpacing.s12),
          Text(
            l10n.walletMomoFormTitle,
            style: TroskyTypography.heading18Bold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          TextField(
            controller: _controller,
            keyboardType: TextInputType.phone,
            onChanged: (_) {
              if (_error != null || _warning != null) {
                setState(() {
                  _error = null;
                  _warning = null;
                });
              }
            },
            decoration: InputDecoration(
              labelText: l10n.walletMomoFormPhoneLabel,
              hintText: '024 123 4567',
              errorText: _error,
              errorMaxLines: 3,
              helperText: _warning,
              helperMaxLines: 4,
              helperStyle: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s16),
          TroskyButton(
            label: warned ? l10n.walletAddAnyway : l10n.walletAddMethod,
            variant: TroskyButtonVariant.primary,
            loading: _busy,
            onPressed: _busy ? null : _submit,
          ),
        ],
      ),
    );
  }
}

void unawaitedGo(BuildContext context, String name, {Object? extra}) {
  context.pushNamed(name, extra: extra);
}

// ───────────────────────────────────────────────── Transaction detail sheet

void _openTransactionDetail(
  BuildContext context,
  WalletTransactionResponse txn,
) {
  final l10n = AppLocalizations.of(context);
  showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: TroskyColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(TroskyRadii.r24),
      ),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(TroskySpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s12),
            Text(
              txn.description,
              style: TroskyTypography.heading18Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            Text(
              '${txn.entryType == WalletEntryType.credit ? '+' : '-'}${formatCurrencyGhs(txn.amount)}',
              style: TroskyTypography.heading22ExtraBold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            Text(
              '${l10n.walletTxnReference}: ${txn.id}',
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            if (txn.referenceType == WalletReferenceType.bookingPayment &&
                txn.referenceId != null) ...[
              const SizedBox(height: TroskySpacing.s12),
              _ViewTripButton(
                paymentId: txn.referenceId!,
                onBooking: (bookingId) {
                  Navigator.of(sheetCtx).pop();
                  context.pushNamed(
                    AppRoute.bookingDetails.name,
                    pathParameters: {'bookingId': bookingId},
                  );
                },
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

/// "View trip" on a trip payment: a booking payment's reference is the
/// payment, so look up its booking first, then open Booking details
/// (audit 04, P1 #14). Says so when the trip can't be found.
class _ViewTripButton extends ConsumerStatefulWidget {
  const _ViewTripButton({required this.paymentId, required this.onBooking});

  final String paymentId;
  final ValueChanged<String> onBooking;

  @override
  ConsumerState<_ViewTripButton> createState() => _ViewTripButtonState();
}

class _ViewTripButtonState extends ConsumerState<_ViewTripButton> {
  bool _loading = false;
  String? _error;

  Future<void> _open() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    ref.read(telemetryProvider).emit(TelemetryEvent('wallet_view_trip_tapped'));
    final result = await ref
        .read(paymentRepositoryProvider)
        .get(widget.paymentId);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case Ok(value: PaymentResponse(:final bookingId?)):
        setState(() => _loading = false);
        widget.onBooking(bookingId);
      case Ok():
        setState(() {
          _loading = false;
          _error = l10n.walletViewTripMissing;
        });
      case Err(:final failure):
        setState(() {
          _loading = false;
          _error = failureMessage(context, failure);
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton(
          key: const Key('walletViewTrip'),
          onPressed: _loading ? null : _open,
          child: _loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.walletViewTrip),
        ),
        if (_error case final error?)
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textRed,
              ),
            ),
          ),
      ],
    );
  }
}
