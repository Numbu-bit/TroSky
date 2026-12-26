import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trosky_api/trosky_api.dart';

import '../../../app/app_language.dart';
import '../../../l10n/app_localizations.dart';
import '../../booking/domain/pay_method.dart' show amountFrom, pesewas;
import '../../booking/presentation/booking_format.dart';

/// Money changed hands for it: a receipt can be shared.
/// Cash the driver doesn't have (yet) isn't a payment.
bool hasReceipt(BookingResponse booking) => switch (booking.status) {
  _ when booking.cashDue || booking.cashNotPaid => false,
  BookingStatus.confirmed ||
  BookingStatus.completed ||
  BookingStatus.refundPending ||
  BookingStatus.refunded => true,
  _ => false,
};

/// The booking as plain text to send on or keep: only what the backend
/// said, never a sum made up here. It carries no phone numbers and no
/// passenger names. Shared when the
/// numbered PDF (`GET /bookings/{id}/receipt`) can't be had.
String receiptText(
  AppLocalizations l10n,
  BookingResponse booking, {
  PaymentResponse? payment,
}) {
  final trip = booking.trip;
  final from = booking.boardingStopName ?? trip?.originStopName;
  final to = booking.alightingStopName ?? trip?.destinationStopName;
  final when = DateFormat('EEE d MMM y, HH:mm', dateLocale(l10n));
  final paidAt = payment?.completedAt ?? payment?.createdAt;
  return [
    l10n.receiptHeading(booking.bookingReference),
    if (from != null && to != null) '$from → $to',
    if (trip != null) when.format(trip.scheduledDepartureAt.toLocal()),
    if (trip?.vehicleRegistrationNumber case final plate?)
      l10n.receiptVehicle(plate),
    '',
    l10n.receiptFare(booking.passengerCount, cedis(l10n, booking.fareAmount)),
    if ((double.tryParse(booking.platformFee) ?? 0) > 0)
      l10n.receiptFee(cedis(l10n, booking.platformFee)),
    if ((double.tryParse(booking.discountAmount) ?? 0) > 0)
      l10n.receiptDiscount(cedis(l10n, booking.discountAmount)),
    if (notThereAmount(booking) case final amount?)
      l10n.receiptNotThere(cedis(l10n, amount)),
    l10n.receiptTotal(cedis(l10n, booking.amountToPay)),
    if (payment != null && paidAt != null)
      l10n.receiptPaid(
        paymentChannelLabel(l10n, payment.channel),
        when.format(paidAt.toLocal()),
      ),
    if (booking.status == BookingStatus.refunded)
      l10n.bookingRefunded(cedis(l10n, booking.amountToRefund)),
    if (booking.status == BookingStatus.refundPending)
      l10n.bookingRefundRequested(cedis(l10n, booking.amountToRefund)),
    '',
    l10n.receiptFooter,
  ].join('\n');
}

/// What those of a cash booking who missed the vehicle didn't pay (decision
/// 99), null when everyone came.
String? notThereAmount(BookingResponse booking) {
  final off = pesewas(booking.totalAmount) - pesewas(booking.amountToPay);
  return off <= 0 ? null : amountFrom(off);
}

String paymentChannelLabel(AppLocalizations l10n, PaymentChannel channel) =>
    switch (channel) {
      PaymentChannel.mtnMomo => l10n.walletBrandMtnMomo,
      PaymentChannel.telecelCash => l10n.walletBrandTelecelCash,
      PaymentChannel.airteltigoMoney => l10n.walletBrandAirteltigo,
      PaymentChannel.card => l10n.receiptCard,
      PaymentChannel.wallet => l10n.payWallet,
      PaymentChannel.cash => l10n.payCash,
    };

/// What Share hands over for the PDF receipt [pdf]: a file named
/// `receipt-<reference>.pdf`. The name is passed twice, as for a ticket's
/// picture (`ticketShareParams`).
ShareParams receiptShareParams(
  Uint8List pdf,
  String bookingReference,
  String subject,
) {
  final name = 'receipt-$bookingReference.pdf';
  return ShareParams(
    files: [XFile.fromData(pdf, mimeType: 'application/pdf', name: name)],
    fileNameOverrides: [name],
    subject: subject,
  );
}
