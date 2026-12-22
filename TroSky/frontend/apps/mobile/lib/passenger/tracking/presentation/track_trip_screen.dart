import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:share_plus/share_plus.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_language.dart';
import '../../../app/app_providers.dart';
import '../../../app/feature_flag_providers.dart';
import '../../../app/map_compass.dart';
import '../../../app/money_text.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/application/home_providers.dart';
import '../../home/presentation/widgets/osm_attribution.dart';
import '../../safety/domain/safety_args.dart';
import '../../search/presentation/trip_view.dart' show vehicleLabel;
import '../../seats/application/seat_providers.dart';
import '../../trips/presentation/ticket_screen.dart' show seatNumberFor;
import '../application/tracking_providers.dart';
import '../application/trip_progress.dart';
import '../data/trip_tracking_service.dart';
import '../domain/track_status.dart';
import '../domain/track_trip_args.dart';

/// P-11 Live tracking. Full-screen map under a navy bottom card.
class TrackTripScreen extends ConsumerStatefulWidget {
  const TrackTripScreen({super.key, required this.args});

  final TrackTripArgs args;

  @override
  ConsumerState<TrackTripScreen> createState() => _TrackTripScreenState();
}

class _TrackTripScreenState extends ConsumerState<TrackTripScreen>
    with WidgetsBindingObserver {
  final MapController _map = MapController();

  /// The same 30-day tile cache as Home: a rider watching the bus doesn't
  /// download the same streets again on every trip.
  late final TileProvider _tiles = ref.read(mapTileProviderFactoryProvider)();
  StreamSubscription<TripTrackingUpdate>? _sub;
  ProviderSubscription<TripTrackingService>? _service;
  ProviderSubscription<TripProgress>? _progress;
  Timer? _clock;
  LatLng? _busPosition;
  TripTrackingSource _source = TripTrackingSource.webSocket;
  LiveLocationResponse? _location;
  DateTime _lastRepaint = DateTime.fromMillisecondsSinceEpoch(0);
  bool _mapReady = false;

  /// The camera has framed the bus once; after that it is the rider's.
  bool _framed = false;
  bool _over = false;

  /// Asking for the first position failed, so it isn't the bus that is quiet.
  bool _noAnswer = false;

  // 10 Hz paint cap: drop ticks that arrive faster.
  static const _minRepaintGap = Duration(milliseconds: 100);

  TripProgressControllerProvider get _progressProvider =>
      tripProgressControllerProvider(widget.args);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Held for as long as the screen: both providers are disposed once
    // nothing listens to them, which would end the live updates.
    _service = ref.listenManual(
      tripTrackingServiceProvider(widget.args.trip.id),
      (_, _) {},
    );
    _progress = ref.listenManual(_progressProvider, (_, _) {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _subscribe();
      _refresh();
      ref.read(telemetryProvider).emit(TelemetryEvent('track_trip_opened'));
    });
    // Asks how the trip is going, and moves the minutes and the "last seen"
    // age along between answers.
    _clock = Timer.periodic(tripProgressEvery, (_) => _onClock());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _sub?.cancel();
    _progress?.close();
    _service?.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_over) return;
    // Not on `inactive`: a phone call banner, the share sheet or the
    // notification shade would cut the live updates.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _service?.read().pause();
    } else if (state == AppLifecycleState.resumed) {
      _service?.read().resume();
      _refresh();
    }
  }

  void _onClock() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (_over ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    setState(() {});
    _refresh();
  }

  void _refresh() => unawaited(ref.read(_progressProvider.notifier).refresh());

  void _subscribe() {
    _sub = _service
        ?.read()
        .start(widget.args.trip.id)
        .listen(_onUpdate, onError: _onNoAnswer);
  }

  /// No position from the server: because the bus hasn't shared one yet
  /// (not found), or because the question got no answer.
  void _onNoAnswer(Object failure) {
    final noAnswer = failure is! NotFoundFailure;
    if (!mounted || _noAnswer == noAnswer || _location != null) return;
    setState(() => _noAnswer = noAnswer);
  }

  /// The trip ended for this rider: stop the live updates.
  void _onOver(TrackStatusKind kind) {
    if (_over) return;
    setState(() => _over = true);
    _clock?.cancel();
    _service?.read().pause();
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('track_trip_ended', {'outcome': kind.name}));
  }

  void _onUpdate(TripTrackingUpdate update) {
    if (_over) return;
    final now = DateTime.now();
    if (now.difference(_lastRepaint) < _minRepaintGap) return;
    _lastRepaint = now;
    final position = LatLng(
      update.location.latitude,
      update.location.longitude,
    );
    setState(() {
      _busPosition = position;
      _location = update.location;
      final nowSource = update.source;
      if (_source != nowSource) {
        if (nowSource == TripTrackingSource.pollFallback) {
          ref
              .read(telemetryProvider)
              .emit(
                TelemetryEvent('track_trip_ws_fallback_to_poll', {
                  'after_seconds': 5,
                }),
              );
        } else {
          ref
              .read(telemetryProvider)
              .emit(TelemetryEvent('track_trip_ws_connected'));
        }
        _source = nowSource;
      }
    });
    ref.read(_progressProvider.notifier).busAt(position);
    if (!_framed) _frame();
  }

  /// Clear of the status chip and the bottom card, with room for a pin.
  static const EdgeInsets _clear = EdgeInsets.fromLTRB(60, 120, 60, 340);

  /// Shows the bus and the stop it is heading for.
  void _frame() {
    final bus = _busPosition;
    if (bus == null || !_mapReady) return;
    final stop = ref.read(_progressProvider).targetStop?.position;
    // Before the stops have loaded there is only the bus to show; the next
    // position frames it together with the stop.
    _framed = stop != null;
    if (stop == null || metersBetween(bus, stop) < atStopMeters) {
      _map.move(bus, 15);
      return;
    }
    _map.fitCamera(
      CameraFit.bounds(
        bounds: LatLngBounds.fromPoints([bus, stop]),
        padding: _clear,
        maxZoom: 16,
      ),
    );
  }

  void _recentre() {
    _frame();
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('track_trip_recenter_tapped'));
  }

  /// "4", or "4, 5" for several seats; a dash until the seat map is known.
  String _seatNumbers(TripSeatsResponse? seats) => {
    for (final p in widget.args.booking.passengers)
      seatNumberFor(p.seatId, seats),
  }.join(', ');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final env = ref.watch(envProvider);
    final progress = ref.watch(_progressProvider);
    final now = ref.watch(clockProvider)();
    final journey = progress.journey;
    final stop = progress.targetStop?.position;
    final bus = _busPosition;
    final status = trackStatusFor(
      tripStatus: progress.tripStatus,
      bookingStatus: progress.booking.status,
      distanceToTargetMeters: bus != null && stop != null
          ? metersBetween(bus, stop)
          : double.infinity,
      etaAt: progress.etaAt,
      target: progress.target,
      now: now,
    );
    if (status.kind.isOver && !_over) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _onOver(status.kind);
      });
    }
    final me = ref.watch(locationControllerProvider.select((s) => s.position));
    final banner = _banner(l10n, status, now);

    return Scaffold(
      backgroundColor: TroskyColors.navyDeep,
      body: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              label: l10n.trackTripSemanticsMap(_statusLabel(l10n, status)),
              child: FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: bus ?? stop ?? accra,
                  initialZoom: 13,
                  minZoom: 5,
                  maxZoom: 18,
                  backgroundColor: TroskyColors.background,
                  interactionOptions: const InteractionOptions(
                    flags: mapGestures,
                  ),
                  onMapReady: () {
                    _mapReady = true;
                    if (!_framed) _frame();
                  },
                ),
                children: [
                  TroskyMapStyle.muted(
                    TileLayer(
                      urlTemplate: env.mapTileUrl,
                      userAgentPackageName: 'com.trosky.app',
                      tileProvider: _tiles,
                    ),
                  ),
                  PolylineLayer(
                    polylines: [
                      // Straight between the stops, not along the road,
                      // hence the dashes.
                      if (journey.stops.length > 1)
                        Polyline(
                          points: [
                            for (final stop in journey.stops) stop.position,
                          ],
                          color: TroskyColors.green,
                          strokeWidth: 3,
                          pattern: StrokePattern.dashed(
                            segments: const [10, 6],
                          ),
                        ),
                    ],
                  ),
                  MarkerLayer(
                    // Upright on a turned map.
                    rotate: true,
                    markers: [
                      if (!progress.pickedUp)
                        if (journey.pickup case final pickup?)
                          _stopMarker(pickup, l10n.trackTripPickupPin),
                      if (journey.dropOff case final dropOff?)
                        _stopMarker(dropOff, l10n.trackTripDropOffPin),
                      if (me != null)
                        Marker(
                          point: me,
                          width: TroskyLocationDot.size.width,
                          height: TroskyLocationDot.size.height,
                          child: TroskyLocationDot(
                            semanticsLabel: l10n.homeYouAreHere,
                          ),
                        ),
                      if (bus != null)
                        Marker(
                          point: bus,
                          width: 44,
                          height: 44,
                          child: const _BusPin(),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s16,
                  TroskySpacing.s12,
                  TroskySpacing.s16,
                  0,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatusChip(status: status),
                    if (banner != null) ...[
                      const SizedBox(height: TroskySpacing.s8),
                      _FallbackBanner(message: banner),
                    ],
                  ],
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TroskySpacing.s8,
                    0,
                    TroskySpacing.s12,
                    TroskySpacing.s8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Flexible(child: OsmAttribution()),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MapCompass(
                            controller: _map,
                            map: 'tracking',
                            // The middle of what [_frame] keeps clear.
                            pivot: Offset(0, (_clear.top - _clear.bottom) / 2),
                          ),
                          TroskyMyLocationButton(
                            semanticsLabel: l10n.trackTripRecenter,
                            onPressed: bus == null ? null : _recentre,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                _BottomCard(
                  trip: progress.trip,
                  seat: _seatNumbers(
                    ref.watch(tripSeatsProvider(widget.args.trip.id)).value,
                  ),
                  over: status.kind,
                  liveFare: _location?.liveFarePerSeat,
                  ridersCount:
                      _location?.ridersCount ?? progress.trip.ridersCount,
                  onShare: _openShareSheet,
                  onRate: ref.watch(rateEnabledProvider)
                      ? () => _rate(progress.booking)
                      : null,
                  onClose: () async => context.pop(),
                  onSos: () => _openSos(context),
                  onCall: _callDriver,
                  onMessage: _messageDriver,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Marker _stopMarker(StopResponse stop, String Function(String) label) =>
      Marker(
        point: stop.position,
        width: 44,
        height: 44,
        child: Semantics(
          label: label(stop.name),
          child: const _DestinationPin(),
        ),
      );

  /// What to say about the position itself, or null when it is live.
  String? _banner(AppLocalizations l10n, TrackStatus status, DateTime now) {
    if (status.kind.isOver) return null;
    final location = _location;
    if (location == null) {
      return _noAnswer ? l10n.trackTripNoAnswer : l10n.trackTripNoPosition;
    }
    final age = now.difference(location.recordedAt);
    if (location.isStale || age > positionStaleAfter) {
      return age.inMinutes < 1
          ? l10n.trackTripPositionOld
          : l10n.trackTripLastSeen(age.inMinutes);
    }
    return _source == TripTrackingSource.pollFallback
        ? l10n.trackTripFallbackBanner
        : null;
  }

  Future<void> _rate(BookingResponse booking) async {
    ref.read(telemetryProvider).emit(TelemetryEvent('track_trip_rate_tapped'));
    context.pushReplacementNamed(
      AppRoute.rate.name,
      pathParameters: {'bookingId': booking.id},
      extra: RateArgs(booking: booking, from: 'tracking'),
    );
  }

  Future<void> _share() async {
    final l10n = AppLocalizations.of(context);
    ref.read(telemetryProvider).emit(TelemetryEvent('share_trip_tapped'));
    ref.read(telemetryProvider).emit(TelemetryEvent('track_trip_share_tapped'));
    final bookingId = widget.args.booking.id;
    final cache = ref.read(shareTokenCacheProvider);

    // 1. Try the cache first (unexpired tokens only).
    final cached = await cache.read(bookingId);
    TripShareLinkResponse? link = cached;
    if (link != null) {
      ref
          .read(telemetryProvider)
          .emit(TelemetryEvent('share_trip_reused_cache'));
    } else {
      // 2. Mint via the backend-scoped booking share endpoint.
      final minted = await ref
          .read(bookingRepositoryProvider)
          .mintShareLink(bookingId);
      switch (minted) {
        case Ok(:final value):
          link = value;
          await cache.write(bookingId, value);
          ref.read(telemetryProvider).emit(TelemetryEvent('share_trip_minted'));
        case Err():
          ref
              .read(telemetryProvider)
              .emit(
                TelemetryEvent('share_trip_failed', const {'reason': 'mint'}),
              );
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.trackTripShareFailedToast)),
          );
          return;
      }
    }

    if (!mounted) return;
    // 3. Build the share text with the backend-issued URL.
    final progress = ref.read(_progressProvider);
    final booking = progress.booking;
    final seat = _seatNumbers(
      ref.read(tripSeatsProvider(widget.args.trip.id)).value,
    );
    final plate = progress.trip.vehicle?.registrationNumber ?? '';
    final time = DateFormat('HH:mm', dateLocale(l10n)).format(
      // When the rider gets off, not when the bus reaches their pickup.
      ((progress.pickedUp ? progress.etaAt : null) ??
              progress.trip.scheduledArrivalAt ??
              progress.trip.scheduledDepartureAt)
          .toLocal(),
    );
    final from = booking.boardingStopName ?? progress.trip.originStopName;
    final to = booking.alightingStopName ?? progress.trip.destinationStopName;
    // Legacy multi-field share text kept for continuity; the share
    // URL is appended on its own line so recipients open the live
    // public tracker.
    final text =
        '${l10n.trackTripShareText('$from → $to', time, seat.contains('—') ? 'none' : seat, plate)}\n${link.url}';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _openShareSheet() async {
    final l10n = AppLocalizations.of(context);
    final bookingId = widget.args.booking.id;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s20,
            TroskySpacing.s8,
            TroskySpacing.s20,
            TroskySpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.trackTripShareSheetTitle,
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.trackTripShareSheetBody,
                style: TroskyTypography.body14Regular,
              ),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.trackTripShareMintCta,
                variant: TroskyButtonVariant.primary,
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  unawaited(_share());
                },
              ),
              const SizedBox(height: TroskySpacing.s8),
              Semantics(
                label: l10n.trackTripShareStopAction,
                button: true,
                child: TroskyButton(
                  label: l10n.trackTripShareStopAction,
                  variant: TroskyButtonVariant.danger,
                  onPressed: () async {
                    Navigator.of(sheetCtx).pop();
                    await _revoke(bookingId);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _revoke(String bookingId) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(bookingRepositoryProvider)
        .revokeShareLinks(bookingId);
    if (!mounted) return;
    if (result case Err()) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('share_trip_failed', const {'reason': 'revoke'}),
          );
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.trackTripShareFailedToast)));
      return;
    }
    await ref.read(shareTokenCacheProvider).remove(bookingId);
    ref.read(telemetryProvider).emit(TelemetryEvent('share_trip_revoked'));
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l10n.trackTripShareStoppedToast)));
  }

  Future<void> _openSos(BuildContext context) async {
    ref.read(telemetryProvider).emit(TelemetryEvent('track_trip_sos_tapped'));
    if (sosEnabled) {
      await context.pushNamed(
        AppRoute.sosAlert.name,
        extra: SosArgs(
          tripId: widget.args.trip.id,
          booking: widget.args.booking,
        ),
      );
      return;
    }
    // Fallback (prod until SOS_ENABLED=true): the original Call 191 sheet.
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s20,
            TroskySpacing.s8,
            TroskySpacing.s20,
            TroskySpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.trackTripSosTitle,
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.trackTripSosBody,
                style: TroskyTypography.body14Regular,
              ),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.trackTripSosCall,
                variant: TroskyButtonVariant.danger,
                onPressed: () async {
                  await launchUrl(Uri(scheme: 'tel', path: '191'));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _callDriver() async {
    final phone = ref.read(_progressProvider).trip.driver?.phoneNumber;
    if (phone == null) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('track_trip_call_driver_tapped'));
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  Future<void> _messageDriver() async {
    final phone = ref.read(_progressProvider).trip.driver?.phoneNumber;
    if (phone == null) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('track_trip_message_driver_tapped'));
    await launchUrl(Uri(scheme: 'sms', path: phone));
  }
}

String _statusLabel(AppLocalizations l10n, TrackStatus status) {
  final pickup = status.target == TrackTarget.pickup;
  final minutes = status.etaMinutes ?? 1;
  return switch (status.kind) {
    TrackStatusKind.boardingAtOrigin => l10n.trackTripStatusBoardingAtOrigin,
    TrackStatusKind.onTheWay =>
      pickup
          ? l10n.trackTripStatusOnTheWayToPickup
          : l10n.trackTripStatusOnTheWay,
    TrackStatusKind.arrivingIn =>
      pickup
          ? l10n.trackTripStatusPickupIn(minutes)
          : l10n.trackTripStatusArrivingIn(minutes),
    TrackStatusKind.atYourStop =>
      pickup ? l10n.trackTripStatusAtPickup : l10n.trackTripStatusAtYourStop,
    TrackStatusKind.paused => l10n.trackTripStatusPaused,
    TrackStatusKind.completed => l10n.trackTripStatusCompleted,
    TrackStatusKind.cancelled => l10n.trackTripStatusCancelled,
  };
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final TrackStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final label = _statusLabel(l10n, status);
    final time = status.etaAt == null
        ? null
        : l10n.trackTripEta(
            DateFormat(
              'HH:mm',
              dateLocale(l10n),
            ).format(status.etaAt!.toLocal()),
          );
    return Semantics(
      label: '$label${time == null ? '' : ', $time'}',
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: TroskyColors.navyDeep,
          borderRadius: BorderRadius.circular(TroskyRadii.full),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s16,
          vertical: TroskySpacing.s10,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: TroskyColors.amber,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: TroskySpacing.s8),
            Flexible(
              child: Text(
                label,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.white,
                ),
              ),
            ),
            if (time != null) ...[
              const SizedBox(width: TroskySpacing.s12),
              Text(
                time,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.whiteA55,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      // White under the amber, so the map doesn't show through the words.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.full),
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s12,
            vertical: TroskySpacing.s6,
          ),
          decoration: BoxDecoration(
            color: TroskyColors.amberA15,
            borderRadius: BorderRadius.circular(TroskyRadii.full),
          ),
          child: Text(
            message,
            style: TroskyTypography.body12SemiBoldH133.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _DestinationPin extends StatelessWidget {
  const _DestinationPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TroskyColors.green,
        borderRadius: BorderRadius.circular(TroskyRadii.full),
      ),
      padding: const EdgeInsets.all(TroskySpacing.s6),
      child: const Icon(Icons.location_on, color: TroskyColors.white, size: 20),
    );
  }
}

class _BusPin extends StatelessWidget {
  const _BusPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TroskyColors.green,
        borderRadius: BorderRadius.circular(TroskyRadii.full),
        boxShadow: const [
          BoxShadow(color: TroskyColors.navy, blurRadius: 6, spreadRadius: 1),
        ],
      ),
      padding: const EdgeInsets.all(TroskySpacing.s6),
      child: const Icon(
        Icons.directions_bus,
        color: TroskyColors.white,
        size: 20,
      ),
    );
  }
}

class _BottomCard extends StatelessWidget {
  const _BottomCard({
    required this.trip,
    required this.seat,
    required this.over,
    required this.liveFare,
    required this.ridersCount,
    required this.onShare,
    required this.onRate,
    required this.onClose,
    required this.onSos,
    required this.onCall,
    required this.onMessage,
  });

  final TripDetailResponse trip;
  final String seat;

  /// Where the trip is: once it is over, Share gives way to Rate or Done.
  final TrackStatusKind over;
  final double? liveFare;
  final int? ridersCount;
  final Future<void> Function() onShare;

  /// Null when rating is switched off.
  final Future<void> Function()? onRate;
  final Future<void> Function() onClose;
  final Future<void> Function() onSos;
  final Future<void> Function() onCall;
  final Future<void> Function() onMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final driver = trip.driver;
    final name = driver?.fullName ?? '';
    final plate = trip.vehicle?.registrationNumber ?? '';
    final vehicle = [
      if (plate.isNotEmpty) plate,
      if (trip.vehicle case final vehicle?) vehicleLabel(l10n, vehicle.type),
    ].join(' · ');
    final (actionLabel, action) = switch (over) {
      TrackStatusKind.completed when onRate != null => (
        l10n.trackTripRate,
        onRate!,
      ),
      _ when over.isOver => (l10n.trackTripDone, onClose),
      _ => (l10n.trackTripShare, onShare),
    };
    final fareLabel = liveFare == null
        ? '…'
        : moneyText('₵${liveFare!.toStringAsFixed(2)}');
    final ridersLabel = l10n.trackTripRidersOf(
      ridersCount ?? trip.ridersCount,
      trip.seatsTotal,
    );
    return Container(
      decoration: const BoxDecoration(
        color: TroskyColors.navyDeep,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s20,
        TroskySpacing.s12,
        TroskySpacing.s20,
        TroskySpacing.s16,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: TroskyColors.whiteA30,
                borderRadius: BorderRadius.circular(TroskyRadii.full),
              ),
            ),
            const SizedBox(height: TroskySpacing.s16),
            Row(
              children: [
                _DriverAvatar(name: name, photoUrl: driver?.avatarUrl),
                const SizedBox(width: TroskySpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: TroskyTypography.body16Regular.copyWith(
                          color: TroskyColors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        vehicle,
                        style: TroskyTypography.body13Regular.copyWith(
                          color: TroskyColors.whiteA55,
                        ),
                      ),
                    ],
                  ),
                ),
                _DarkIconButton(
                  icon: Icons.phone,
                  background: TroskyColors.green,
                  onPressed: driver?.phoneNumber == null ? null : onCall,
                  semanticsLabel: l10n.tripDetailsCallDriver,
                ),
                const SizedBox(width: TroskySpacing.s8),
                _DarkIconButton(
                  icon: Icons.chat_bubble_outline,
                  background: TroskyColors.whiteA10,
                  onPressed: driver?.phoneNumber == null ? null : onMessage,
                  semanticsLabel: l10n.tripDetailsMessageDriver,
                ),
              ],
            ),
            const SizedBox(height: TroskySpacing.s16),
            Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    label: l10n.trackTripLiveFare,
                    value: fareLabel,
                    valueColor: TroskyColors.amber,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s8),
                Expanded(
                  child: _InfoTile(
                    label: l10n.trackTripRiders,
                    value: ridersLabel,
                    valueColor: TroskyColors.white,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s8),
                Expanded(
                  child: _InfoTile(
                    label: l10n.trackTripSeat,
                    value: seat.contains('—')
                        ? '—'
                        : l10n.trackTripSeatValue(seat),
                    valueColor: TroskyColors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: TroskySpacing.s16),
            Row(
              children: [
                Expanded(
                  child: TroskyButton(
                    label: actionLabel,
                    variant: TroskyButtonVariant.outline,
                    onPressed: action,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s12),
                Expanded(
                  child: TroskyButton(
                    label: l10n.trackTripSos,
                    variant: TroskyButtonVariant.danger,
                    onPressed: onSos,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The driver's photo, so the rider can check who is at the wheel; their
/// initial without one, or when it doesn't load.
class _DriverAvatar extends StatelessWidget {
  const _DriverAvatar({required this.name, required this.photoUrl});

  final String name;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final initial = Text(
      name.isNotEmpty ? name.characters.first.toUpperCase() : '',
      style: TroskyTypography.heading20Bold.copyWith(color: TroskyColors.white),
    );
    final url = photoUrl;
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: 22,
        backgroundColor: TroskyColors.whiteA10,
        child: url == null || url.isEmpty
            ? initial
            : ClipOval(
                child: Image.network(
                  url,
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => initial,
                ),
              ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label, $value',
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: TroskyColors.whiteA10,
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
        ),
        padding: const EdgeInsets.all(TroskySpacing.s12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.whiteA55,
              ),
            ),
            const SizedBox(height: TroskySpacing.s4),
            Text(
              value,
              style: TroskyTypography.body16Regular.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkIconButton extends StatelessWidget {
  const _DarkIconButton({
    required this.icon,
    required this.background,
    required this.onPressed,
    required this.semanticsLabel,
  });

  final IconData icon;
  final Color background;
  final Future<void> Function()? onPressed;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed == null ? null : () => unawaited(onPressed!()),
          child: Semantics(
            button: true,
            enabled: onPressed != null,
            label: semanticsLabel,
            excludeSemantics: true,
            child: Icon(icon, color: TroskyColors.white, size: 20),
          ),
        ),
      ),
    );
  }
}
