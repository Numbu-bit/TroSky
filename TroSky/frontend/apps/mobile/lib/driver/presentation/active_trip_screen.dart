import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../calls/application/call_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/home/application/home_providers.dart';
import '../../passenger/home/data/location_service.dart';
import '../application/driver_history.dart';
import '../application/driver_navigation.dart';
import '../application/driver_providers.dart';
import '../application/trip_actions.dart';
import '../application/trip_location_reporter.dart';
import 'widgets/rate_passenger_sheet.dart';
import 'widgets/driver_map_panel.dart';
import '../application/driver_money_providers.dart'
    show driverWalletProvider, fromPesewas, toPesewas;
import 'widgets/driver_sos_button.dart';
import 'widgets/manifest_cash.dart';
import '../../passenger/safety/domain/safety_args.dart' show reportEnabled;
import 'widgets/driver_widgets.dart';
import 'widgets/trip_actions_notice.dart';

/// One trip (D3): the manifest, who has boarded and who is still aboard,
/// and the trip's next step: Start, Pause / Complete, or Resume. "Show
/// QR" opens the boarding code (D6).
class ActiveTripScreen extends ConsumerStatefulWidget {
  const ActiveTripScreen({super.key, required this.tripId});

  final String tripId;

  @override
  ConsumerState<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

enum _Step { start, pause, resume, end }

class _ActiveTripScreenState extends ConsumerState<ActiveTripScreen> {
  _Step? _running;
  String? _alighting;

  /// The booking whose cash answer is on its way.
  String? _cashFor;

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _do(_Step step) async {
    final l10n = AppLocalizations.of(context);
    if (step == _Step.end) {
      final unanswered = _cashDue();
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.driverCompleteTripTitle),
          content: Text(
            [
              l10n.driverCompleteTripBody,
              if (unanswered > 0)
                l10n.driverCompleteTripCash(cedis(fromPesewas(unanswered))),
            ].join('\n\n'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.driverCompleteTrip),
            ),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    setState(() => _running = step);
    final actions = ref.read(tripActionsProvider.notifier);
    final tripId = widget.tripId;
    final position = step == _Step.end ? await _whereNow() : null;
    // Sent even if the driver left this screen meanwhile: they confirmed.
    final outcome = await actions.submit(
      switch (step) {
        _Step.start => TripActionKind.start,
        _Step.pause => TripActionKind.pause,
        _Step.resume => TripActionKind.resume,
        _Step.end => TripActionKind.end,
      },
      tripId,
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
    if (!mounted) return;
    setState(() => _running = null);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_trip_step', {
            'step': step.name,
            'ok': outcome is TripActionSent,
            'waiting': outcome is TripActionWaiting,
          }),
        );
    switch (outcome) {
      case TripActionSent():
        if (step == _Step.end) {
          // Its pay and TroSky's part of its cash are in the balance now.
          ref.invalidate(driverWalletProvider);
          _say(l10n.driverTripCompleted);
        }
      case TripActionWaiting():
        break; // The notice on the screen says so.
      case TripActionRefused(:final failure):
        _say(driverFailureMessage(context, failure));
    }
  }

  /// Where the trip ends: the position the GPS reports, else a fresh fix if
  /// one comes quickly. Never an old one: the server would record it.
  Future<LatLng?> _whereNow() async {
    final fix = ref.read(tripLocationReporterProvider.notifier).freshFix();
    if (fix != null) return LatLng(fix.latitude, fix.longitude);
    // A fresh fix would be made up too.
    if (ref.read(tripLocationReporterProvider) is TripLocationFake) return null;
    try {
      final location = ref.read(locationServiceProvider);
      if (await location.checkPermission() !=
          LocationPermissionStatus.granted) {
        return null;
      }
      return await location.currentPosition().timeout(
        const Duration(seconds: 4),
      );
    } on Object {
      return null;
    }
  }

  Future<void> _alight(ManifestEntryResponse passenger) async {
    setState(() => _alighting = passenger.bookingPassengerId);
    final outcome = await ref
        .read(tripActionsProvider.notifier)
        .submit(
          TripActionKind.dropOff,
          widget.tripId,
          passengerId: passenger.bookingPassengerId,
        );
    if (!mounted) return;
    setState(() => _alighting = null);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_passenger_dropped', {
            'ok': outcome is TripActionSent,
            'waiting': outcome is TripActionWaiting,
          }),
        );
    if (outcome case TripActionRefused(:final failure)) {
      _say(driverFailureMessage(context, failure));
    }
  }

  /// The vehicle came and [passenger] wasn't there: they lose this seat and
  /// go on the next vehicle, without a refund. Asked first.
  Future<void> _noShow(ManifestEntryResponse passenger) async {
    final l10n = AppLocalizations.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.driverNoShowTitle(passenger.passengerFullName)),
        content: Text(l10n.driverNoShowBody(passenger.pickupStopName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.driverNoShow),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() => _alighting = passenger.bookingPassengerId);
    final outcome = await ref
        .read(tripActionsProvider.notifier)
        .submit(
          TripActionKind.noShow,
          widget.tripId,
          passengerId: passenger.bookingPassengerId,
        );
    if (!mounted) return;
    setState(() => _alighting = null);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_passenger_no_show', {
            'ok': outcome is TripActionSent,
            'waiting': outcome is TripActionWaiting,
          }),
        );
    switch (outcome) {
      case TripActionSent():
        _say(l10n.driverNoShowDone);
      case TripActionWaiting():
        break; // The notice on the screen says so.
      case TripActionRefused(:final failure):
        _say(driverFailureMessage(context, failure));
    }
  }

  Future<void> _rate(ManifestEntryResponse passenger) async {
    final rated = await showRatePassengerSheet(
      context,
      tripId: widget.tripId,
      passenger: passenger,
    );
    if (!mounted || !rated) return;
    ref.invalidate(driverManifestProvider(widget.tripId));
    _say(AppLocalizations.of(context).driverRatePassengerDone);
  }

  /// The manifest as the driver left it, sent or not.
  List<ManifestEntryResponse> _asLeft(
    List<ManifestEntryResponse> people,
    List<TripAction> done,
  ) => withCashAnswers(
    withPassengerActions(people, widget.tripId, done),
    widget.tripId,
    done,
  );

  /// Cash nobody has answered for, in pesewas.
  int _cashDue() => cashDuePesewas(
    _asLeft(
      ref.read(driverManifestProvider(widget.tripId)).value?.valueOrNull ??
          const [],
      ref.read(tripActionsProvider).done,
    ),
    toPesewas,
  );

  /// The driver says a booking's cash came, or didn't. "Not paid" asks
  /// first: the driver earns nothing for it and the passenger is told.
  Future<void> _cash(
    ManifestEntryResponse passenger, {
    required bool received,
  }) async {
    final bookingId = passenger.bookingId;
    if (bookingId == null || _cashFor != null) return;
    final l10n = AppLocalizations.of(context);
    if (!received) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            l10n.driverCashNotPaidTitle(cedis(passenger.cashAmount ?? '0')),
          ),
          content: Text(l10n.driverCashNotPaidBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.driverCashNotPaid),
            ),
          ],
        ),
      );
      if (sure != true || !mounted) return;
    }
    setState(() => _cashFor = bookingId);
    final outcome = await ref
        .read(tripActionsProvider.notifier)
        .submit(
          received
              ? TripActionKind.cashReceived
              : TripActionKind.cashNotReceived,
          widget.tripId,
          bookingId: bookingId,
        );
    if (!mounted) return;
    setState(() => _cashFor = null);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_cash_answered', {
            'received': received,
            'ok': outcome is TripActionSent,
            'waiting': outcome is TripActionWaiting,
          }),
        );
    if (outcome case TripActionRefused(:final failure)) {
      _say(driverFailureMessage(context, failure));
    }
  }

  void _call(ManifestEntryResponse passenger) {
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_call_passenger_tapped'));
    unawaited(
      ref
          .read(callControllerProvider.notifier)
          .start(
            bookingId: passenger.bookingId!,
            withDriver: false,
            name: firstNameOf(passenger.passengerFullName),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final done = ref.watch(tripActionsProvider).done;
    final trip = withDriverActions(
      ref.watch(driverTodayTripsProvider).value?.valueOrNull?.items ?? const [],
      done,
    ).where((t) => t.tripId == widget.tripId).firstOrNull;
    final manifest = ref
        .watch(driverManifestProvider(widget.tripId))
        .whenData((result) => result.map((people) => _asLeft(people, done)));
    final savedAt = ref
        .read(driverSavedCopyProvider)
        .showing(manifestKey(widget.tripId));
    final status = trip?.status;
    final aboard = manifest.value?.valueOrNull
        ?.where((p) => p.boarded && p.alightedAt == null)
        .length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(
              trip: trip ?? knownDriverTrip(ref, widget.tripId),
              aboard: aboard,
              tripId: widget.tripId,
            ),
            const DriverOfflineBanner(),
            const TripActionsNotice(),
            _GpsNotice(tripId: widget.tripId),
            Expanded(
              child: DriverMapPanel(
                onRefresh: () async {
                  ref
                    ..invalidate(driverManifestProvider(widget.tripId))
                    ..invalidate(driverTripStopsProvider(widget.tripId))
                    ..invalidate(driverTodayTripsProvider);
                  await ref.read(driverManifestProvider(widget.tripId).future);
                },
                child: Padding(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // First, so they show however low the panel is.
                      if (trip == null &&
                          !ref.watch(driverTodayTripsProvider).isLoading)
                        DriverCard(
                          child: switch (ref
                              .watch(driverTodayTripsProvider)
                              .value
                              ?.failureOrNull) {
                            final AppFailure failure => DriverCardError(
                              failure: failure,
                              onRetry: () =>
                                  ref.invalidate(driverTodayTripsProvider),
                            ),
                            null => Text(
                              l10n.driverTripNotToday,
                              style: TroskyTypography.body13Regular.copyWith(
                                color: TroskyColors.textSecondary,
                              ),
                            ),
                          },
                        )
                      else
                        _Steps(status: status, running: _running, onStep: _do),
                      const SizedBox(height: TroskySpacing.s12),
                      if (trip != null && _navigable(trip.status)) ...[
                        _NavigateButton(trip: trip),
                        const SizedBox(height: TroskySpacing.s12),
                      ],
                      DriverCard(
                        padding: const EdgeInsets.all(TroskySpacing.s12),
                        shadow: TroskyShadows.tripActiveCard,
                        child: _Manifest(
                          manifest: manifest,
                          savedAt: savedAt,
                          canDropOff:
                              status == TripStatus.inProgress ||
                              status == TripStatus.paused,
                          alighting: _alighting,
                          onDropOff: _alight,
                          onNoShow: _noShow,
                          onRate: _rate,
                          canAnswerCash:
                              status == TripStatus.boarding ||
                              status == TripStatus.inProgress ||
                              status == TripStatus.paused,
                          answeringCash: _cashFor,
                          onCash: _cash,
                          onCall: _call,
                          onRetry: () => ref.invalidate(
                            driverManifestProvider(widget.tripId),
                          ),
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s12),
                      _TripLinks(tripId: widget.tripId),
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

bool _navigable(TripStatus status) =>
    status == TripStatus.scheduled ||
    status == TripStatus.boarding ||
    status == TripStatus.inProgress ||
    status == TripStatus.paused;

/// "Navigate in Google Maps" (decision 55): opens the trip in Google Maps
/// with the stops still ahead. A tap waits up to [_stopsWait] for the stops
/// (asking again if they failed before); without them it opens a search
/// instead, for the origin before the trip starts, else the destination.
class _NavigateButton extends ConsumerStatefulWidget {
  const _NavigateButton({required this.trip});

  final DriverTripSummary trip;

  @override
  ConsumerState<_NavigateButton> createState() => _NavigateButtonState();
}

class _NavigateButtonState extends ConsumerState<_NavigateButton> {
  static const Duration _stopsWait = Duration(seconds: 4);

  bool _opening = false;

  Future<List<StopResponse>?> _stops() async {
    final provider = driverTripStopsProvider(widget.trip.tripId);
    if (ref.read(provider).value is Err) ref.invalidate(provider);
    try {
      final result = await ref.read(provider.future).timeout(_stopsWait);
      return result.valueOrNull;
    } on Object {
      return null;
    }
  }

  Future<void> _open() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _opening = true);
    final trip = widget.trip;
    final started =
        trip.status == TripStatus.inProgress ||
        trip.status == TripStatus.paused;
    final stops = await _stops();
    if (!mounted) return;
    final position = started && stops != null && stops.length > 1
        ? await ref.read(driverLastPositionProvider)()
        : null;
    if (!mounted) return;
    final ahead = stops == null
        ? const <StopResponse>[]
        : stopsAhead(stops, started: started, position: position);
    final url = ahead.isNotEmpty
        ? googleMapsDirections(ahead)
        : googleMapsSearch(
            started ? trip.destinationStopName : trip.originStopName,
          );
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_navigate_tapped', {
            'stops': ahead.length,
            'from_position': position != null,
          }),
        );
    var opened = false;
    try {
      opened = await ref.read(externalUrlLauncherProvider)(url);
    } on Object {
      opened = false;
    }
    if (!mounted) return;
    setState(() => _opening = false);
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.driverNavigateFailed)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Loads the stops early, so the tap opens the full route.
    ref.watch(driverTripStopsProvider(widget.trip.tripId));
    return TroskyButton(
      key: const Key('driverNavigate'),
      label: l10n.driverNavigate,
      variant: TroskyButtonVariant.outline,
      loading: _opening,
      leading: TroskyIcons.map(color: TroskyColors.green, size: 18),
      onPressed: _opening ? null : () => unawaited(_open()),
    );
  }
}

/// Says so when this trip's position can't reach passengers: the phone's
/// location is off, or the app isn't allowed to read it. "Turn on" opens
/// the right setting (or asks again), then tries again.
class _GpsNotice extends ConsumerWidget {
  const _GpsNotice({required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tripLocationReporterProvider);
    if (state is TripLocationFake && state.tripId == tripId) {
      return TroskyInfoBanner(text: AppLocalizations.of(context).driverGpsFake);
    }
    if (state is! TripLocationBlocked || state.tripId != tripId) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return TroskyInfoBanner(
      text: state.gpsOff ? l10n.driverGpsOff : l10n.driverGpsDenied,
      action: l10n.driverGpsFix,
      actionColor: TroskyColors.textGreen,
      onAction: () async {
        final location = ref.read(locationServiceProvider);
        if (state.gpsOff) {
          await location.openLocationSettings();
        } else if (state.forever) {
          await location.openAppSettings();
        }
        await ref.read(tripLocationReporterProvider.notifier).retry();
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.trip,
    required this.aboard,
    required this.tripId,
  });

  final DriverTripSummary? trip;
  final int? aboard;
  final String tripId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = this.trip;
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.driverActiveRoute,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.heading17Bold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                if (trip != null)
                  Text(
                    l10n.driverRouteAndAboard(
                      l10n.driverRouteArrow(
                        trip.originStopName,
                        trip.destinationStopName,
                      ),
                      aboard ?? trip.boardedCount,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.whiteA50,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          DriverSosButton(from: 'trip', tripId: tripId),
          const SizedBox(width: TroskySpacing.s8),
          Semantics(
            button: true,
            label: l10n.driverShowQr,
            excludeSemantics: true,
            child: Material(
              color: TroskyColors.amber,
              borderRadius: BorderRadius.circular(TroskyRadii.r20),
              child: InkWell(
                borderRadius: BorderRadius.circular(TroskyRadii.r20),
                onTap: () => context.pushNamed(
                  AppRoute.driverBoardingQr.name,
                  pathParameters: {'tripId': tripId},
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s14,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TroskyIcons.qrCode(color: TroskyColors.onAmber, size: 16),
                      const SizedBox(width: TroskySpacing.s6),
                      Text(
                        l10n.driverShowQr,
                        style: TroskyTypography.body12Bold.copyWith(
                          color: TroskyColors.onAmber,
                        ),
                      ),
                    ],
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

/// "Passenger Manifest" (D3).
class _Manifest extends StatelessWidget {
  const _Manifest({
    required this.manifest,
    required this.savedAt,
    required this.canDropOff,
    required this.alighting,
    required this.onDropOff,
    required this.onNoShow,
    required this.onRate,
    required this.canAnswerCash,
    required this.answeringCash,
    required this.onCash,
    required this.onCall,
    required this.onRetry,
  });

  final AsyncValue<Result<List<ManifestEntryResponse>>> manifest;

  /// When this list was fetched, if it is a saved copy shown offline.
  final DateTime? savedAt;
  final bool canDropOff;
  final String? alighting;
  final ValueChanged<ManifestEntryResponse> onDropOff;
  final ValueChanged<ManifestEntryResponse> onNoShow;
  final ValueChanged<ManifestEntryResponse> onRate;
  final bool canAnswerCash;
  final String? answeringCash;
  final void Function(ManifestEntryResponse, {required bool received}) onCash;
  final ValueChanged<ManifestEntryResponse> onCall;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final Widget body;
    final result = manifest.value;
    if (manifest.isLoading && result == null) {
      body = const DriverCardLoading();
    } else if (result == null || result.failureOrNull != null) {
      body = DriverCardError(failure: result?.failureOrNull, onRetry: onRetry);
    } else if (result.valueOrNull!.isEmpty) {
      body = Padding(
        padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
        child: Text(
          l10n.driverManifestEmpty,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      );
    } else {
      final people = result.valueOrNull!;
      body = Column(
        children: [
          for (var i = 0; i < people.length; i++) ...[
            _ManifestRow(
              passenger: people[i],
              first: i == 0,
              canDropOff: canDropOff,
              busy: alighting == people[i].bookingPassengerId,
              onDropOff: () => onDropOff(people[i]),
              onNoShow: () => onNoShow(people[i]),
              // One rating a booking: on its first passenger's row.
              onRate:
                  people[i].canRate &&
                      people[i].bookingId != null &&
                      !people
                          .take(i)
                          .any((p) => p.bookingId == people[i].bookingId)
                  ? () => onRate(people[i])
                  : null,
              onCall: people[i].canCall && people[i].bookingId != null
                  ? () => onCall(people[i])
                  : null,
            ),
            // Once a booking, under its first passenger: the amount is for
            // all its seats.
            if (people[i].cashAmount != null &&
                people.indexWhere((p) => p.bookingId == people[i].bookingId) ==
                    i)
              ManifestCash(
                key: Key('cash-${people[i].bookingId}'),
                passenger: people[i],
                seats: people
                    .where((p) => p.bookingId == people[i].bookingId)
                    .length,
                canAnswer: canAnswerCash,
                busy: answeringCash == people[i].bookingId,
                onAnswer: ({required received}) =>
                    onCash(people[i], received: received),
              ),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: TroskySpacing.s2),
          child: DriverCardTitle(l10n.driverManifest),
        ),
        if (savedAt case final at?) ...[
          const SizedBox(height: TroskySpacing.s4),
          Padding(
            padding: const EdgeInsets.only(left: TroskySpacing.s2),
            child: Text(
              l10n.driverManifestSaved(clockTime(context, at)),
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textAmber,
              ),
            ),
          ),
        ],
        const SizedBox(height: TroskySpacing.s10),
        body,
      ],
    );
  }
}

class _ManifestRow extends StatelessWidget {
  const _ManifestRow({
    required this.passenger,
    required this.first,
    required this.canDropOff,
    required this.busy,
    required this.onDropOff,
    required this.onNoShow,
    required this.onRate,
    required this.onCall,
  });

  final ManifestEntryResponse passenger;
  final bool first;
  final bool canDropOff;
  final bool busy;
  final VoidCallback onDropOff;
  final VoidCallback onNoShow;

  /// Null: nothing to rate.
  final VoidCallback? onRate;

  /// Null while they can't be called.
  final VoidCallback? onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = passenger;
    final off = p.alightedAt != null;
    final (chip, color) = off
        ? (l10n.driverDroppedOff, TroskyChipColor.gray)
        : p.boarded
        ? (l10n.driverChipBoarded, TroskyChipColor.green)
        : (l10n.driverChipWaiting, TroskyChipColor.amber);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s9),
      decoration: BoxDecoration(
        border: first
            ? null
            : Border(top: BorderSide(color: TroskyColors.border)),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.boarded ? TroskyColors.greenA10 : TroskyColors.amberA10,
            ),
            child: Center(
              child: TroskyIcons.user(
                color: p.boarded ? TroskyColors.green : TroskyColors.textGold,
              ),
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.passengerFullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TroskyTypography.body12SemiBold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
                Text(
                  l10n.driverSeatJourney(
                    p.seatLabel,
                    p.pickupStopName,
                    p.dropoffStopName,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: TroskySpacing.s6),
          if (onCall case final call?)
            Semantics(
              button: true,
              label: l10n.driverCallNamed(p.passengerFullName),
              onTap: call,
              excludeSemantics: true,
              child: TroskyPressable(
                onTap: call,
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    Icons.phone,
                    size: 20,
                    color: TroskyColors.textGreen,
                  ),
                ),
              ),
            ),
          if (canDropOff && p.boarded && !off)
            _RowAction(
              label: l10n.driverDropOff,
              semanticsLabel: l10n.driverDropOffNamed(p.passengerFullName),
              busy: busy,
              onPressed: onDropOff,
            )
          else if (canDropOff && !p.boarded && !off)
            _RowAction(
              label: l10n.driverNoShow,
              semanticsLabel: l10n.driverNoShowNamed(p.passengerFullName),
              color: TroskyColors.textRed,
              busy: busy,
              onPressed: onNoShow,
            )
          else if (onRate case final rate?)
            _RowAction(
              label: l10n.driverRatePassenger,
              semanticsLabel: l10n.driverRatePassengerNamed(
                p.passengerFullName,
              ),
              busy: false,
              onPressed: rate,
            )
          else
            TroskyChip(label: chip, color: color),
        ],
      ),
    );
  }
}

/// What the driver can do about one passenger, at the end of their row.
class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.label,
    required this.semanticsLabel,
    required this.busy,
    required this.onPressed,
    this.color,
  });

  final String label;
  final String semanticsLabel;
  final bool busy;
  final VoidCallback onPressed;

  /// Green when null.
  final Color? color;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: busy ? null : onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: color ?? TroskyColors.textGreen,
    ),
    child: busy
        ? const SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label, semanticsLabel: semanticsLabel),
  );
}

/// The trip's next step, as D3's two buttons.
class _Steps extends StatelessWidget {
  const _Steps({
    required this.status,
    required this.running,
    required this.onStep,
  });

  final TripStatus? status;
  final _Step? running;
  final ValueChanged<_Step> onStep;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final steps = switch (status) {
      TripStatus.scheduled ||
      TripStatus.boarding => [(_Step.start, l10n.driverStartTrip, true)],
      TripStatus.inProgress => [
        (_Step.pause, l10n.driverPauseTrip, false),
        (_Step.end, l10n.driverCompleteTrip, true),
      ],
      TripStatus.paused => [(_Step.resume, l10n.driverResumeTrip, true)],
      _ => <(_Step, String, bool)>[],
    };
    if (steps.isEmpty) {
      return status == TripStatus.completed
          ? DriverCard(
              child: Text(
                l10n.driverTripCompleted,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            )
          : const SizedBox.shrink();
    }
    return Row(
      children: [
        for (final (i, (step, label, filled)) in steps.indexed) ...[
          if (i > 0) const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: Semantics(
              button: true,
              label: label,
              excludeSemantics: true,
              child: Material(
                color: filled
                    ? TroskyColors.buttonGreen
                    : TroskyColors.greenA08,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(TroskyRadii.r25),
                  side: filled
                      ? BorderSide.none
                      : const BorderSide(
                          color: TroskyColors.greenA25,
                          width: TroskyBorders.w1p5,
                        ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(TroskyRadii.r25),
                  onTap: running == null ? () => onStep(step) : null,
                  child: SizedBox(
                    height: 50,
                    child: Center(
                      child: running == step
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: filled
                                    ? TroskyColors.white
                                    : TroskyColors.textGreen,
                              ),
                            )
                          : Text(
                              label,
                              style:
                                  (filled
                                          ? TroskyTypography.heading13Bold
                                          : TroskyTypography.body13Bold)
                                      .copyWith(
                                        color: filled
                                            ? TroskyColors.white
                                            : TroskyColors.textGreen,
                                      ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Payment receipts (D7) and Report incident (D8) for this trip.
class _TripLinks extends StatelessWidget {
  const _TripLinks({required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: TroskyButton(
            label: l10n.driverPaymentReceipts,
            variant: TroskyButtonVariant.outline,
            onPressed: () => context.pushNamed(
              AppRoute.driverReceipts.name,
              pathParameters: {'tripId': tripId},
            ),
          ),
        ),
        if (reportEnabled) ...[
          const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: TroskyButton(
              label: l10n.driverReportIncident,
              variant: TroskyButtonVariant.danger,
              onPressed: () => context.pushNamed(
                AppRoute.driverIncident.name,
                pathParameters: {'tripId': tripId},
              ),
            ),
          ),
        ],
      ],
    );
  }
}
