import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_money_providers.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_widgets.dart';

/// Payment receipts (Figma D7): what this trip's passengers paid, by
/// payment method and seat by seat. Amounts are fares, TroSky's fee
/// excluded (`GET /driver-trips/{trip_id}/payments`).
class TripReceiptsScreen extends ConsumerStatefulWidget {
  const TripReceiptsScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<TripReceiptsScreen> createState() => _TripReceiptsScreenState();
}

class _TripReceiptsScreenState extends ConsumerState<TripReceiptsScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_receipts_opened'));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final payments = ref.watch(driverTripPaymentsProvider(widget.tripId));
    final trip = ref
        .watch(driverTodayTripsProvider)
        .value
        ?.valueOrNull
        ?.items
        .where((t) => t.tripId == widget.tripId)
        .firstOrNull;
    final result = payments.value;
    final data = result?.valueOrNull;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: RefreshIndicator(
          color: TroskyColors.green,
          onRefresh: () async {
            ref.invalidate(driverTripPaymentsProvider(widget.tripId));
            await ref.read(driverTripPaymentsProvider(widget.tripId).future);
          },
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              _Header(trip: trip),
              Transform.translate(
                offset: const Offset(0, -TroskySpacing.s16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Inside the column: above the card, which overlaps
                      // the header, the card would cover the banner.
                      const DriverOfflineBanner(),
                      if (payments.isLoading && result == null)
                        const DriverCard(child: DriverCardLoading())
                      else if (result == null || result.failureOrNull != null)
                        DriverCard(
                          child: DriverCardError(
                            failure: result?.failureOrNull,
                            onRetry: () => ref.invalidate(
                              driverTripPaymentsProvider(widget.tripId),
                            ),
                          ),
                        )
                      else ...[
                        _Collected(data: data!),
                        const SizedBox(height: TroskySpacing.s16),
                        if (data.receipts.isEmpty)
                          DriverCard(
                            child: Text(
                              l10n.driverReceiptsEmpty,
                              style: TroskyTypography.body13Regular.copyWith(
                                color: TroskyColors.textSecondary,
                              ),
                            ),
                          )
                        else ...[
                          _Methods(byChannel: data.byChannel),
                          const SizedBox(height: TroskySpacing.s14),
                          _SectionLabel(l10n.driverPassengerReceipts),
                          const SizedBox(height: TroskySpacing.s10),
                          for (final receipt in data.receipts) ...[
                            _ReceiptRow(receipt: receipt),
                            const SizedBox(height: TroskySpacing.s8),
                          ],
                        ],
                      ],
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
  const _Header({required this.trip});

  final DriverTripSummary? trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = this.trip;
    return Container(
      decoration: BoxDecoration(gradient: TroskyGradients.greenHeader),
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
                    l10n.driverPaymentReceipts,
                    style: TroskyTypography.heading20ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                if (trip != null)
                  Text(
                    '${l10n.driverRouteArrow(trip.originStopName, trip.destinationStopName)}'
                    ' · ${clockTime(context, trip.scheduledDepartureAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.whiteA70,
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

/// "This trip collected" with passengers and the fare per seat (D7).
class _Collected extends StatelessWidget {
  const _Collected({required this.data});

  final TripPaymentsResponse data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      padding: const EdgeInsets.all(TroskySpacing.s18),
      shadow: TroskyShadows.receiptCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.driverTripCollected,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            cedis(data.totalCollected),
            style: TroskyTypography.heading34ExtraBold.copyWith(
              color: TroskyColors.green,
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          Row(
            children: [
              _Stat(
                value: '${data.receipts.length}',
                label: l10n.driverStatPassengers,
              ),
              const SizedBox(width: TroskySpacing.s16),
              _Stat(
                value: cedis(data.farePerSeat),
                label: l10n.driverStatPerSeat,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $value',
    excludeSemantics: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TroskyTypography.heading15Bold.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: TroskyTypography.body10Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

/// The dot colour D7 gives each payment method.
Color channelColor(PaymentChannel channel) => switch (channel) {
  PaymentChannel.mtnMomo ||
  PaymentChannel.telecelCash ||
  PaymentChannel.airteltigoMoney => TroskyColors.amber,
  PaymentChannel.wallet => TroskyColors.blue,
  PaymentChannel.card => TroskyColors.green,
};

String channelName(AppLocalizations l10n, PaymentChannel channel) =>
    switch (channel) {
      PaymentChannel.mtnMomo => l10n.walletBrandMtnMomo,
      PaymentChannel.telecelCash => l10n.driverChannelTelecel,
      PaymentChannel.airteltigoMoney => l10n.driverChannelAirtelTigo,
      PaymentChannel.wallet => l10n.driverChannelWallet,
      PaymentChannel.card => l10n.driverChannelCard,
    };

class _Methods extends StatelessWidget {
  const _Methods({required this.byChannel});

  final List<ChannelTotalResponse> byChannel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      radius: TroskyRadii.r16,
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s16,
        vertical: TroskySpacing.s14,
      ),
      shadow: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionLabel(l10n.driverPaymentMethods),
          const SizedBox(height: TroskySpacing.s12),
          for (final (i, total) in byChannel.indexed) ...[
            if (i > 0) const SizedBox(height: TroskySpacing.s10),
            Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: channelColor(total.channel),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s10),
                Expanded(
                  child: Text(
                    channelName(l10n, total.channel),
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                ),
                Text(
                  l10n.driverPassengerCount(total.passengers),
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s10),
                Text(
                  cedis(total.amount),
                  style: TroskyTypography.body13Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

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

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({required this.receipt});

  final SeatReceiptResponse receipt;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = receipt.passengerName.trim();
    final paidAt = receipt.paidAt;
    final line = [
      l10n.driverSeatLabel(receipt.seatLabel),
      channelName(l10n, receipt.channel),
      if (paidAt != null) clockTime(context, paidAt),
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s14,
        vertical: TroskySpacing.s12,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              gradient: TroskyGradients.avatar,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                name.isEmpty ? '?' : name.characters.first.toUpperCase(),
                style: TroskyTypography.heading14Bold.copyWith(
                  color: TroskyColors.white,
                ),
              ),
            ),
          ),
          const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TroskyTypography.body13SemiBold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
                Text(
                  line,
                  style: TroskyTypography.body11Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            cedis(receipt.amount),
            style: TroskyTypography.heading14Bold.copyWith(
              color: TroskyColors.green,
            ),
          ),
        ],
      ),
    );
  }
}
