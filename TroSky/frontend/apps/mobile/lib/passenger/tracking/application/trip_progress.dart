import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../domain/track_status.dart';
import '../domain/track_trip_args.dart';

part 'trip_progress.g.dart';

/// How often the tracking screen asks how the trip is going. The position
/// itself is live (`TripTrackingService`); its frames carry no trip status
/// (backend gap G48) and no ETA.
const Duration tripProgressEvery = Duration(seconds: 30);

/// Everything the tracking screen shows besides the bus's position.
@immutable
class TripProgress {
  const TripProgress({
    required this.booking,
    required this.trip,
    this.pickedUp = false,
    this.etaAt,
  });

  final BookingResponse booking;
  final TripDetailResponse trip;

  /// The rider is on board (a ticket was scanned), or the bus has gone past
  /// their pickup: from here on the drop-off matters.
  final bool pickedUp;

  /// When the bus reaches the rider's next stop ([target]).
  final DateTime? etaAt;

  /// The booking is asked for again and again, so its summary has the
  /// fresher status; [trip] was fetched once.
  TripStatus get tripStatus => booking.trip?.status ?? trip.status;

  TrackTarget get target => pickedUp ? TrackTarget.dropOff : TrackTarget.pickup;

  RiderJourney get journey => RiderJourney.of(booking, trip);

  StopResponse? get targetStop => pickedUp ? journey.dropOff : journey.pickup;

  TripProgress copyWith({
    BookingResponse? booking,
    TripDetailResponse? trip,
    bool? pickedUp,
    DateTime? Function()? etaAt,
  }) => TripProgress(
    booking: booking ?? this.booking,
    trip: trip ?? this.trip,
    pickedUp: pickedUp ?? this.pickedUp,
    etaAt: etaAt == null ? this.etaAt : etaAt(),
  );
}

/// Keeps [TripProgress] fresh for one booking. A request that fails leaves
/// what is known in place: an ETA is a time of day, so it stays usable.
@riverpod
class TripProgressController extends _$TripProgressController {
  bool _refreshing = false;
  LatLng? _bus;

  @override
  TripProgress build(TrackTripArgs args) => TripProgress(
    booking: args.booking,
    trip: args.trip,
    pickedUp: _passed(args.booking, args.trip),
  );

  bool _passed(BookingResponse booking, TripDetailResponse trip) {
    final status = booking.trip?.status ?? trip.status;
    final moving =
        status == TripStatus.inProgress || status == TripStatus.paused;
    return moving &&
        RiderJourney.of(booking, trip).pickupPassed(_bus, moving: moving);
  }

  /// The bus moved: it may have gone past the pickup.
  void busAt(LatLng position) {
    _bus = position;
    _checkPickup();
  }

  void _checkPickup({bool boarded = false}) {
    if (state.pickedUp) return;
    if (!boarded && !_passed(state.booking, state.trip)) return;
    // The old ETA was to the pickup.
    state = state.copyWith(pickedUp: true, etaAt: () => null);
  }

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await _refresh();
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _refresh() async {
    final id = state.booking.id;
    final (booking, tickets, trip) = await (
      ref.read(bookingRepositoryProvider).get(id),
      state.pickedUp
          ? Future.value(const Ok(<TicketResponse>[]))
          : ref.read(ticketRepositoryProvider).listForBooking(id),
      // Opened before the trip had loaded: its stops are needed once.
      state.trip.stops.isEmpty
          ? ref.read(routeRepositoryProvider).trip(state.trip.id)
          : Future.value(Ok(state.trip)),
    ).wait;
    if (!ref.mounted) return;
    state = state.copyWith(
      booking: booking.valueOrNull,
      trip: trip.valueOrNull,
    );
    _checkPickup(
      boarded: tickets.valueOrNull?.any((t) => t.validatedAt != null) ?? false,
    );
    if (_over) return;

    final stop = state.targetStop;
    // Without the stops an ETA would be to the end of the line.
    if (stop == null) return;
    final eta = await ref
        .read(trackingRepositoryProvider)
        .tripEta(state.trip.id, destinationStopId: stop.id);
    // Got on while it was being worked out: that answer is to the old stop.
    if (!ref.mounted || state.targetStop?.id != stop.id) return;
    switch (eta) {
      case Ok(:final value):
        state = state.copyWith(etaAt: () => value.etaAt);
      // The bus hasn't shared a position yet.
      case Err(failure: NotFoundFailure()):
        state = state.copyWith(etaAt: () => null);
      case Err():
        break;
    }
  }

  bool get _over => trackStatusFor(
    tripStatus: state.tripStatus,
    bookingStatus: state.booking.status,
    distanceToTargetMeters: double.infinity,
    now: DateTime.now(),
  ).kind.isOver;
}
