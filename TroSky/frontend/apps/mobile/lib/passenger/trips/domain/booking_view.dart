import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../booking/presentation/booking_format.dart';
import '../../search/presentation/trip_view.dart' show clockTime;
import '../../shared/cancel_booking_sheet.dart';

/// What a booking's status shows on Trip History (P-15) and Booking
/// details (P-16): the chip, and what the passenger can do.
enum BookingChip {
  waiting(TroskyTagTone.amber, TroskyTagTone.amber),
  pendingPayment(TroskyTagTone.amber, TroskyTagTone.amber),
  paidUpcoming(TroskyTagTone.green, TroskyTagTone.green),

  /// Not in the design: paid, and the trip is boarding or under way.
  paidUnderWay(TroskyTagTone.green, TroskyTagTone.green),

  /// Not in the design: they missed their vehicle, and wait to be put on
  /// the next one (decision 97).
  nextVehicle(TroskyTagTone.amber, TroskyTagTone.amber),

  /// Not in the design: missed the last vehicle, minutes left to cancel.
  missed(TroskyTagTone.red, TroskyTagTone.red),

  /// Not in the design: booked, and the driver gets the cash on the trip.
  cashUpcoming(TroskyTagTone.amber, TroskyTagTone.amber),
  cashUnderWay(TroskyTagTone.amber, TroskyTagTone.amber),
  completed(TroskyTagTone.gray, TroskyTagTone.green),
  cancelled(TroskyTagTone.red, TroskyTagTone.red),
  expired(TroskyTagTone.gray, TroskyTagTone.gray);

  const BookingChip(this.chip, this.tag);

  /// The chip on Booking details (the design's status variants: Completed
  /// is grey there).
  final TroskyTagTone chip;

  /// On a Trip History row (P13 draws "Completed" green there).
  final TroskyTagTone tag;

  static BookingChip of(
    BookingResponse booking, {
    TripStatus? tripStatus,
  }) => switch (booking.status) {
    BookingStatus.awaitingAcceptance => waiting,
    BookingStatus.pending || BookingStatus.paymentPending => pendingPayment,
    BookingStatus.confirmed when booking.cancelBy != null => missed,
    BookingStatus.confirmed when booking.awaitingNextVehicle =>
      booking.missedRefund == null ? nextVehicle : missed,
    BookingStatus.confirmed => switch (tripStatus ?? booking.trip?.status) {
      TripStatus.boarding || TripStatus.inProgress || TripStatus.paused =>
        booking.cashDue || booking.cashNotPaid ? cashUnderWay : paidUnderWay,
      _ => booking.cashDue || booking.cashNotPaid ? cashUpcoming : paidUpcoming,
    },
    BookingStatus.completed => completed,
    BookingStatus.cancelled ||
    BookingStatus.refundPending ||
    BookingStatus.refunded => cancelled,
    BookingStatus.expired => expired,
  };

  String label(AppLocalizations l10n) => switch (this) {
    waiting => l10n.bookingStatusWaiting,
    pendingPayment => l10n.bookingStatusPendingPayment,
    paidUpcoming => l10n.bookingStatusPaidUpcoming,
    paidUnderWay => l10n.bookingStatusPaidUnderWay,
    nextVehicle => l10n.bookingStatusNextVehicle,
    missed => l10n.bookingStatusMissed,
    cashUpcoming => l10n.bookingStatusCashUpcoming,
    cashUnderWay => l10n.bookingStatusCashUnderWay,
    completed => l10n.bookingStatusCompleted,
    cancelled => l10n.bookingStatusCancelled,
    expired => l10n.bookingStatusExpired,
  };

  /// The price is crossed out: nothing was, or is still, paid for it.
  bool get struck => this == cancelled || this == expired;

  /// "Pay now": opens Payment (P-07) to pay.
  bool get canPay => this == pendingPayment;

  /// "View status": opens Payment (P-07) while the driver decides.
  bool get canViewStatus => this == waiting;

  /// "Cancel booking". While the driver decides, Payment's "Cancel request"
  /// does it, as designed.
  bool get canCancel =>
      this == pendingPayment ||
      this == nextVehicle ||
      this == missed ||
      _booked;

  /// Seats booked on a trip that isn't over, paid or to be paid in cash.
  bool get _booked =>
      this == paidUpcoming ||
      this == paidUnderWay ||
      this == cashUpcoming ||
      this == cashUnderWay;

  /// "Show ticket" (P-10): the booking has at least one issued ticket.
  /// Tickets are issued on confirmation and stay viewable until
  /// completion; cancelled / expired / pending don't carry one.
  bool get canShowTicket => _booked || this == completed;
}

/// What a cash booking still asks of the passenger, for Booking details and
/// the ticket; null when nothing.
String? cashLine(AppLocalizations l10n, BookingResponse booking) {
  if (booking.cashNotPaid) return l10n.bookingCashNotPaid;
  return booking.cashDue && booking.status == BookingStatus.confirmed
      ? l10n.bookingCashDue(cedis(l10n, booking.amountToPay))
      : null;
}

/// The refund line on Booking details, if the booking has one.
String? refundLine(AppLocalizations l10n, BookingResponse booking) =>
    switch (booking.status) {
      BookingStatus.refundPending => l10n.bookingRefundRequested(
        cedis(l10n, booking.amountToRefund),
      ),
      BookingStatus.refunded => l10n.bookingRefunded(
        cedis(l10n, booking.amountToRefund),
      ),
      _ => null,
    };

/// What became of a booking whose vehicle came while nobody was there
/// (decision 97): the vehicle they ride on now, waiting for one, the time
/// left to cancel after the last move and what comes back, or the end of the
/// ticket. Null for every other booking.
String? missedVehicleLine(
  AppLocalizations l10n,
  BookingResponse booking, {
  String? plate,
}) {
  if (booking.noShowCount == 0) return null;
  return switch (booking.status) {
    BookingStatus.confirmed when booking.cancelBy != null =>
      booking.missedRefund == null
          ? l10n.bookingMissedLastCash(clockTime(booking.cancelBy!))
          : l10n.bookingMissedLast(
              clockTime(booking.cancelBy!),
              cedis(l10n, booking.missedRefund!),
              cedis(l10n, booking.amountToPay),
            ),
    // Asked to cancel before the last miss: the team is deciding.
    BookingStatus.confirmed
        when booking.awaitingNextVehicle && booking.missedRefund != null =>
      l10n.bookingMissedDeciding(
        cedis(l10n, booking.missedRefund!),
        cedis(l10n, booking.amountToPay),
      ),
    BookingStatus.confirmed when booking.awaitingNextVehicle =>
      booking.cashDue
          ? l10n.bookingMissedWaitingCash
          : l10n.bookingMissedWaiting,
    BookingStatus.confirmed => switch (plate ??
        booking.trip?.vehicleRegistrationNumber) {
      final plate? when plate.isNotEmpty => l10n.bookingMissedMovedTo(plate),
      _ => l10n.bookingMissedMoved,
    },
    BookingStatus.cancelled =>
      booking.paymentChannel == PaymentChannel.cash && !booking.isSettled
          ? l10n.bookingMissedEndedCash
          : l10n.bookingMissedEnded,
    BookingStatus.refundPending || BookingStatus.refunded
        when booking.missedRefund != null =>
      l10n.bookingMissedPartBack,
    _ => null,
  };
}

/// One-line summary on Booking details for a cancelled or expired
/// booking (G37). Degrades gracefully when the backend hasn't returned
/// `cancelled_by` / `cancel_reason` yet: the left half ("Cancelled by
/// you") shows alone, no placeholder dot, no "unknown". Returns null
/// for statuses where there's nothing to say.
String? cancellationLine(AppLocalizations l10n, BookingResponse booking) {
  if (booking.status == BookingStatus.expired) return l10n.bookingExpiredLine;
  // It ended by itself after a missed vehicle: [missedVehicleLine] says so.
  if (booking.noShowCount > 0 && booking.cancelledBy != CancelledBy.user) {
    return null;
  }
  final by = booking.cancelledBy ?? cancelledByFromStatus(booking.status);
  if (by == null) return null;
  final left = switch (by) {
    CancelledBy.user => l10n.bookingCancelledByYou,
    CancelledBy.trosky => l10n.bookingCancelledByTroSky,
    // `system` for a non-expired booking is unlikely; fall through to
    // the TroSky wording rather than invent a new label.
    CancelledBy.system => l10n.bookingCancelledByTroSky,
  };
  final reason = booking.cancelReason;
  if (reason == null) return left;
  return l10n.bookingCancelledLine(left, cancelReasonLabel(l10n, reason));
}
