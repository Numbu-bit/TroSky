// The driver's side of a trip, field for field as in
// backend/app/schemas/{trip,acceptance,driver,ticket,tracking,feedback}.py
// and the routes in backend/app/api/v1/{drivers,driver_trips}.py.
//
// Passenger names and (masked) phone numbers in these responses are PII:
// never log them or send them to telemetry.

import 'package:freezed_annotation/freezed_annotation.dart';

import 'booking_dto.dart' show BookingStatus;
import 'json_decimal.dart';
import 'payment_dto.dart' show PaymentChannel;
import 'route_dto.dart' show TripStatus;

part 'driver_trip_dto.freezed.dart';
part 'driver_trip_dto.g.dart';

/// `AssignmentResponse` (backend/app/models/trips.py): the assigned
/// driver's answer to a trip.
@JsonEnum()
enum TripAnswer { pending, accepted, declined }

/// `AlightedHow` (backend/app/models/bookings.py).
@JsonEnum()
enum AlightedHow { driver, admin, arrival }

/// `EarningsSummaryResponse.period` and the `period` query parameter.
@JsonEnum()
enum EarningsPeriod { day, week, month }

/// `DriverRegisterRequest` for `POST /drivers/me` (D-01). Any signed-in
/// account may send it: it adds the driver role, status `pending`.
@freezed
abstract class DriverRegisterRequest with _$DriverRegisterRequest {
  const factory DriverRegisterRequest({
    required String licenseNumber,
    @JsonKey(toJson: _dateOnly) required DateTime licenseExpiry,
    String? licenseClass,
    int? yearsOfExperience,
  }) = _DriverRegisterRequest;

  factory DriverRegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$DriverRegisterRequestFromJson(json);
}

/// `TripSummaryResponse`: a trip as `GET /drivers/me/trips` lists it.
@freezed
abstract class DriverTripSummary with _$DriverTripSummary {
  const factory DriverTripSummary({
    required String tripId,
    required String routeId,
    required String routeName,
    required String originStopName,
    required String destinationStopName,
    required DateTime scheduledDepartureAt,
    DateTime? scheduledArrivalAt,
    @JsonKey(unknownEnumValue: TripStatus.scheduled) required TripStatus status,
    String? vehicleId,
    String? vehicleRegistrationNumber,
    required int seatsTotal,

    /// Paid seats on the manifest, including passengers who got off.
    required int seatsBooked,

    /// Tickets scanned so far.
    required int boardedCount,

    /// The driver's answer; null when no driver is assigned.
    @JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer? driverResponse,
  }) = _DriverTripSummary;

  factory DriverTripSummary.fromJson(Map<String, dynamic> json) =>
      _$DriverTripSummaryFromJson(json);
}

/// `TripResponse`, returned by start / pause / resume / end.
@freezed
abstract class TripStateResponse with _$TripStateResponse {
  const factory TripStateResponse({
    required String id,
    required String routeId,
    String? routeScheduleId,
    required DateTime scheduledDepartureAt,
    DateTime? scheduledArrivalAt,
    DateTime? actualDepartureAt,
    DateTime? actualArrivalAt,
    @JsonKey(unknownEnumValue: TripStatus.scheduled) required TripStatus status,
    @JsonKey(fromJson: decimalString) required String fareAmount,
    required DateTime createdAt,
  }) = _TripStateResponse;

  factory TripStateResponse.fromJson(Map<String, dynamic> json) =>
      _$TripStateResponseFromJson(json);
}

/// `TripAnswerResponse`, from accepting or declining a trip.
@freezed
abstract class TripAnswerResponse with _$TripAnswerResponse {
  const factory TripAnswerResponse({
    required String tripId,
    required String driverId,
    @JsonKey(unknownEnumValue: TripAnswer.pending) required TripAnswer response,
    DateTime? respondedAt,
    String? responseReason,

    /// False once declined: the trip has no driver.
    required bool isActive,
  }) = _TripAnswerResponse;

  factory TripAnswerResponse.fromJson(Map<String, dynamic> json) =>
      _$TripAnswerResponseFromJson(json);
}

/// `BookingRequestResponse`: a booking waiting for this driver to accept
/// or decline it (D-13). Unanswered at [expiresAt], it goes to another
/// vehicle.
@freezed
abstract class BookingRequestResponse with _$BookingRequestResponse {
  const factory BookingRequestResponse({
    required String offerId,
    required String bookingId,
    required String bookingReference,
    required String tripId,
    required DateTime tripDepartureAt,
    String? driverId,
    required DateTime expiresAt,
    required int secondsLeft,
    required int passengerCount,
    String? passengerName,
    required List<String> seatNumbers,
    String? originStopId,

    /// Null: from the route's first stop.
    String? originStopName,
    String? destinationStopId,

    /// Null: to the route's last stop.
    String? destinationStopName,
    @JsonKey(fromJson: decimalString) required String fareAmount,

    /// 1 on the trip the passenger chose; 2 or more once moved.
    required int attempt,

    /// The driver's share, an estimate until the ride ends.
    @JsonKey(fromJson: decimalString) required String driverEarning,
    @JsonKey(fromJson: decimalStringOrNull) String? distanceKm,
    int? durationMinutes,

    /// How drivers rated whoever booked, on average; null: not rated yet.
    @JsonKey(fromJson: decimalStringOrNull) String? passengerRating,
    @Default(0) int passengerRatingCount,
  }) = _BookingRequestResponse;

  factory BookingRequestResponse.fromJson(Map<String, dynamic> json) =>
      _$BookingRequestResponseFromJson(json);
}

/// `DeclineRequest`: why a trip or booking is turned down (3–500 chars).
@freezed
abstract class DeclineRequest with _$DeclineRequest {
  const factory DeclineRequest({required String reason}) = _DeclineRequest;

  factory DeclineRequest.fromJson(Map<String, dynamic> json) =>
      _$DeclineRequestFromJson(json);
}

/// `PauseTripRequest`.
@freezed
abstract class PauseTripRequest with _$PauseTripRequest {
  const factory PauseTripRequest({String? reason}) = _PauseTripRequest;

  factory PauseTripRequest.fromJson(Map<String, dynamic> json) =>
      _$PauseTripRequestFromJson(json);
}

/// `DriverAvailabilityRequest` for `PUT /drivers/me/availability`.
@freezed
abstract class DriverAvailabilityRequest with _$DriverAvailabilityRequest {
  const factory DriverAvailabilityRequest({required bool online}) =
      _DriverAvailabilityRequest;

  factory DriverAvailabilityRequest.fromJson(Map<String, dynamic> json) =>
      _$DriverAvailabilityRequestFromJson(json);
}

/// `DriverAvailabilityResponse`: the switch as the server now has it.
/// Going offline is refused with 409 `PASSENGERS_ON_BOARD` while a trip
/// runs or anyone is still aboard; going online with 403
/// `DRIVER_NOT_APPROVED` before approval.
@freezed
abstract class DriverAvailabilityResponse with _$DriverAvailabilityResponse {
  const factory DriverAvailabilityResponse({
    required bool online,
    DateTime? changedAt,
  }) = _DriverAvailabilityResponse;

  factory DriverAvailabilityResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverAvailabilityResponseFromJson(json);
}

/// `BoardingCodeResponse` for `GET /driver-trips/{id}/boarding-code`: the
/// QR passengers scan to board. A bearer secret for about a minute: show
/// it, never log or store it. Fetch a new one after
/// [refreshAfterSeconds]; it stops working at [expiresAt].
@freezed
abstract class BoardingCodeResponse with _$BoardingCodeResponse {
  const factory BoardingCodeResponse({
    required String code,
    required DateTime expiresAt,
    required int refreshAfterSeconds,
  }) = _BoardingCodeResponse;

  const BoardingCodeResponse._();

  /// The code stays out of logs and error reports.
  @override
  String toString() =>
      'BoardingCodeResponse(expiresAt: $expiresAt, '
      'refreshAfterSeconds: $refreshAfterSeconds)';

  factory BoardingCodeResponse.fromJson(Map<String, dynamic> json) =>
      _$BoardingCodeResponseFromJson(json);
}

/// `EndTripRequest`: where the trip ended, both coordinates or neither.
@freezed
abstract class EndTripRequest with _$EndTripRequest {
  const factory EndTripRequest({
    @JsonKey(toJson: _coordinate) double? latitude,
    @JsonKey(toJson: _coordinate) double? longitude,
  }) = _EndTripRequest;

  factory EndTripRequest.fromJson(Map<String, dynamic> json) =>
      _$EndTripRequestFromJson(json);
}

/// `LocationPingRequest` for `POST /driver-trips/{id}/location` (30 a
/// minute at most). Coordinates are location data: never log them.
@freezed
abstract class LocationPingRequest with _$LocationPingRequest {
  const factory LocationPingRequest({
    required double latitude,
    required double longitude,
    @JsonKey(toJson: _twoPlaces) double? speedKmh,
    @JsonKey(toJson: _twoPlaces) double? headingDegrees,
    @JsonKey(toJson: _twoPlaces) double? accuracyMeters,
    @JsonKey(toJson: _utc) DateTime? recordedAt,
  }) = _LocationPingRequest;

  factory LocationPingRequest.fromJson(Map<String, dynamic> json) =>
      _$LocationPingRequestFromJson(json);
}

/// `ValidateTicketRequest`: the scanned QR token, or the reference typed
/// in when the code can't be scanned. Exactly one; use the named
/// constructors. The QR token is bearer-like: never log it.
@freezed
abstract class ValidateTicketRequest with _$ValidateTicketRequest {
  const factory ValidateTicketRequest({
    String? qrToken,
    String? ticketReference,
  }) = _ValidateTicketRequest;

  const ValidateTicketRequest._();

  /// The token stays out of logs and error reports.
  @override
  String toString() =>
      'ValidateTicketRequest(scanned: ${qrToken != null}, '
      'typed: ${ticketReference != null})';

  factory ValidateTicketRequest.scanned(String qrToken) =>
      ValidateTicketRequest(qrToken: qrToken);

  factory ValidateTicketRequest.typed(String ticketReference) =>
      ValidateTicketRequest(ticketReference: ticketReference.trim());

  factory ValidateTicketRequest.fromJson(Map<String, dynamic> json) =>
      _$ValidateTicketRequestFromJson(json);
}

/// `cash_status` on the manifest: the driver still has to take it, has it,
/// or said it never came. Unanswered when the trip ends, it counts as
/// [received].
@JsonEnum(fieldRename: FieldRename.snake)
enum CashStatus { due, received, notReceived }

/// `ManifestEntryResponse`: one passenger on the trip, in pickup order.
@freezed
abstract class ManifestEntryResponse with _$ManifestEntryResponse {
  const factory ManifestEntryResponse({
    required String ticketId,

    /// Who to mark off with `.../passengers/{id}/alight`.
    required String bookingPassengerId,
    required String bookingReference,
    required String seatId,
    required String seatLabel,
    required String passengerFullName,

    /// What the driver calls them by, through the app, and answers for their
    /// cash by. Null in a list the phone saved before the app knew it.
    String? bookingId,

    /// Whether the driver may call them now.
    @Default(false) bool canCall,
    required String pickupStopName,
    required String dropoffStopName,
    required bool boarded,
    DateTime? boardedAt,

    /// Null: still aboard (or not yet boarded).
    DateTime? alightedAt,

    /// Their ride is over and the driver hasn't rated them for it yet.
    @Default(false) bool canRate,

    /// What the whole booking owes in cash, not each seat; null when it was
    /// paid in the app.
    @JsonKey(fromJson: decimalStringOrNull) String? cashAmount,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    CashStatus? cashStatus,
  }) = _ManifestEntryResponse;

  factory ManifestEntryResponse.fromJson(Map<String, dynamic> json) =>
      _$ManifestEntryResponseFromJson(json);
}

/// `CashRecordedResponse`, from saying whether a booking's cash came.
@freezed
abstract class CashAnswerResponse with _$CashAnswerResponse {
  const factory CashAnswerResponse({
    required String bookingId,
    @JsonKey(fromJson: decimalString) required String amount,
    required bool received,
  }) = _CashAnswerResponse;

  factory CashAnswerResponse.fromJson(Map<String, dynamic> json) =>
      _$CashAnswerResponseFromJson(json);
}

/// `AlightResponse`, from marking a passenger off.
@freezed
abstract class AlightResponse with _$AlightResponse {
  const factory AlightResponse({
    required String bookingPassengerId,
    required String bookingId,
    DateTime? alightedAt,
    String? alightedStopId,
    @JsonKey(unknownEnumValue: AlightedHow.driver) AlightedHow? alightedHow,
    @JsonKey(unknownEnumValue: BookingStatus.confirmed)
    required BookingStatus bookingStatus,
  }) = _AlightResponse;

  factory AlightResponse.fromJson(Map<String, dynamic> json) =>
      _$AlightResponseFromJson(json);
}

/// `NoShowResponse`: the vehicle came and the passenger wasn't there. They
/// aren't refunded; the booking goes to the next vehicle, or, with no
/// moves left, is cancelled after a few minutes.
@freezed
abstract class NoShowResponse with _$NoShowResponse {
  const factory NoShowResponse({
    required String bookingPassengerId,
    required String bookingId,

    @JsonKey(unknownEnumValue: BookingStatus.confirmed)
    required BookingStatus bookingStatus,
    required bool movedToNextVehicle,
    required bool awaitingNextVehicle,
  }) = _NoShowResponse;

  factory NoShowResponse.fromJson(Map<String, dynamic> json) =>
      _$NoShowResponseFromJson(json);
}

/// `RatePassengerRequest`: 1 to 5, and an optional comment (500 at most).
@freezed
abstract class RatePassengerRequest with _$RatePassengerRequest {
  const factory RatePassengerRequest({required int score, String? comment}) =
      _RatePassengerRequest;

  factory RatePassengerRequest.fromJson(Map<String, dynamic> json) =>
      _$RatePassengerRequestFromJson(json);
}

/// `MyPerformanceResponse`: how the driver answers requests and keeps
/// the trips they take. Rates are per cent, null with nothing to go by.
@freezed
abstract class DriverPerformanceResponse with _$DriverPerformanceResponse {
  const factory DriverPerformanceResponse({
    required int days,
    required int requestsReceived,
    required int requestsAccepted,
    int? acceptanceRate,
    required int tripsAccepted,
    required int tripsCancelled,
    int? cancellationRate,
  }) = _DriverPerformanceResponse;

  factory DriverPerformanceResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverPerformanceResponseFromJson(json);
}

/// `EarningsBucketResponse`: one day, week (from Monday) or month.
@freezed
abstract class EarningsBucketResponse with _$EarningsBucketResponse {
  const factory EarningsBucketResponse({
    required DateTime start,
    @JsonKey(fromJson: decimalString) required String total,
    required int tripsCount,
  }) = _EarningsBucketResponse;

  factory EarningsBucketResponse.fromJson(Map<String, dynamic> json) =>
      _$EarningsBucketResponseFromJson(json);
}

/// `EarningsSummaryResponse` from `GET /drivers/me/earnings`.
@freezed
abstract class EarningsSummaryResponse with _$EarningsSummaryResponse {
  const factory EarningsSummaryResponse({
    @JsonKey(unknownEnumValue: EarningsPeriod.week)
    required EarningsPeriod period,
    required String currency,
    @JsonKey(fromJson: decimalString) required String total,
    required int tripsCount,

    /// Withdrawals requested but not yet paid out.
    @JsonKey(fromJson: decimalString) required String pendingWithdrawalsTotal,
    required List<EarningsBucketResponse> buckets,
  }) = _EarningsSummaryResponse;

  factory EarningsSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$EarningsSummaryResponseFromJson(json);
}

/// `EarningsTripResponse` from `GET /drivers/me/earnings/trips`.
@freezed
abstract class EarningsTripResponse with _$EarningsTripResponse {
  const factory EarningsTripResponse({
    required String tripId,
    required String routeName,
    required String originStopName,
    required String destinationStopName,
    required DateTime departureAt,
    required int passengers,
    @JsonKey(fromJson: decimalString) required String amount,
  }) = _EarningsTripResponse;

  factory EarningsTripResponse.fromJson(Map<String, dynamic> json) =>
      _$EarningsTripResponseFromJson(json);
}

/// `DriverRatingSummaryResponse` from `GET /drivers/me/rating-summary`.
/// Averages are 1–5, null until rated.
@freezed
abstract class DriverRatingSummaryResponse with _$DriverRatingSummaryResponse {
  const factory DriverRatingSummaryResponse({
    required String driverId,
    @JsonKey(fromJson: decimalStringOrNull) String? averageScore,
    required int ratingCount,

    /// Per-aspect averages (D-10's rating bars); null until rated.
    @JsonKey(fromJson: decimalStringOrNull) String? safetyAverage,
    @JsonKey(fromJson: decimalStringOrNull) String? cleanlinessAverage,
    @JsonKey(fromJson: decimalStringOrNull) String? professionalismAverage,
    @JsonKey(fromJson: decimalStringOrNull) String? timelinessAverage,
  }) = _DriverRatingSummaryResponse;

  factory DriverRatingSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverRatingSummaryResponseFromJson(json);
}

/// A `date` query or body value: YYYY-MM-DD, no time.
String dateOnly(DateTime day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

String _dateOnly(DateTime day) => dateOnly(day);

/// Decimal(9, 6) coordinates, sent as strings so no float noise reaches
/// the backend's `max_digits` check.
String? _coordinate(double? value) => value?.toStringAsFixed(6);

/// Decimal(_, 2) measurements.
String? _twoPlaces(double? value) => value?.toStringAsFixed(2);

String? _utc(DateTime? value) => value?.toUtc().toIso8601String();

/// `ChannelTotalResponse`: what one payment channel brought in on a trip.
@freezed
abstract class ChannelTotalResponse with _$ChannelTotalResponse {
  const factory ChannelTotalResponse({
    @JsonKey(unknownEnumValue: PaymentChannel.card)
    required PaymentChannel channel,
    required int passengers,
    @JsonKey(fromJson: decimalString) required String amount,
  }) = _ChannelTotalResponse;

  factory ChannelTotalResponse.fromJson(Map<String, dynamic> json) =>
      _$ChannelTotalResponseFromJson(json);
}

/// `SeatReceiptResponse`: one paid seat on a trip (D7). The fare excludes
/// anything charged on top. The passenger's name is PII: never log it.
@freezed
abstract class SeatReceiptResponse with _$SeatReceiptResponse {
  const factory SeatReceiptResponse({
    required String bookingReference,
    required String passengerName,
    required String seatLabel,
    @JsonKey(fromJson: decimalString) required String amount,
    @JsonKey(unknownEnumValue: PaymentChannel.card)
    required PaymentChannel channel,
    DateTime? paidAt,
  }) = _SeatReceiptResponse;

  factory SeatReceiptResponse.fromJson(Map<String, dynamic> json) =>
      _$SeatReceiptResponseFromJson(json);
}

/// `TripPaymentsResponse` from `GET /driver-trips/{trip_id}/payments`:
/// what a trip's passengers paid, per channel and per seat (D7).
@freezed
abstract class TripPaymentsResponse with _$TripPaymentsResponse {
  const factory TripPaymentsResponse({
    required String tripId,
    required String currency,

    /// The listed fare for the whole route; riders on part of it pay less.
    @JsonKey(fromJson: decimalString) required String farePerSeat,

    /// Fares paid for this trip, anything charged on top excluded.
    @JsonKey(fromJson: decimalString) required String totalCollected,
    required List<ChannelTotalResponse> byChannel,
    required List<SeatReceiptResponse> receipts,
  }) = _TripPaymentsResponse;

  factory TripPaymentsResponse.fromJson(Map<String, dynamic> json) =>
      _$TripPaymentsResponseFromJson(json);
}
