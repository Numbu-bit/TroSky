import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../passenger/wallet/domain/wallet_args.dart' show walletEnabled;
import '../../l10n/app_localizations.dart';
import '../../app/app_providers.dart';
import '../application/driver_history.dart';
import '../application/driver_money_providers.dart' show fromPesewas;
import 'widgets/driver_page_footer.dart';
import 'widgets/driver_widgets.dart';
import 'widgets/weekly_goal_card.dart';

/// Earnings (D4), for any week or month (decision 67): its total, its
/// chart, and what each of its trips earned. "Withdraw to MoMo" opens D9
/// (behind `WALLET_ENABLED`); a trip opens its payment receipts (D7);
/// "Share statement" hands the trips to the share sheet as a CSV file.
class EarningsScreen extends ConsumerStatefulWidget {
  const EarningsScreen({super.key});

  @override
  ConsumerState<EarningsScreen> createState() => _EarningsScreenState();
}

/// Opens the phone's share sheet (replaced in tests).
final earningsShareProvider = Provider<Future<void> Function(ShareParams)>(
  (ref) =>
      (params) => SharePlus.instance.share(params),
);

class _EarningsScreenState extends ConsumerState<EarningsScreen> {
  /// How far back the arrows go: a year.
  int get _maxBack => _kind == EarningsRangeKind.week ? 52 : 12;

  EarningsRangeKind _kind = EarningsRangeKind.week;

  /// How many weeks or months before the current one.
  int _back = 0;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_earnings_opened'));
  }

  /// Worked out from today each time, so "this week" moves on by itself
  /// when the app stays open past Sunday.
  EarningsRange get _range {
    var range = EarningsRange.containing(_kind, ref.read(clockProvider)());
    for (var i = 0; i < _back; i++) {
      range = range.previous;
    }
    return range;
  }

  void _show(EarningsRangeKind kind, int back) {
    if (kind == _kind && back == _back) return;
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_earnings_range', {
            'kind': kind.name,
            'back': back,
          }),
        );
    setState(() {
      _kind = kind;
      _back = back;
    });
  }

  Future<void> _refresh() async {
    final range = _range;
    ref
      ..invalidate(driverEarningsRangeProvider(range))
      ..invalidate(driverEarningsRangeTripsProvider(range));
    await ref.read(driverEarningsRangeProvider(range).future);
  }

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final telemetry = ref.read(telemetryProvider);
    final share = ref.read(earningsShareProvider);
    final range = _range;
    setState(() => _sharing = true);
    final result = await statementTrips(
      ref.read(driverTripRepositoryProvider),
      range,
      ref.read(clockProvider)(),
    );
    if (!mounted) return;
    var ok = false;
    final trips = result.valueOrNull;
    if (trips != null) {
      try {
        final name = statementFileName(range);
        // The name is passed twice: see ticketShareParams.
        await share(
          ShareParams(
            subject: l10n.driverStatementSubject(_rangeText(range)),
            files: [
              XFile.fromData(
                statementCsv(range, trips),
                mimeType: 'text/csv',
                name: name,
              ),
            ],
            fileNameOverrides: [name],
          ),
        );
        ok = true;
      } on Object {
        ok = false;
      }
    }
    telemetry.emit(
      TelemetryEvent('driver_statement_shared', {
        'kind': range.kind.name,
        'trips': trips?.length ?? 0,
        'ok': ok,
      }),
    );
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!ok) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.driverStatementFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final range = _range;
    final summary = ref.watch(driverEarningsRangeProvider(range));
    final trips = ref.watch(driverEarningsRangeTripsProvider(range));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              color: TroskyColors.navy,
              padding: EdgeInsets.fromLTRB(
                TroskySpacing.s18,
                MediaQuery.paddingOf(context).top + TroskySpacing.s8,
                TroskySpacing.s18,
                TroskySpacing.s16,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  l10n.driverEarnings,
                  style: TroskyTypography.heading22ExtraBold.copyWith(
                    color: TroskyColors.white,
                  ),
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: _refresh,
                child: ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    TroskySegmentedTabs(
                      labels: [l10n.driverRangeWeek, l10n.driverRangeMonth],
                      selected: _kind.index,
                      onSelected: (i) => _show(EarningsRangeKind.values[i], 0),
                    ),
                    const SizedBox(height: TroskySpacing.s10),
                    _TotalCard(
                      range: range,
                      current: _back == 0,
                      summary: summary,
                      onRetry: () =>
                          ref.invalidate(driverEarningsRangeProvider(range)),
                      onEarlier: _back < _maxBack
                          ? () => _show(_kind, _back + 1)
                          : null,
                      onLater: _back > 0 ? () => _show(_kind, _back - 1) : null,
                    ),
                    const SizedBox(height: TroskySpacing.s14),
                    _Chart(range: range, summary: summary),
                    const SizedBox(height: TroskySpacing.s14),
                    if (_kind == EarningsRangeKind.week && _back == 0) ...[
                      WeeklyGoalCard(earned: summary.value?.valueOrNull?.total),
                      const SizedBox(height: TroskySpacing.s14),
                    ],
                    _RangeTrips(
                      trips: trips,
                      sharing: _sharing,
                      onRetry: () => ref.invalidate(
                        driverEarningsRangeTripsProvider(range),
                      ),
                      onMore: () => ref
                          .read(
                            driverEarningsRangeTripsProvider(range).notifier,
                          )
                          .loadMore(),
                      onShare: _share,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Dec 14 – Dec 20", or "December 2026"; the year too when it isn't
/// plain which.
String _rangeText(EarningsRange range) => switch (range.kind) {
  EarningsRangeKind.week =>
    '${DateFormat.MMMd().format(range.start)}'
        ' – ${DateFormat.MMMd().format(range.end)}',
  EarningsRangeKind.month => DateFormat.yMMMM().format(range.start),
};

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.range,
    required this.current,
    required this.summary,
    required this.onRetry,
    required this.onEarlier,
    required this.onLater,
  });

  final EarningsRange range;
  final bool current;
  final AsyncValue<Result<EarningsSummaryResponse>> summary;
  final VoidCallback onRetry;
  final VoidCallback? onEarlier;
  final VoidCallback? onLater;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final loaded = summary.value?.valueOrNull;
    final dates = _rangeText(range);
    Widget arrow(IconData icon, String label, VoidCallback? onTap) =>
        IconButton(
          tooltip: label,
          onPressed: onTap,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          icon: Icon(icon),
          color: TroskyColors.white,
          disabledColor: TroskyColors.whiteA40,
        );
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s20),
      decoration: BoxDecoration(
        gradient: TroskyGradients.walletCard,
        borderRadius: BorderRadius.circular(TroskyRadii.r24),
        boxShadow: TroskyShadows.earningsCard,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    current && range.kind == EarningsRangeKind.week
                        ? l10n.driverThisWeek
                        : dates,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.whiteA85,
                    ),
                  ),
                ),
              ),
              arrow(Icons.chevron_left, l10n.driverRangePrevious, onEarlier),
              arrow(Icons.chevron_right, l10n.driverRangeNext, onLater),
            ],
          ),
          if (summary.value?.failureOrNull case final failure?)
            DriverCardError(failure: failure, onRetry: onRetry, dark: true)
          else
            Text(
              loaded == null ? '–' : cedis(loaded.total),
              style: TroskyTypography.heading38ExtraBoldH100.copyWith(
                color: TroskyColors.amber,
              ),
            ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            loaded == null
                ? dates
                : l10n.driverWeekTrips(loaded.tripsCount, dates),
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA70,
            ),
          ),
          if (walletEnabled) ...[
            const SizedBox(height: TroskySpacing.s16),
            Semantics(
              button: true,
              label: l10n.driverWithdrawToMomo,
              excludeSemantics: true,
              child: Material(
                color: TroskyColors.green,
                borderRadius: BorderRadius.circular(TroskyRadii.r20),
                child: InkWell(
                  borderRadius: BorderRadius.circular(TroskyRadii.r20),
                  onTap: () => context.pushNamed(AppRoute.driverWithdraw.name),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s24,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l10n.driverWithdrawToMomo,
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
        ],
      ),
    );
  }
}

/// The range's bars (D4): a day each for a week, today's in amber; seven
/// days each for a month, the current ones in amber.
class _Chart extends ConsumerWidget {
  const _Chart({required this.range, required this.summary});

  final EarningsRange range;
  final AsyncValue<Result<EarningsSummaryResponse>> summary;

  static const double barArea = 88;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final now = ref.read(clockProvider)();
    final bars = earningsBars(
      range,
      summary.value?.valueOrNull?.buckets ?? const [],
    );
    final top = bars.fold(0, (most, bar) => math.max(most, bar.pesewas));
    final byDay = range.kind == EarningsRangeKind.week;
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DriverCardTitle(
            byDay && range.contains(now)
                ? l10n.driverThisWeek
                : _rangeText(range),
            large: true,
          ),
          const SizedBox(height: TroskySpacing.s16),
          if (summary.isLoading && !summary.hasValue)
            const DriverCardLoading()
          else
            ConstrainedBox(
              // The bars, the gap and a day's name, which grows with the
              // phone's text size.
              constraints: BoxConstraints(
                minHeight:
                    barArea +
                    TroskySpacing.s6 +
                    MediaQuery.textScalerOf(context).scale(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final (i, bar) in bars.indexed) ...[
                    if (i > 0) const SizedBox(width: TroskySpacing.s8),
                    Expanded(
                      child: Semantics(
                        label:
                            '${byDay ? DateFormat.EEEE().format(bar.first) : '${DateFormat.MMMd().format(bar.first)} – ${DateFormat.MMMd().format(bar.last)}'}: '
                            '${cedis(fromPesewas(bar.pesewas))}',
                        excludeSemantics: true,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              height: top == 0
                                  ? 2
                                  : (bar.pesewas / top * barArea).clamp(
                                      2,
                                      barArea,
                                    ),
                              decoration: BoxDecoration(
                                color:
                                    !now.isBefore(bar.first) &&
                                        now.isBefore(dayAfter(bar.last))
                                    ? TroskyColors.amber
                                    : TroskyColors.green,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(TroskyRadii.r6),
                                ),
                              ),
                            ),
                            const SizedBox(height: TroskySpacing.s6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                byDay
                                    ? DateFormat.E().format(bar.first)
                                    : '${bar.first.day}–${bar.last.day}',
                                maxLines: 1,
                                style: TroskyTypography.body11Medium.copyWith(
                                  color: TroskyColors.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// What each trip of the range earned, latest first.
class _RangeTrips extends StatelessWidget {
  const _RangeTrips({
    required this.trips,
    required this.sharing,
    required this.onRetry,
    required this.onMore,
    required this.onShare,
  });

  final AsyncValue<Result<DriverPage<EarningsTripResponse>>> trips;
  final bool sharing;
  final VoidCallback onRetry;
  final VoidCallback onMore;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final result = trips.value;
    final page = result?.valueOrNull;
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: DriverCardTitle(
                  page == null
                      ? l10n.driverRangeTripsTitle
                      : l10n.driverRangeTrips(page.total),
                  large: true,
                ),
              ),
              if (page != null && page.items.isNotEmpty)
                TextButton(
                  onPressed: sharing ? null : onShare,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: TroskyColors.green,
                  ),
                  child: Text(l10n.driverStatementShare),
                ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s4),
          if (trips.isLoading && result == null)
            const DriverCardLoading()
          else if (page == null)
            DriverCardError(failure: result?.failureOrNull, onRetry: onRetry)
          else if (page.items.isEmpty)
            Text(
              l10n.driverNoEarningsRange,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            )
          else ...[
            for (final (i, trip) in page.items.indexed)
              InkWell(
                onTap: () => context.pushNamed(
                  AppRoute.driverReceipts.name,
                  pathParameters: {'tripId': trip.tripId},
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: TroskySpacing.s10,
                  ),
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : const Border(
                            top: BorderSide(color: TroskyColors.border),
                          ),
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
                          child: TroskyIcons.busLarge(
                            color: TroskyColors.green,
                            size: 16,
                          ),
                        ),
                      ),
                      const SizedBox(width: TroskySpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.driverRouteArrow(
                                trip.originStopName,
                                trip.destinationStopName,
                              ),
                              style: TroskyTypography.body13Medium.copyWith(
                                color: TroskyColors.textPrimary,
                              ),
                            ),
                            Text(
                              l10n.driverTimePassengers(
                                dayAndTime(context, trip.departureAt),
                                trip.passengers,
                              ),
                              style: TroskyTypography.body12Regular.copyWith(
                                color: TroskyColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        cedis(trip.amount),
                        style: TroskyTypography.body13Bold.copyWith(
                          color: TroskyColors.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            DriverPageFooter(page: page, onMore: onMore),
          ],
        ],
      ),
    );
  }
}
