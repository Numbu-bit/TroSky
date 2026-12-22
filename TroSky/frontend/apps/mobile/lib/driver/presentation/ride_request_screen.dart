import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/app_providers.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/booking_requests.dart';
import '../application/driver_providers.dart';
import 'widgets/decline_sheet.dart';
import 'widgets/driver_map_panel.dart';
import 'widgets/driver_widgets.dart';

/// Incoming request (Figma D2, D-13): a passenger asked for seats on one
/// of the driver's trips. The countdown is the time left before the
/// backend offers the booking to another vehicle. Accept asks the
/// passenger to pay; Decline asks why, then passes the booking on.
///
/// Shows the most urgent request; once it is answered, the next one.
class RideRequestScreen extends ConsumerStatefulWidget {
  const RideRequestScreen({super.key});

  @override
  ConsumerState<RideRequestScreen> createState() => _RideRequestScreenState();
}

class _RideRequestScreenState extends ConsumerState<RideRequestScreen> {
  Timer? _tick;

  /// The booking being answered, while its request runs.
  String? _answering;

  @override
  void initState() {
    super.initState();
    RequestScreenTracker.opened();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_request_opened'));
    // The countdown redraws once a second; the list itself is polled by
    // the provider.
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    RequestScreenTracker.closed();
    _tick?.cancel();
    super.dispose();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _accept(BookingRequestResponse request) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _answering = request.bookingId);
    final result = await ref
        .read(driverTripRepositoryProvider)
        .acceptBooking(request.tripId, request.bookingId);
    if (!mounted) return;
    setState(() => _answering = null);
    _afterAnswer(request, result.failureOrNull, accepted: true);
    if (result.failureOrNull == null) _say(l10n.driverRequestAccepted);
  }

  Future<void> _decline(BookingRequestResponse request) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showDeclineSheet(
      context,
      title: l10n.driverDeclineRequestTitle,
    );
    if (reason == null || !mounted) return;
    setState(() => _answering = request.bookingId);
    final result = await ref
        .read(driverTripRepositoryProvider)
        .declineBooking(
          request.tripId,
          request.bookingId,
          DeclineRequest(reason: reason),
        );
    if (!mounted) return;
    setState(() => _answering = null);
    _afterAnswer(request, result.failureOrNull, accepted: false);
    if (result.failureOrNull == null) _say(l10n.driverRequestDeclined);
  }

  void _afterAnswer(
    BookingRequestResponse request,
    AppFailure? failure, {
    required bool accepted,
  }) {
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_request_answered', {
            'accepted': accepted,
            'ok': failure == null,
            if (failure != null) 'reason': failure.code,
          }),
        );
    if (failure == null) {
      ref.read(bookingRequestsProvider.notifier).answered(request.bookingId);
      ref.invalidate(driverTodayTripsProvider);
      return;
    }
    if (failure.code == 'BOOKING_NOT_AWAITING_ACCEPTANCE' ||
        failure is NotFoundFailure) {
      // Answered elsewhere, the time ran out, or it moved to another
      // vehicle (the backend then no longer finds it on this trip): it's
      // gone either way.
      ref.read(bookingRequestsProvider.notifier).answered(request.bookingId);
      _say(AppLocalizations.of(context).driverRequestGone);
      return;
    }
    _say(driverFailureMessage(context, failure));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final requests = ref.watch(bookingRequestsProvider);
    final now = ref.read(clockProvider)();
    final open = requests.value?.where((p) => p.secondsLeft(now) > 0).toList();
    final current = open?.firstOrNull;
    final trip = current == null
        ? null
        : ref
              .watch(driverTodayTripsProvider)
              .value
              ?.valueOrNull
              ?.items
              .where((t) => t.tripId == current.request.tripId)
              .firstOrNull;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(seconds: current?.secondsLeft(now)),
            const DriverOfflineBanner(),
            Expanded(
              child: switch ((requests, current)) {
                (AsyncValue(isLoading: true, hasValue: false), _) => ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: const [DriverCard(child: DriverCardLoading())],
                ),
                (AsyncError(:final error), null) => ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    DriverCard(
                      child: DriverCardError(
                        failure: error is AppFailure ? error : null,
                        onRetry: () => ref
                            .read(bookingRequestsProvider.notifier)
                            .refresh(),
                      ),
                    ),
                  ],
                ),
                (_, null) => _NoRequests(onBack: () => context.pop()),
                (_, final PendingRequest pending) => _RequestBody(
                  pending: pending,
                  trip: trip,
                  waiting: open!.length - 1,
                  busy: _answering != null,
                  answering: _answering == pending.request.bookingId,
                  onAccept: () => _accept(pending.request),
                  onDecline: () => _decline(pending.request),
                  l10n: l10n,
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Navy header: back, "Incoming Request", and the countdown disc (amber,
/// red in the last 10 seconds).
class _Header extends StatelessWidget {
  const _Header({required this.seconds});

  final int? seconds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final seconds = this.seconds;
    return Container(
      color: TroskyColors.navy,
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s4,
        MediaQuery.paddingOf(context).top + TroskySpacing.s4,
        TroskySpacing.s18,
        TroskySpacing.s14,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
            icon: TroskyIcons.back(color: TroskyColors.white),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                l10n.driverIncomingRequest,
                style: TroskyTypography.heading18Bold.copyWith(
                  color: TroskyColors.white,
                ),
              ),
            ),
          ),
          if (seconds != null)
            Semantics(
              label: l10n.driverRequestSecondsLeft(seconds),
              liveRegion: seconds <= 10,
              excludeSemantics: true,
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: seconds > 10 ? TroskyColors.amber : TroskyColors.red,
                  boxShadow: TroskyShadows.incomingRequestHeader,
                ),
                child: Center(
                  child: Text(
                    '$seconds',
                    style: TroskyTypography.heading20ExtraBold.copyWith(
                      color: TroskyColors.onAmber,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RequestBody extends StatelessWidget {
  const _RequestBody({
    required this.pending,
    required this.trip,
    required this.waiting,
    required this.busy,
    required this.answering,
    required this.onAccept,
    required this.onDecline,
    required this.l10n,
  });

  final PendingRequest pending;
  final DriverTripSummary? trip;

  /// Other requests behind this one.
  final int waiting;
  final bool busy;
  final bool answering;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final r = pending.request;
    final from =
        r.originStopName ?? trip?.originStopName ?? l10n.driverRouteStart;
    final to =
        r.destinationStopName ??
        trip?.destinationStopName ??
        l10n.driverRouteEnd;
    final details = [
      l10n.driverDepartsAt(clockTime(context, r.tripDepartureAt)),
      if (r.distanceKm case final km?) l10n.driverDistanceKm(km),
      if (r.durationMinutes case final minutes?)
        l10n.driverDurationMin(minutes),
    ].join(' · ');
    return Column(
      children: [
        Expanded(
          child: DriverMapPanel(
            // The usual request shows whole without dragging.
            minRestHeight: 320,
            child: Padding(
              padding: const EdgeInsets.all(TroskySpacing.s14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DriverCard(
                    shadow: TroskyShadows.incomingRequestCard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s18,
                      vertical: TroskySpacing.s16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.only(
                            bottom: TroskySpacing.s14,
                          ),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: TroskyColors.border),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _Label(l10n.driverRoute),
                                    Text(
                                      l10n.driverRouteArrow(from, to),
                                      style: TroskyTypography.heading18ExtraBold
                                          .copyWith(
                                            color: TroskyColors.textPrimary,
                                          ),
                                    ),
                                    const SizedBox(height: TroskySpacing.s2),
                                    Text(
                                      details,
                                      style: TroskyTypography.body12Regular
                                          .copyWith(
                                            color: TroskyColors.textSecondary,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: TroskySpacing.s10),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  _Label(l10n.driverEstimatedEarning),
                                  Text(
                                    cedis(r.driverEarning),
                                    style: TroskyTypography.heading24ExtraBold
                                        .copyWith(
                                          color: TroskyColors.textGreen,
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                r.passengerName == null
                                    ? l10n.driverRequestSeats(r.passengerCount)
                                    : l10n.driverRequestSeatsFor(
                                        r.passengerCount,
                                        r.passengerName!,
                                      ),
                                style: TroskyTypography.heading13SemiBold
                                    .copyWith(color: TroskyColors.textPrimary),
                              ),
                            ),
                            if (trip case final trip?)
                              TroskyChip(
                                label: l10n.driverSeatsOf(
                                  trip.seatsBooked,
                                  trip.seatsTotal,
                                ),
                                color: TroskyChipColor.green,
                              ),
                          ],
                        ),
                        if (r.seatNumbers.isNotEmpty) ...[
                          const SizedBox(height: TroskySpacing.s8),
                          Wrap(
                            spacing: TroskySpacing.s6,
                            runSpacing: TroskySpacing.s6,
                            children: [
                              for (final seat in r.seatNumbers)
                                TroskyChip(
                                  label: l10n.driverSeatLabel(seat),
                                  color: TroskyChipColor.amber,
                                ),
                            ],
                          ),
                        ],
                        if (r.attempt > 1) ...[
                          const SizedBox(height: TroskySpacing.s10),
                          Text(
                            l10n.driverRequestMoved,
                            style: TroskyTypography.body12Regular.copyWith(
                              color: TroskyColors.textLink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (waiting > 0) ...[
                    const SizedBox(height: TroskySpacing.s12),
                    Text(
                      l10n.driverMoreRequests(waiting),
                      textAlign: TextAlign.center,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        // Under the panel, however long the request: the seconds count down.
        Padding(
          padding: EdgeInsets.fromLTRB(
            TroskySpacing.s14,
            TroskySpacing.s12,
            TroskySpacing.s14,
            TroskySpacing.s14 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Row(
            children: [
              Expanded(
                child: _AnswerButton(
                  label: l10n.driverDecline,
                  filled: false,
                  busy: false,
                  onPressed: busy ? null : onDecline,
                ),
              ),
              const SizedBox(width: TroskySpacing.s10),
              Expanded(
                flex: 2,
                child: _AnswerButton(
                  label: l10n.driverAcceptRequest,
                  filled: true,
                  busy: answering,
                  onPressed: busy ? null : onAccept,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: TroskySpacing.s2),
    child: Text(
      text,
      style: TroskyTypography.body12Regular.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

/// D2's buttons: Decline (red tint, red border) and Accept (green with
/// its glow), 52 high, fully rounded.
class _AnswerButton extends StatelessWidget {
  const _AnswerButton({
    required this.label,
    required this.filled,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool filled;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: onPressed != null,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: filled ? TroskyColors.buttonGreen : TroskyColors.redA08,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TroskyRadii.r26),
        side: filled
            ? BorderSide.none
            : const BorderSide(
                color: TroskyColors.redA25,
                width: TroskyBorders.w1p5,
              ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(TroskyRadii.r26),
        onTap: onPressed,
        child: Ink(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TroskyRadii.r26),
            boxShadow: filled ? TroskyShadows.goOnlineButton : null,
          ),
          child: Center(
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: TroskyColors.white,
                    ),
                  )
                : Text(
                    label,
                    style:
                        (filled
                                ? TroskyTypography.heading14Bold
                                : TroskyTypography.body14Bold)
                            .copyWith(
                              color: filled
                                  ? TroskyColors.white
                                  : TroskyColors.textRed,
                            ),
                  ),
          ),
        ),
      ),
    ),
  );
}

class _NoRequests extends StatelessWidget {
  const _NoRequests({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s14),
      children: [
        DriverCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DriverCardTitle(l10n.driverNoRequestsTitle, large: true),
              const SizedBox(height: TroskySpacing.s4),
              Text(
                l10n.driverNoRequestsBody,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s14),
              TroskyButton(
                label: l10n.driverBackHome,
                variant: TroskyButtonVariant.outline,
                onPressed: onBack,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
