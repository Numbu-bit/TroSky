import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/home/presentation/widgets/home_header.dart';
import '../../app/feature_flag_providers.dart';
import '../application/booking_requests.dart';
import '../application/driver_providers.dart';
import '../application/trip_actions.dart';
import 'widgets/decline_sheet.dart';
import 'widgets/driver_map_panel.dart';
import 'widgets/driver_paper_notice.dart';
import 'widgets/driver_sos_button.dart';
import 'widgets/driver_widgets.dart';
import 'widgets/trip_actions_notice.dart';

/// Driver Home (D1): who is driving, the Online/Offline switch over the
/// map, today's numbers, and the trip in hand.
///
/// The switch can't go offline while a trip is under way or anyone is
/// aboard: the button says so before the server would refuse it.
class DriverHomeScreen extends ConsumerStatefulWidget {
  const DriverHomeScreen({super.key});

  @override
  ConsumerState<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends ConsumerState<DriverHomeScreen> {
  bool _switching = false;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_home_opened'));
  }

  Future<void> _refresh() async {
    ref
      ..invalidate(driverProfileProvider)
      ..invalidate(driverTodayTripsProvider)
      ..invalidate(driverEarningsTodayProvider)
      ..invalidate(driverRatingProvider)
      ..invalidate(driverDocumentsProvider)
      ..invalidate(driverInsuranceProvider);
    await ref.read(driverTodayTripsProvider.future);
  }

  Future<void> _setOnline(bool online) async {
    setState(() => _switching = true);
    final failure = await ref
        .read(driverAvailabilityProvider.notifier)
        .set(online: online);
    if (!mounted) return;
    setState(() => _switching = false);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent(
            failure == null
                ? (online ? 'driver_went_online' : 'driver_went_offline')
                : 'driver_availability_refused',
            {if (failure != null) 'reason': failure.code},
          ),
        );
    if (failure != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(driverFailureMessage(context, failure))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(driverProfileProvider).value?.valueOrNull;
    final online = ref.watch(driverAvailabilityProvider).value ?? false;
    // With what the driver did offline already done (decision 65).
    final done = ref.watch(tripActionsProvider).done;
    final trips = ref
        .watch(driverTodayTripsProvider)
        .whenData(
          (result) => result.map(
            (page) => Paginated(
              items: withDriverActions(page.items, done),
              total: page.total,
              limit: page.limit,
              offset: page.offset,
            ),
          ),
        );
    final todays =
        trips.value?.valueOrNull?.items ?? const <DriverTripSummary>[];
    final busy = hasWorkInHand(todays);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              name: profile?.fullName,
              online: online,
              tripId: tripUnderWay(todays)?.tripId,
            ),
            const TripActionsNotice(),
            Expanded(
              child: DriverMapPanel(
                onRefresh: _refresh,
                overlay: _OnlineButton(
                  online: online,
                  // While a trip runs or anyone is aboard.
                  locked: online && busy,
                  busy: _switching,
                  onPressed: () => _setOnline(!online),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TroskySpacing.s14,
                    TroskySpacing.s14,
                    TroskySpacing.s14,
                    TroskySpacing.s8,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (ref.watch(driverProfileProvider).value case Result(
                        :final failureOrNull?,
                      )) ...[
                        DriverCard(
                          child: DriverCardError(
                            failure: failureOrNull,
                            onRetry: () =>
                                ref.invalidate(driverProfileProvider),
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s14),
                      ],
                      const DriverPaperNoticeCard(),
                      if (online) const _RequestsBanner(),
                      // The work comes before the numbers, so it shows
                      // under the bigger map.
                      _TripInHand(trips: trips, online: online),
                      const SizedBox(height: TroskySpacing.s14),
                      if (tripAwaitingAnswer(todays) case final offer?) ...[
                        _TripOffer(trip: offer),
                        const SizedBox(height: TroskySpacing.s14),
                      ],
                      _Stats(trips: trips),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ──────────────────────────────────────────────────────────────── Header

class _Header extends ConsumerWidget {
  const _Header({
    required this.name,
    required this.online,
    required this.tripId,
  });

  final String? name;
  final bool online;

  /// The trip under way, for SOS.
  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s18,
        MediaQuery.paddingOf(context).top + TroskySpacing.s8,
        TroskySpacing.s18,
        TroskySpacing.s16,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.driverDashboard,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.whiteA50,
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Semantics(
                  header: true,
                  child: Text(
                    name ?? l10n.driverFallbackName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.heading20Bold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          // Here, not on the map: the panel can cover the map's buttons.
          if (ref.watch(sosEnabledProvider)) ...[
            DriverSosButton(from: 'home', tripId: tripId),
            const SizedBox(width: TroskySpacing.s8),
          ],
          _StatusPill(online: online),
          if (ref.watch(notificationsEnabledProvider)) ...[
            const SizedBox(width: TroskySpacing.s4),
            NotificationBell(
              label: l10n.homeNotifications,
              tappedEvent: 'driver_bell_tapped',
              onPressed: () => context.pushNamed(AppRoute.notifications.name),
            ),
          ],
        ],
      ),
    );
  }
}

/// "● Online" / "● Offline" at the header's right (D1).
class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s14,
        vertical: TroskySpacing.s8,
      ),
      decoration: BoxDecoration(
        color: online ? TroskyColors.greenA20 : TroskyColors.whiteA08,
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        border: Border.all(
          color: online ? TroskyColors.greenA40 : TroskyColors.whiteA10,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: online ? TroskyColors.green : TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          Text(
            online ? l10n.driverOnline : l10n.driverOffline,
            style: TroskyTypography.body13SemiBold.copyWith(
              color: TroskyColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ──────────────────────────────────────────────────────── Online button

/// "Go Online" (green), "Go Offline" (red), or the grey locked "Go
/// Offline" with "Drop off passengers first" under it (D1).
class _OnlineButton extends StatelessWidget {
  const _OnlineButton({
    required this.online,
    required this.locked,
    required this.busy,
    required this.onPressed,
  });

  final bool online;
  final bool locked;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final background = !online
        ? TroskyColors.buttonGreen
        : locked
        ? TroskyColors.slateA85
        : TroskyColors.goOfflineButton;
    final shadow = !online
        ? TroskyShadows.goOnlineButton
        : locked
        ? const <BoxShadow>[]
        : TroskyShadows.goOfflineButton;
    final label = online ? l10n.driverGoOffline : l10n.driverGoOnline;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          enabled: !locked && !busy,
          label: locked ? '$label. ${l10n.driverDropOffFirst}' : label,
          excludeSemantics: true,
          child: Opacity(
            opacity: locked ? TroskyOpacity.disabled : 1,
            child: Material(
              color: TroskyColors.transparent,
              child: InkWell(
                onTap: locked || busy ? null : onPressed,
                borderRadius: BorderRadius.circular(TroskyRadii.r25),
                child: Ink(
                  height: 48,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s28,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(TroskyRadii.r25),
                    boxShadow: shadow,
                  ),
                  child: Center(
                    widthFactor: 1,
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
                            style: TroskyTypography.heading14Bold.copyWith(
                              color: TroskyColors.white,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (locked) ...[
          const SizedBox(height: TroskySpacing.s6),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s12,
              vertical: TroskySpacing.s4,
            ),
            decoration: BoxDecoration(
              color: TroskyColors.midnightA82,
              borderRadius: BorderRadius.circular(TroskyRadii.r10),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TroskyIcons.lock(color: TroskyColors.whiteA85, size: 10),
                const SizedBox(width: TroskySpacing.s6),
                Text(
                  l10n.driverDropOffFirst,
                  style: TroskyTypography.body11SemiBold.copyWith(
                    color: TroskyColors.whiteA85,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

// ──────────────────────────────────────────────────────────────── Stats

class _Stats extends ConsumerWidget {
  const _Stats({required this.trips});

  final AsyncValue<Result<Paginated<DriverTripSummary>>> trips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final count = trips.value?.valueOrNull?.items.length;
    final earned = ref
        .watch(driverEarningsTodayProvider)
        .value
        ?.valueOrNull
        ?.total;
    final rating = ref
        .watch(driverRatingProvider)
        .value
        ?.valueOrNull
        ?.averageScore;
    return Row(
      children: [
        Expanded(
          child: DriverStatTile(
            icon: TroskyIcons.busLarge(color: TroskyColors.green),
            value: count?.toString(),
            label: l10n.driverStatTrips,
          ),
        ),
        const SizedBox(width: TroskySpacing.s10),
        Expanded(
          child: DriverStatTile(
            icon: TroskyIcons.banknote(color: TroskyColors.green),
            value: earned == null ? null : cedis(earned),
            label: l10n.driverStatEarnings,
          ),
        ),
        const SizedBox(width: TroskySpacing.s10),
        Expanded(
          child: DriverStatTile(
            icon: TroskyIcons.star(color: TroskyColors.amber),
            value: rating == null
                ? (ref.watch(driverRatingProvider).hasValue
                      ? l10n.driverRatingNone
                      : null)
                : double.parse(rating).toStringAsFixed(1),
            label: l10n.driverStatRating,
          ),
        ),
      ],
    );
  }
}

// ────────────────────────────────────────────────────────── Trip in hand

class _TripInHand extends ConsumerWidget {
  const _TripInHand({required this.trips, required this.online});

  final AsyncValue<Result<Paginated<DriverTripSummary>>> trips;
  final bool online;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (trips.isLoading && !trips.hasValue) {
      return const DriverCard(child: DriverCardLoading());
    }
    final result = trips.value;
    if (result == null || result.failureOrNull != null) {
      return DriverCard(
        child: DriverCardError(
          failure: result?.failureOrNull,
          onRetry: () => ref.invalidate(driverTodayTripsProvider),
        ),
      );
    }
    final trip = currentTrip(result.valueOrNull!.items);
    if (trip == null) {
      return _Note(
        text: online ? l10n.driverNoTripToday : l10n.driverGoOnlineHint,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TripBanner(trip: trip),
        if (online) ...[
          const SizedBox(height: TroskySpacing.s10),
          _BoardingCard(trip: trip),
        ] else ...[
          const SizedBox(height: TroskySpacing.s10),
          _Note(text: l10n.driverGoOnlineHint),
        ],
      ],
    );
  }
}

/// "3 passengers on board · Madina → Circle" with a way into the trip
/// (D1's green line, here for any trip in hand).
class _TripBanner extends StatelessWidget {
  const _TripBanner({required this.trip});

  final DriverTripSummary trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final route = l10n.driverRouteArrow(
      trip.originStopName,
      trip.destinationStopName,
    );
    final line = trip.status == TripStatus.scheduled
        ? l10n.driverNextTripLine(
            clockTime(context, trip.scheduledDepartureAt),
            route,
          )
        : l10n.driverOnBoardLine(trip.boardedCount, route);
    return Semantics(
      button: true,
      label: '$line. ${l10n.driverOpenTrip}',
      excludeSemantics: true,
      child: Material(
        color: TroskyColors.greenA07,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TroskyRadii.r14),
          side: const BorderSide(
            color: TroskyColors.greenA20,
            width: TroskyBorders.w1p5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TroskyRadii.r14),
          onTap: () => context.pushNamed(
            AppRoute.driverTrip.name,
            pathParameters: {'tripId': trip.tripId},
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s14,
                vertical: TroskySpacing.s10,
              ),
              child: Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: TroskyColors.green,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: TroskySpacing.s10),
                  Expanded(
                    child: Text(
                      line,
                      style: TroskyTypography.body12SemiBold.copyWith(
                        color: TroskyColors.textGreenOnTint,
                      ),
                    ),
                  ),
                  const SizedBox(width: TroskySpacing.s8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s10,
                      vertical: TroskySpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: TroskyColors.buttonGreen,
                      borderRadius: BorderRadius.circular(TroskyRadii.r8),
                    ),
                    child: Text(
                      l10n.driverOpenTrip,
                      style: TroskyTypography.body11Bold.copyWith(
                        color: TroskyColors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "QR Boarding Active" (D1): opens the full-screen code (D6).
class _BoardingCard extends StatelessWidget {
  const _BoardingCard({required this.trip});

  final DriverTripSummary trip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: '${l10n.driverQrBoardingActive}. ${l10n.driverQrBoardingHint}',
      excludeSemantics: true,
      child: Material(
        color: TroskyColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TroskyRadii.r18),
          side: const BorderSide(
            color: TroskyColors.blueA25,
            width: TroskyBorders.w1p5,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(TroskyRadii.r18),
          onTap: () => context.pushNamed(
            AppRoute.driverBoardingQr.name,
            pathParameters: {'tripId': trip.tripId},
          ),
          child: Padding(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: TroskyColors.blueA10,
                    borderRadius: BorderRadius.circular(TroskyRadii.r12),
                  ),
                  child: Center(
                    child: TroskyIcons.qrCode(color: TroskyColors.textLink),
                  ),
                ),
                const SizedBox(width: TroskySpacing.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.driverQrBoardingActive,
                        style: TroskyTypography.heading13Bold.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                      Text(
                        l10n.driverQrBoardingHint,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                TroskyIcons.arrowRight(color: TroskyColors.chevron),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => DriverCard(
    child: Text(
      text,
      style: TroskyTypography.body13Regular.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────── Booking requests

/// "New booking request" (D2): shown while requests wait for an answer;
/// opens the request screen. Polls while Home is on screen.
class _RequestsBanner extends ConsumerWidget {
  const _RequestsBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final count = ref.watch(bookingRequestsProvider).value?.length ?? 0;
    if (count == 0) return const SizedBox.shrink();
    final label = l10n.driverRequestsWaiting(count);
    return Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s14),
      child: Semantics(
        button: true,
        liveRegion: true,
        label: '$label. ${l10n.driverRespond}',
        excludeSemantics: true,
        child: Material(
          color: TroskyColors.amberA10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            side: const BorderSide(
              color: TroskyColors.amber,
              width: TroskyBorders.w1p5,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            onTap: () => context.pushNamed(AppRoute.driverRequests.name),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TroskySpacing.s14,
                  vertical: TroskySpacing.s10,
                ),
                child: Row(
                  children: [
                    TroskyIcons.bell(color: TroskyColors.textAmber),
                    const SizedBox(width: TroskySpacing.s10),
                    Expanded(
                      child: Text(
                        label,
                        style: TroskyTypography.body13SemiBold.copyWith(
                          color: TroskyColors.textAmber,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TroskySpacing.s10,
                        vertical: TroskySpacing.s4,
                      ),
                      decoration: BoxDecoration(
                        color: TroskyColors.amber,
                        borderRadius: BorderRadius.circular(TroskyRadii.r8),
                      ),
                      child: Text(
                        l10n.driverRespond,
                        style: TroskyTypography.body11Bold.copyWith(
                          color: TroskyColors.onAmber,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A trip operations assigned that the driver hasn't answered: Accept
/// trip or Decline (D2's buttons; `POST /driver-trips/{id}/accept|decline`).
class _TripOffer extends ConsumerStatefulWidget {
  const _TripOffer({required this.trip});

  final DriverTripSummary trip;

  @override
  ConsumerState<_TripOffer> createState() => _TripOfferState();
}

class _TripOfferState extends ConsumerState<_TripOffer> {
  /// The answer being sent: true for accept, false for decline.
  bool? _sending;

  bool get _busy => _sending != null;

  Future<void> _answer({required bool accept}) async {
    final l10n = AppLocalizations.of(context);
    String? reason;
    if (!accept) {
      reason = await showDeclineSheet(
        context,
        title: l10n.driverDeclineTripTitle,
      );
      if (reason == null || !mounted) return;
    }
    setState(() => _sending = accept);
    final repo = ref.read(driverTripRepositoryProvider);
    final result = accept
        ? await repo.acceptTrip(widget.trip.tripId)
        : await repo.declineTrip(
            widget.trip.tripId,
            DeclineRequest(reason: reason!),
          );
    if (!mounted) return;
    setState(() => _sending = null);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_trip_answered', {
            'accepted': accept,
            'ok': result.failureOrNull == null,
            if (result.failureOrNull case final failure?)
              'reason': failure.code,
          }),
        );
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (result) {
      case Ok():
        ref.invalidate(driverTodayTripsProvider);
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              accept ? l10n.driverTripAccepted : l10n.driverTripDeclined,
            ),
          ),
        );
      case Err(:final failure):
        messenger.showSnackBar(
          SnackBar(content: Text(driverFailureMessage(context, failure))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = widget.trip;
    return DriverCard(
      border: Border.all(
        color: TroskyColors.blueA25,
        width: TroskyBorders.w1p5,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DriverCardTitle(l10n.driverNewTripAssigned),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            l10n.driverNextTripLine(
              clockTime(context, trip.scheduledDepartureAt),
              l10n.driverRouteArrow(
                trip.originStopName,
                trip.destinationStopName,
              ),
            ),
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          Row(
            children: [
              Expanded(
                child: TroskyButton(
                  label: l10n.driverDecline,
                  variant: TroskyButtonVariant.outline,
                  loading: _sending == false,
                  onPressed: _busy ? null : () => _answer(accept: false),
                ),
              ),
              const SizedBox(width: TroskySpacing.s10),
              Expanded(
                flex: 2,
                child: TroskyButton(
                  label: l10n.driverAcceptTrip,
                  variant: TroskyButtonVariant.primary,
                  loading: _sending ?? false,
                  onPressed: _busy ? null : () => _answer(accept: true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
