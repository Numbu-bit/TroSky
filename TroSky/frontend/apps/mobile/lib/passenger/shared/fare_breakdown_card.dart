import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../booking/presentation/booking_format.dart';

/// "FARE BREAKDOWN": seats times the fare, the service fee, the total.
/// The design's "PAID WITH" isn't shown: the booking doesn't say how it
/// was paid (backend gap G35).
class FareBreakdownCard extends StatelessWidget {
  const FareBreakdownCard({super.key, required this.booking});

  final BookingResponse booking;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = booking.passengerCount;
    final fare = double.parse(booking.fareAmount);
    final perSeat = (count == 0 ? fare : fare / count).toStringAsFixed(2);
    final fee = double.parse(booking.platformFee);
    Widget line(String label, String amount) => Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ),
        Text(
          amount,
          style: TroskyTypography.body14Bold.copyWith(
            color: TroskyColors.textPrimary,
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
          if (fee > 0) ...[
            const SizedBox(height: TroskySpacing.s8),
            line(l10n.bookingServiceFee, cedis(l10n, booking.platformFee)),
          ],
          const SizedBox(height: TroskySpacing.s14),
          Divider(height: 1, color: TroskyColors.border),
          const SizedBox(height: TroskySpacing.s12),
          Align(
            alignment: Alignment.centerRight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TroskyDetailsLabel(l10n.paymentTotal, bold: false),
                Text(
                  cedis(l10n, booking.totalAmount),
                  style: TroskyTypography.heading26ExtraBold.copyWith(
                    color: TroskyColors.textGreen,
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
