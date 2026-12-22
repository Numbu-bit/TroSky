import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';

/// What the amber chip at the top of the map says.
enum TrackStatusKind {
  boardingAtOrigin,

  /// On the road, but nobody can say yet how far away it is.
  onTheWay,
  arrivingIn,
  atYourStop,
  paused,
  completed,
  cancelled;

  /// Nothing left to follow.
  bool get isOver => this == completed || this == cancelled;
}

/// Which of the rider's own stops the bus is heading for.
enum TrackTarget { pickup, dropOff }

/// One pass of the status chip's state. The pure function
/// [trackStatusFor] produces it; the widget just renders.
class TrackStatus {
  const TrackStatus({
    required this.kind,
    this.target = TrackTarget.dropOff,
    this.etaMinutes,
    this.etaAt,
  });

  final TrackStatusKind kind;
  final TrackTarget target;

  /// Set only when [kind] is [TrackStatusKind.arrivingIn].
  final int? etaMinutes;

  /// Set only when [kind] is [TrackStatusKind.arrivingIn]; what time the
  /// ETA resolves to on the phone's clock.
  final DateTime? etaAt;
}

/// Rule (owner-signed for Step 17, extended in decision 60):
///   booking completed (the rider got off)  → completed
///   booking cancelled, expired or refunded → cancelled
///   trip.completed / trip.cancelled        → completed / cancelled
///   trip.paused                            → paused
///   trip.in_progress AND distance ≤ 100 m  → atYourStop
///   trip.in_progress AND an ETA            → arrivingIn(etaMinutes)
///   trip.in_progress without one           → onTheWay
///   trip.scheduled or boarding             → boardingAtOrigin (the chip
///     stays generic until the driver's app flips us into in_progress).
///
/// The distance and the ETA are to the rider's own stop ([target]). The
/// minutes count down from [etaAt], so they stay right between refreshes.
TrackStatus trackStatusFor({
  required TripStatus tripStatus,
  required double distanceToTargetMeters,
  required DateTime now,
  DateTime? etaAt,
  BookingStatus? bookingStatus,
  TrackTarget target = TrackTarget.dropOff,
}) {
  switch (bookingStatus) {
    case BookingStatus.completed:
      return const TrackStatus(kind: TrackStatusKind.completed);
    case BookingStatus.cancelled ||
        BookingStatus.expired ||
        BookingStatus.refundPending ||
        BookingStatus.refunded:
      return const TrackStatus(kind: TrackStatusKind.cancelled);
    case BookingStatus.awaitingAcceptance ||
        BookingStatus.pending ||
        BookingStatus.paymentPending ||
        BookingStatus.confirmed ||
        null:
      break;
  }
  switch (tripStatus) {
    case TripStatus.completed:
      return const TrackStatus(kind: TrackStatusKind.completed);
    case TripStatus.cancelled:
      return const TrackStatus(kind: TrackStatusKind.cancelled);
    case TripStatus.paused:
      return TrackStatus(kind: TrackStatusKind.paused, target: target);
    case TripStatus.inProgress:
      if (distanceToTargetMeters <= atStopMeters) {
        return TrackStatus(kind: TrackStatusKind.atYourStop, target: target);
      }
      if (etaAt == null) {
        return TrackStatus(kind: TrackStatusKind.onTheWay, target: target);
      }
      final seconds = etaAt.difference(now).inSeconds;
      return TrackStatus(
        kind: TrackStatusKind.arrivingIn,
        target: target,
        // Late already: "1 min", never zero or a negative number.
        etaMinutes: seconds <= 60 ? 1 : (seconds / 60).ceil(),
        etaAt: seconds <= 0 ? now : etaAt,
      );
    case TripStatus.scheduled:
    case TripStatus.boarding:
      // scheduled past departure sits under the same chip: the driver
      // hasn't started the trip yet from the app's point of view.
      return TrackStatus(
        kind: TrackStatusKind.boardingAtOrigin,
        target: target,
      );
  }
}

/// This close to a stop counts as being there.
const double atStopMeters = 100;

/// A position older than this is shown with its age.
const Duration positionStaleAfter = Duration(seconds: 90);

const Distance _distance = Distance();

/// The part of [trip]'s route the rider travels, and the stops between.
@immutable
class RiderJourney {
  const RiderJourney._(this.stops, this._from, this._to);

  factory RiderJourney.of(BookingResponse booking, TripDetailResponse trip) {
    final stops = trip.stops;
    if (stops.isEmpty) return const RiderJourney._([], 0, 0);
    int indexOf(String? id, int otherwise) {
      final i = id == null ? -1 : stops.indexWhere((s) => s.id == id);
      return i < 0 ? otherwise : i;
    }

    final from = indexOf(booking.originStopId ?? trip.originStopId, 0);
    var to = indexOf(
      booking.destinationStopId ?? trip.destinationStopId,
      stops.length - 1,
    );
    if (to <= from) to = stops.length - 1;
    return RiderJourney._(stops, from, to);
  }

  /// The whole route, first stop first; empty until the trip has loaded.
  final List<StopResponse> stops;
  final int _from;
  final int _to;

  StopResponse? get pickup => stops.isEmpty ? null : stops[_from];
  StopResponse? get dropOff => stops.isEmpty ? null : stops[_to];

  /// Whether the bus at [bus] has gone past the pickup: the stop nearest to
  /// it comes after the pickup. A rider who boards at the first stop has no
  /// wait once the trip is moving. Not known until the stops have loaded.
  bool pickupPassed(LatLng? bus, {required bool moving}) {
    if (stops.isEmpty) return false;
    if (_from == 0 && moving) return true;
    if (bus == null) return false;
    var nearest = 0;
    var best = double.infinity;
    for (final (i, stop) in stops.indexed) {
      final d = metersBetween(bus, stop.position);
      if (d < best) (nearest, best) = (i, d);
    }
    return nearest > _from;
  }
}

extension StopPosition on StopResponse {
  LatLng get position => LatLng(latitude, longitude);
}

double metersBetween(LatLng a, LatLng b) => _distance(a, b);
