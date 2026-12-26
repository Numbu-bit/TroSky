import 'dart:async';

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

import '../../../app/app_language.dart';
import '../../../app/app_providers.dart';
import '../../../app/feature_flag_providers.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/presentation/widgets/profile_menu.dart';
import '../../boarding/application/boarding_providers.dart';
import '../../booking/domain/payment_args.dart';
import '../../booking/presentation/booking_format.dart';
import '../../safety/domain/safety_args.dart';
import '../../safety/domain/trip_help.dart';
import '../../search/presentation/trip_view.dart';
import '../../search/search_prefill.dart';
import '../../seats/application/seat_providers.dart';
import '../application/ticket_providers.dart';
import '../application/trips_providers.dart';
import '../domain/booking_view.dart';
import '../domain/receipt.dart';
import '../../shared/cancel_booking_sheet.dart';
import '../../shared/fare_breakdown_card.dart';
import '../domain/ticket_args.dart';
import '../domain/trip_details_args.dart';

/// Booking details (P-16): the trip, vehicle and driver, seats and fare,
/// with the status chip in the header and the actions its status allows.
/// Under the fare: get help, share the receipt, book again (decision 61).
///
/// [initial] is the booking as Trip History had it, shown until the
/// details arrive.
class BookingDetailsScreen extends ConsumerStatefulWidget {
  const BookingDetailsScreen({
    super.key,
    required this.bookingId,
    this.initial,
  });

  final String bookingId;
  final BookingResponse? initial;

  @override
  ConsumerState<BookingDetailsScreen> createState() =>
      _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends ConsumerState<BookingDetailsScreen> {
  /// The answer to a cancel: the screen then says how it went.
  CancelOutcome? _outcome;

  /// Reads the booking again once TroSky has cancelled it for them.
  Timer? _cancelled;
  DateTime? _cancelBy;

  /// The server looks every 30 seconds, and may be late: about ten minutes.
  static const _every = Duration(seconds: 30);
  static const _mostReads = 20;

  void _watch(DateTime? cancelBy) {
    if (cancelBy == _cancelBy) return;
    _cancelBy = cancelBy;
    _cancelled?.cancel();
    if (cancelBy == null) return;
    final left = cancelBy.difference(ref.read(clockProvider)());
    _readAfter((left.isNegative ? Duration.zero : left) + _every, _mostReads);
  }

  void _readAfter(Duration wait, int reads) {
    _cancelled = Timer(wait, () {
      refreshBookings(ref, widget.bookingId);
      if (reads > 1) _readAfter(_every, reads - 1);
    });
  }

  @override
  void dispose() {
    _cancelled?.cancel();
    super.dispose();
  }

  BookingDetailsProvider get _details =>
      bookingDetailsProvider(widget.bookingId);

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _copy(String reference) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: reference));
    if (mounted) _say(l10n.bookingReferenceCopied);
  }

  /// Payment (P-07) for this booking: to pay, or to follow the driver's
  /// answer. Back from it comes here, read again.
  Future<void> _payment(BookingResponse booking) async {
    await context.pushNamed(
      AppRoute.payment.name,
      extra: PaymentArgs(booking: booking, restored: true),
    );
    if (mounted) refreshBookings(ref, booking.id);
  }

  /// Ticket (P-10): the boarding pass, one QR per booked seat.
  void _showTicket(BookingResponse booking) {
    context.pushNamed(
      AppRoute.ticket.name,
      pathParameters: {'bookingId': booking.id},
      extra: TicketArgs(booking: booking),
    );
  }

  /// "Scan to board": paid, boarding open (under way, or within the
  /// backend's `BOARDING_OPENS_MINUTES` of departure), tickets not used.
  bool _boardingOpen(BookingResponse booking, BookingChip chip) {
    final departs = booking.trip?.scheduledDepartureAt;
    final open = switch (chip) {
      BookingChip.paidUnderWay || BookingChip.cashUnderWay => true,
      BookingChip.paidUpcoming || BookingChip.cashUpcoming =>
        departs != null &&
            !ref
                .watch(clockProvider)()
                .isBefore(departs.subtract(boardingOpensBefore)),
      _ => false,
    };
    if (!open) return false;
    final tickets = ref
        .watch(bookingTicketsProvider(booking.id))
        .value
        ?.tickets;
    return tickets == null ||
        tickets.isEmpty ||
        tickets.any((t) => t.status == TicketStatus.issued);
  }

  void _scanToBoard(BookingResponse booking) {
    context.pushNamed(
      AppRoute.boardScan.name,
      pathParameters: {'bookingId': booking.id},
      extra: booking,
    );
  }

  void _help(BookingDetails details) => context.pushNamed(
    AppRoute.tripHelp.name,
    pathParameters: {'bookingId': details.booking.id},
    extra: TripHelpArgs(booking: details.booking),
  );

  /// The receipt is being fetched: a second tap waits for the first.
  bool _sharingReceipt = false;

  /// The PDF receipt, or the text one when it can't be had.
  Future<void> _shareReceipt(BookingResponse booking) async {
    final l10n = AppLocalizations.of(context);
    // How it was paid, when that can be read; the rest is on the booking.
    if (_sharingReceipt) return;
    setState(() => _sharingReceipt = true);
    try {
      final (pdf, payment) = await (
        ref.read(bookingRepositoryProvider).receipt(booking.id),
        ref.read(bookingPaymentProvider(booking.id).future),
      ).wait;
      if (!mounted) return;
      final bytes = pdf.valueOrNull;
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('receipt_shared', {
              'format': bytes == null ? 'text' : 'pdf',
            }),
          );
      final subject = l10n.receiptHeading(booking.bookingReference);
      await SharePlus.instance.share(
        bytes == null
            // Offline, or the server couldn't make it: the same facts as text.
            ? ShareParams(
                text: receiptText(l10n, booking, payment: payment),
                subject: subject,
              )
            : receiptShareParams(bytes, booking.bookingReference, subject),
      );
    } finally {
      if (mounted) setState(() => _sharingReceipt = false);
    }
  }

  void _bookAgain(SearchPrefill journey) {
    ref.read(telemetryProvider).emit(TelemetryEvent('book_again_tapped'));
    context.pushNamed(AppRoute.search.name, extra: journey);
  }

  /// Back from rating, the booking is read again: no second "Rate".
  Future<void> _rate(BookingResponse booking) async {
    await context.pushNamed(
      AppRoute.rate.name,
      pathParameters: {'bookingId': booking.id},
      extra: RateArgs(booking: booking, from: 'booking_details'),
    );
    if (mounted) ref.invalidate(bookingRatedProvider(booking.id));
  }

  /// Help, the receipt and the same journey again, as the status allows.
  Widget? _more(AppLocalizations l10n, BookingDetails shown, BookingChip chip) {
    final booking = shown.booking;
    final again = _journeyAgain(booking, chip);
    final rows = [
      if (again != null)
        ProfileMenuRow(
          icon: Icons.replay,
          title: l10n.bookingBookAgain,
          onTap: () => _bookAgain(again),
        ),
      if (hasReceipt(booking))
        ProfileMenuRow(
          icon: Icons.receipt_long_outlined,
          title: l10n.bookingShareReceipt,
          onTap: () => _shareReceipt(booking),
        ),
      if (ref.watch(reportEnabledProvider))
        ProfileMenuRow(
          icon: Icons.help_outline,
          title: l10n.tripHelpTitle,
          onTap: () => _help(shown),
        ),
    ];
    return rows.isEmpty
        ? null
        : ProfileMenuSection(title: l10n.bookingMoreTitle, rows: rows);
  }

  Future<void> _cancel(BookingDetails details) async {
    final outcome = await showCancelBookingSheet(
      context,
      booking: details.booking,
      tripStatus: details.trip?.status,
    );
    if (outcome == null || !mounted) return;
    _cancelled?.cancel(); // answered: nothing left to wait for
    refreshBookings(ref, details.booking.id);
    setState(() => _outcome = outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (_outcome case final outcome?) {
      return _Cancelled(outcome: outcome, onDone: () => context.pop());
    }
    final details = ref.watch(_details);
    final shown =
        details.value ??
        (widget.initial == null
            ? null
            : BookingDetails(booking: widget.initial!));
    final booking = shown?.booking;
    _watch(booking?.cancelBy);
    final chip = booking == null
        ? null
        : BookingChip.of(booking, tripStatus: shown?.trip?.status);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          children: [
            TroskyPageHeader(
              title: l10n.bookingDetailsTitle,
              subtitle: booking?.bookingReference ?? '',
              backLabel: l10n.backLabel,
              onBack: () => context.pop(),
              subtitleTrailing: booking == null
                  ? null
                  : Semantics(
                      button: true,
                      label: l10n.bookingCopyReference,
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => _copy(booking.bookingReference),
                        radius: 24,
                        child: Padding(
                          padding: const EdgeInsets.all(TroskySpacing.s8),
                          child: TroskyIcons.copy(color: TroskyColors.whiteA55),
                        ),
                      ),
                    ),
              trailing: chip == null
                  ? null
                  : TroskyStatusChip(label: chip.label(l10n), tone: chip.chip),
            ),
            Expanded(child: _body(l10n, details, shown, chip)),
            if (shown != null && chip != null) _actions(l10n, shown, chip),
          ],
        ),
      ),
    );
  }

  Widget _body(
    AppLocalizations l10n,
    AsyncValue<BookingDetails> details,
    BookingDetails? shown,
    BookingChip? chip,
  ) {
    const padding = EdgeInsets.fromLTRB(
      TroskySpacing.s18,
      TroskySpacing.s16,
      TroskySpacing.s18,
      TroskySpacing.s24,
    );
    if (shown == null || chip == null) {
      if (details.hasError) {
        final error = details.error;
        return ListView(
          padding: padding,
          children: [
            const SizedBox(height: TroskySpacing.s32),
            Text(
              error is AppFailure
                  ? failureMessage(context, error)
                  : l10n.bookingLoadError,
              textAlign: TextAlign.center,
              style: TroskyTypography.heading15Bold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s16),
            TroskyButton(
              label: l10n.offlineRetry,
              variant: TroskyButtonVariant.outline,
              onPressed: () => ref.invalidate(_details),
            ),
          ],
        );
      }
      return ListView(
        padding: padding,
        children: const [
          TroskySkeleton(
            width: double.infinity,
            height: 150,
            radius: TroskyRadii.r20,
          ),
          SizedBox(height: TroskySpacing.s14),
          TroskySkeleton(
            width: double.infinity,
            height: 170,
            radius: TroskyRadii.r20,
          ),
        ],
      );
    }
    final booking = shown.booking;
    final trip = shown.trip;
    final summary = booking.trip;
    final departs = trip?.scheduledDepartureAt ?? summary?.scheduledDepartureAt;
    final arrives = trip?.scheduledArrivalAt;
    final seats = seatNumbersFrom(
      booking,
      ref.watch(tripSeatsProvider(booking.tripId)).value,
    );
    final refund = refundLine(l10n, booking);
    return RefreshIndicator(
      color: TroskyColors.green,
      onRefresh: () =>
          ref.refresh(_details.future).then((_) {}, onError: (Object _) {}),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: padding,
        children: [
          TroskyJourneyCard(
            day: departs == null
                ? ''
                : DateFormat(
                    'EEE d MMM',
                    dateLocale(l10n),
                  ).format(departs.toLocal()),
            duration: departs == null || arrives == null
                ? null
                : l10n.bookingAboutMinutes(
                    arrives.difference(departs).inMinutes,
                  ),
            from: booking.boardingStopName ?? summary?.originStopName ?? '',
            fromTime: departs == null ? '' : clockTime(departs),
            to: booking.alightingStopName ?? summary?.destinationStopName ?? '',
            toTime: arrives == null
                ? null
                : l10n.bookingArrival(clockTime(arrives)),
          ),
          if (missedVehicleLine(
                l10n,
                booking,
                plate: trip?.vehicle?.registrationNumber,
              )
              case final line?) ...[
            const SizedBox(height: TroskySpacing.s14),
            _MissedNote(text: line),
          ],
          if (cancellationLine(l10n, booking) case final line?) ...[
            const SizedBox(height: TroskySpacing.s8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  line,
                  style: TroskyTypography.body13Medium.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: TroskySpacing.s14),
          _VehicleCard(
            booking: booking,
            trip: trip,
            seats: seats == null ? '…' : seatList(l10n, seats),
          ),
          const SizedBox(height: TroskySpacing.s14),
          if (cashLine(l10n, booking) case final line?) ...[
            TroskyStatusBanner(text: line, tone: TroskyStatusTone.info),
            const SizedBox(height: TroskySpacing.s14),
          ],
          FareBreakdownCard(booking: booking),
          if (refund != null) ...[
            const SizedBox(height: TroskySpacing.s14),
            TroskyRefundNote(text: refund),
          ],
          if (_more(l10n, shown, chip) case final more?) ...[
            const SizedBox(height: TroskySpacing.s14),
            more,
          ],
          if (tripDetailsEnabled) ...[
            const SizedBox(height: TroskySpacing.s12),
            TroskyTextLink(
              prompt: '',
              action: l10n.bookingViewTripDetails,
              onPressed: () => _openTripDetails(booking),
            ),
          ],
        ],
      ),
    );
  }

  /// Opens P-04 (Trip details) with the booking we already have. Gated
  /// by `TRIP_DETAILS_ENABLED`.
  void _openTripDetails(BookingResponse booking) {
    context.pushNamed(
      AppRoute.tripDetails.name,
      pathParameters: {'bookingId': booking.id},
      extra: TripDetailsArgs(booking: booking, source: TripDetailsSource.trips),
    );
  }

  /// The status's actions at the bottom, as the design's variants.
  Widget _actions(
    AppLocalizations l10n,
    BookingDetails shown,
    BookingChip chip,
  ) {
    final booking = shown.booking;
    final showTicket = ticketQrEnabled && chip.canShowTicket;
    final canBoard =
        ref.watch(boardByScanEnabledProvider) && _boardingOpen(booking, chip);
    final canRate =
        chip == BookingChip.completed &&
        ref.watch(rateEnabledProvider) &&
        ref.watch(bookingRatedProvider(booking.id)).value == false;
    final main = canRate
        ? l10n.trackTripRate
        : chip.canPay
        ? l10n.bookingPayNow
        : chip.canViewStatus
        ? l10n.bookingViewStatus
        : showTicket
        ? l10n.bookingShowTicket
        : null;
    if (main == null && !chip.canCancel && !canBoard) {
      return const SizedBox.shrink();
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        border: Border(top: BorderSide(color: TroskyColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s18,
            TroskySpacing.s12,
            TroskySpacing.s18,
            TroskySpacing.s8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (canBoard) ...[
                TroskyButton(
                  label: l10n.bookingScanToBoard,
                  variant: main == null
                      ? TroskyButtonVariant.primary
                      : TroskyButtonVariant.outline,
                  onPressed: () => _scanToBoard(booking),
                ),
                if (main != null) const SizedBox(height: TroskySpacing.s10),
              ],
              if (main != null)
                TroskyButton(
                  label: main,
                  variant: TroskyButtonVariant.primary,
                  onPressed: () => canRate
                      ? _rate(booking)
                      : showTicket && !chip.canPay && !chip.canViewStatus
                      ? _showTicket(booking)
                      : _payment(booking),
                ),
              if (chip.canCancel)
                TroskyTextLink(
                  prompt: '',
                  action: l10n.cancelConfirm,
                  actionColor: TroskyColors.textRed,
                  actionStyle: TroskyTypography.body13Bold,
                  onPressed: () => _cancel(shown),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The same journey, for a booking that is behind: null while it is still
/// ahead, or without both stops.
SearchPrefill? _journeyAgain(BookingResponse booking, BookingChip chip) {
  final over = switch (chip) {
    BookingChip.completed ||
    BookingChip.cancelled ||
    BookingChip.expired => true,
    _ => false,
  };
  final from = booking.originStopId;
  final to = booking.destinationStopId;
  final fromName = booking.boardingStopName;
  final toName = booking.alightingStopName;
  if (!over ||
      from == null ||
      to == null ||
      fromName == null ||
      toName == null) {
    return null;
  }
  return SearchPrefill(
    originStopId: from,
    originStopName: fromName,
    destinationStopId: to,
    destinationStopName: toName,
  );
}

/// Which vehicle they ride on after missing theirs (decision 97).
class _MissedNote extends StatelessWidget {
  const _MissedNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s16,
        vertical: TroskySpacing.s14,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.amberA10,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
      ),
      child: Text(
        text,
        style: TroskyTypography.body13Medium.copyWith(
          color: TroskyColors.textPrimary,
        ),
      ),
    ),
  );
}

/// "VEHICLE & DRIVER", then the seats and how many passengers.
class _VehicleCard extends StatelessWidget {
  const _VehicleCard({
    required this.booking,
    required this.trip,
    required this.seats,
  });

  final BookingResponse booking;
  final TripDetailResponse? trip;
  final String seats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final vehicle = trip?.vehicle;
    final driver = trip?.driver;
    final plate =
        vehicle?.registrationNumber ??
        booking.trip?.vehicleRegistrationNumber ??
        '';
    final rating = driver?.averageRating?.toStringAsFixed(1);
    return TroskyDetailsCard(
      label: l10n.bookingVehicleDriver,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: TroskyColors.greenA10,
                  borderRadius: BorderRadius.circular(TroskyRadii.r12),
                ),
                alignment: Alignment.center,
                child: TroskyIcons.vehicle(color: TroskyColors.green),
              ),
              const SizedBox(width: TroskySpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plate,
                      style: TroskyTypography.heading15Bold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    if (vehicle?.makeModel case final model?)
                      Text(
                        model,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
              if (driver?.fullName case final name?)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      name,
                      style: TroskyTypography.heading14Bold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                    if (rating != null)
                      Semantics(
                        label: l10n.bookingDriverRated(rating),
                        excludeSemantics: true,
                        child: Text(
                          '★ $rating',
                          style: TroskyTypography.body12SemiBold.copyWith(
                            color: TroskyColors.textGold,
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s14),
          Divider(height: 1, color: TroskyColors.border),
          const SizedBox(height: TroskySpacing.s14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TroskyDetailsLabel(l10n.bookingSeats, bold: false),
                    const SizedBox(height: TroskySpacing.s2),
                    Text(
                      seats,
                      style: TroskyTypography.heading15Bold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              TroskyChip(
                label: l10n.bookingPassengers(booking.passengerCount),
                color: TroskyChipColor.blue,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// After a cancel (P-16's "Booking cancelled"), or when it waits for
/// TroSky because the trip had started (not in the design).
class _Cancelled extends StatelessWidget {
  const _Cancelled({required this.outcome, required this.onDone});

  final CancelOutcome outcome;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final requested = outcome.requested;
    final refund = refundLine(l10n, outcome.booking);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TroskySpacing.s20,
              0,
              TroskySpacing.s20,
              TroskySpacing.s16,
            ),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          TroskyStatusTile(
                            color: requested
                                ? TroskyColors.amberA15
                                : TroskyColors.greenA10,
                            icon: requested
                                ? TroskyIcons.clock(
                                    color: TroskyColors.textGold,
                                    size: 36,
                                  )
                                : TroskyIcons.checkCircle(
                                    color: TroskyColors.green,
                                  ),
                          ),
                          const SizedBox(height: TroskySpacing.s20),
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              requested
                                  ? l10n.cancelRequestedTitle
                                  : l10n.cancelledTitle,
                              textAlign: TextAlign.center,
                              style: TroskyTypography.heading24ExtraBold
                                  .copyWith(color: TroskyColors.textPrimary),
                            ),
                          ),
                          const SizedBox(height: TroskySpacing.s8),
                          Text(
                            requested
                                ? l10n.cancelRequestedBody
                                : l10n.cancelledBody,
                            textAlign: TextAlign.center,
                            style: TroskyTypography.body14Regular.copyWith(
                              color: TroskyColors.textSecondary,
                            ),
                          ),
                          if (refund != null) ...[
                            const SizedBox(height: TroskySpacing.s20),
                            TroskyRefundNote(text: refund, prominent: true),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                TroskyButton(
                  label: l10n.cancelledBackToTrips,
                  variant: TroskyButtonVariant.primary,
                  onPressed: onDone,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
