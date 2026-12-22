// The waiting list for full vehicles (`/waiting-list`) and rides asked for
// that TroSky doesn't run (`/route-requests`). Plain classes matching
// backend/app/schemas/demand.py.

/// Where a place on the waiting list stands. The list only holds the first
/// two; the others are how it ended.
enum WaitingStatus {
  waiting('waiting'),

  /// A seat is free and it is their turn, until `offerExpiresAt`.
  offered('offered'),
  booked('booked'),
  left('left'),
  expired('expired');

  const WaitingStatus(this.wire);
  final String wire;

  static WaitingStatus fromWire(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => waiting);
}

/// The trip with a free seat, while it is someone's turn.
class OfferedTripResponse {
  const OfferedTripResponse({
    required this.tripId,
    required this.routeName,
    required this.scheduledDepartureAt,
    required this.availableSeats,
  });

  factory OfferedTripResponse.fromJson(Map<String, dynamic> json) =>
      OfferedTripResponse(
        tripId: json['trip_id'] as String,
        routeName: json['route_name'] as String,
        scheduledDepartureAt: DateTime.parse(
          json['scheduled_departure_at'] as String,
        ),
        availableSeats: json['available_seats'] as int,
      );

  final String tripId;
  final String routeName;
  final DateTime scheduledDepartureAt;
  final int availableSeats;
}

/// One place on the waiting list.
class WaitingListEntryResponse {
  const WaitingListEntryResponse({
    required this.id,
    required this.status,
    required this.originStopId,
    required this.originStopName,
    required this.destinationStopId,
    required this.destinationStopName,
    required this.travelDate,
    required this.wantedFrom,
    required this.wantedUntil,
    required this.seats,
    required this.peopleAhead,
    this.offeredTrip,
    this.offerExpiresAt,
  });

  factory WaitingListEntryResponse.fromJson(Map<String, dynamic> json) =>
      WaitingListEntryResponse(
        id: json['id'] as String,
        status: WaitingStatus.fromWire(json['status'] as String),
        originStopId: json['origin_stop_id'] as String,
        originStopName: json['origin_stop_name'] as String,
        destinationStopId: json['destination_stop_id'] as String,
        destinationStopName: json['destination_stop_name'] as String,
        travelDate: json['travel_date'] as String,
        wantedFrom: DateTime.parse(json['wanted_from'] as String),
        wantedUntil: DateTime.parse(json['wanted_until'] as String),
        seats: json['seats'] as int,
        peopleAhead: json['people_ahead'] as int,
        offeredTrip: json['offered_trip'] == null
            ? null
            : OfferedTripResponse.fromJson(
                (json['offered_trip'] as Map).cast<String, dynamic>(),
              ),
        offerExpiresAt: json['offer_expires_at'] == null
            ? null
            : DateTime.parse(json['offer_expires_at'] as String),
      );

  final String id;
  final WaitingStatus status;
  final String originStopId;
  final String originStopName;
  final String destinationStopId;
  final String destinationStopName;

  /// `2026-12-24`, the day in Ghana.
  final String travelDate;
  final DateTime wantedFrom;
  final DateTime wantedUntil;
  final int seats;
  final int peopleAhead;
  final OfferedTripResponse? offeredTrip;
  final DateTime? offerExpiresAt;
}

/// `POST /waiting-list`. Times are Ghana's; the whole day if left out.
class JoinWaitingListRequest {
  const JoinWaitingListRequest({
    required this.originStopId,
    required this.destinationStopId,
    required this.travelDate,
    this.departureAfter,
    this.seats = 1,
  });

  final String originStopId;
  final String destinationStopId;

  /// `2026-12-24`.
  final String travelDate;

  /// `09:30`.
  final String? departureAfter;
  final int seats;

  Map<String, dynamic> toJson() => {
    'origin_stop_id': originStopId,
    'destination_stop_id': destinationStopId,
    'travel_date': travelDate,
    'departure_after': ?departureAfter,
    'seats': seats,
  };
}

/// What the team decided about a ride someone asked for.
enum RouteRequestStatus {
  open('open'),
  planned('planned'),
  added('added'),
  declined('declined');

  const RouteRequestStatus(this.wire);
  final String wire;

  static RouteRequestStatus fromWire(String value) =>
      values.firstWhere((s) => s.wire == value, orElse: () => open);
}

class RouteRequestResponse {
  const RouteRequestResponse({
    required this.id,
    required this.originName,
    required this.destinationName,
    required this.status,
    this.note,
  });

  factory RouteRequestResponse.fromJson(Map<String, dynamic> json) =>
      RouteRequestResponse(
        id: json['id'] as String,
        originName: json['origin_name'] as String,
        destinationName: json['destination_name'] as String,
        status: RouteRequestStatus.fromWire(json['status'] as String),
        note: json['note'] as String?,
      );

  final String id;
  final String originName;
  final String destinationName;
  final RouteRequestStatus status;
  final String? note;
}

/// `POST /route-requests`: names of 2 to 120 characters, a note up to 300.
class RouteRequestCreateRequest {
  const RouteRequestCreateRequest({
    required this.originName,
    required this.destinationName,
    this.note,
  });

  final String originName;
  final String destinationName;
  final String? note;

  Map<String, dynamic> toJson() => {
    'origin_name': originName,
    'destination_name': destinationName,
    'note': ?note,
  };
}
