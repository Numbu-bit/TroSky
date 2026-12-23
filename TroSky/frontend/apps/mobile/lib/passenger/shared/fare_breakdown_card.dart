import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../booking/domain/pay_method.dart';
import '../booking/presentation/booking_format.dart';
import '../trips/domain/receipt.dart' show notThereAmount, paymentChannelLabel;

/// "FARE BREAKDOWN": seats times the fare, the service fee, what paying in
/// the app took off, how it was paid, the total. Before paying, [toPayWith]
/// shows the price with that method.
class FareBreakdownCard extends StatelessWidget {
  const FareBreakdownCard({super.key, required this.booking, this.toPayWith});

  final BookingResponse booking;
  final PayMethod? toPayWith;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = booking.passengerCount;
    final fare = double.parse(booking.fareAmount);
    final perSeat = (count == 0 ? fare : fare / count).toStringAsFixed(2);
    final method = toPayWith;
    final discount = switch (method) {
      null => booking.discountAmount,
      CashPay() => '0.00',
      WalletPay() || MomoPay() => booking.digitalDiscount,
    };
    final total = method == null
        ? booking.amountToPay
        : booking.priceWith(method);
    final channel = method == null ? booking.paymentChannel : null;
    Widget line(String label, String amount, {Color? color}) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TroskyTypography.body14Regular.copyWith(
              color: color ?? TroskyColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: TroskySpacing.s8),
        Text(
          amount,
          style: TroskyTypography.body14Bold.copyWith(
            color: color ?? TroskyColors.textPrimary,
          ),
        ),
      ],
    );
    return TroskyDetailsCard(
      label: l10n.bookingFareBreakdown,
      child: Column(
        children: [
          line(
            l10n.bookingFareLine(count, cedis(l10n, perSeat)),
            cedis(l10n, booking.fareAmount),
          ),
          if (pesewas(booking.platformFee) > 0) ...[
            const SizedBox(height: TroskySpacing.s8),
            line(l10n.bookingServiceFee, cedis(l10n, booking.platformFee)),
          ],
          if (pesewas(discount) > 0) ...[
            const SizedBox(height: TroskySpacing.s8),
            line(
              l10n.bookingAppDiscount,
              l10n.bookingAmountOff(cedis(l10n, discount)),
              color: TroskyColors.textGreen,
            ),
          ],
          if (notThereAmount(booking) case final amount?
              when method == null) ...[
            const SizedBox(height: TroskySpacing.s8),
            line(
              l10n.bookingNotThere,
              l10n.bookingAmountOff(cedis(l10n, amount)),
            ),
          ],
          const SizedBox(height: TroskySpacing.s14),
          Divider(height: 1, color: TroskyColors.border),
          const SizedBox(height: TroskySpacing.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: channel == null
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TroskyDetailsLabel(
                            booking.isSettled
                                ? l10n.bookingPaidWith
                                : l10n.payWithLabel,
                            bold: false,
                          ),
                          const SizedBox(height: TroskySpacing.s4),
                          Text(
                            paymentChannelLabel(l10n, channel),
                            style: TroskyTypography.body14SemiBold.copyWith(
                              color: TroskyColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TroskyDetailsLabel(l10n.paymentTotal, bold: false),
                  Text(
                    cedis(l10n, total),
                    style: TroskyTypography.heading26ExtraBold.copyWith(
                      color: TroskyColors.textGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
