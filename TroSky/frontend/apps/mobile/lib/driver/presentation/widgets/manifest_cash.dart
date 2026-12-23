import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';
import 'driver_widgets.dart';

/// The cash of [people]'s bookings nobody has answered for, in pesewas. The
/// amount is a booking's, so each booking counts once.
int cashDuePesewas(
  List<ManifestEntryResponse> people,
  int? Function(String amount) toPesewas,
) {
  final due = {
    for (final p in people)
      if (p.cashStatus == CashStatus.due && p.cashAmount != null)
        p.bookingId: toPesewas(p.cashAmount!) ?? 0,
  };
  return due.values.fold(0, (sum, amount) => sum + amount);
}

/// A booking's cash on the manifest (D3): what to collect, "Received" and
/// "Not paid", then the answer, which can be changed until the trip ends.
class ManifestCash extends StatelessWidget {
  const ManifestCash({
    super.key,
    required this.passenger,
    required this.seats,
    required this.canAnswer,
    required this.busy,
    required this.onAnswer,
  });

  /// Any passenger of the booking.
  final ManifestEntryResponse passenger;

  /// How many of the booking's seats are on the manifest.
  final int seats;

  /// From boarding until the trip ends.
  final bool canAnswer;
  final bool busy;
  final void Function({required bool received}) onAnswer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final amount = cedis(passenger.cashAmount ?? '0');
    final status = passenger.cashStatus ?? CashStatus.due;
    final (text, fill, ink) = switch (status) {
      CashStatus.due => (
        l10n.driverCashCollect(amount, seats),
        TroskyColors.amberA10,
        TroskyColors.textAmber,
      ),
      CashStatus.received => (
        l10n.driverCashReceivedAmount(amount),
        TroskyColors.greenA10,
        TroskyColors.textGreenOnTint,
      ),
      CashStatus.notReceived => (
        l10n.driverCashNotPaidAmount(amount),
        TroskyColors.redA10,
        TroskyColors.textRedOnTint,
      ),
    };
    Widget answer(String label, {required bool received}) => TextButton(
      onPressed: busy ? null : () => onAnswer(received: received),
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: received
            ? TroskyColors.textGreenOnTint
            : TroskyColors.textRedOnTint,
      ),
      child: Text(
        label,
        semanticsLabel: l10n.driverCashAnswerNamed(
          label,
          amount,
          passenger.passengerFullName,
        ),
      ),
    );
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: TroskySpacing.s9),
      padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s12),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(TroskyRadii.r12),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s10),
            child: Semantics(
              liveRegion: true,
              child: Text(
                text,
                style: TroskyTypography.body12SemiBold.copyWith(color: ink),
              ),
            ),
          ),
          if (busy)
            const SizedBox.square(
              dimension: 48,
              child: Center(
                child: SizedBox.square(
                  dimension: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else if (canAnswer)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (status != CashStatus.received)
                  answer(l10n.driverCashReceived, received: true),
                if (status != CashStatus.notReceived)
                  answer(l10n.driverCashNotPaid, received: false),
              ],
            ),
        ],
      ),
    );
  }
}
