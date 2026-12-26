// Seats and bookings, field for field as in backend/app/schemas/trip.py
// (seats) and backend/app/schemas/booking.py.

import 'package:freezed_annotation/freezed_annotation.dart';

import 'json_decimal.dart';
import 'payment_dto.dart' show PaymentChannel, PaymentStatus;
import 'route_dto.dart';

part 'booking_dto.freezed.dart';
part 'booking_dto.g.dart';

/// `SeatType` (backend/app/models/vehicles.py). A type added later reads as
/// [standard].
@JsonEnum()
enum SeatType { standard, vip, window, aisle }

/// `SeatZone` (backend/app/models/vehicles.py): the half of a vehicle a
/// ride chooses its seat from, short rides the front (near the door), long
/// ones the back.
@JsonEnum()
enum SeatZone { front, back }

/// `TripSeatResponse`: one seat of the trip's vehicle and whether it is
/// free (no held or confirmed reservation).
@freezed
abstract class TripSeatResponse with _$TripSeatResponse {
  const factory TripSeatResponse({
    required String id,
    required String seatNumber,
    required int rowNumber,
    required int columnNumber,
    @JsonKey(unknownEnumValue: SeatType.standard) required SeatType seatType,
    required bool isAvailable,

    /// Free, and in this ride's zone unless that zone is full. Null from an
    /// older backend: any free seat.
    bool? isSelectable,
  }) = _TripSeatResponse;

  factory TripSeatResponse.fromJson(Map<String, dynamic> json) =>
      _$TripSeatResponseFromJson(json);
}

/// `TripSeatsResponse` from `GET /trips/{id}/seats`. Its price comes from
/// `GET /trips/{id}/fare-quote`.
@freezed
abstract class TripSeatsResponse with _$TripSeatsResponse {
  const factory TripSeatsResponse({
    required String tripId,
    required String vehicleId,
    required int totalSeats,
    required int availableSeats,

    /// Where this ride chooses from; null when the request gave no stops.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    SeatZone? passengerZone,
    required List<TripSeatResponse> seats,
  }) = _TripSeatsResponse;

  factory TripSeatsResponse.fromJson(Map<String, dynamic> json) =>
      _$TripSeatsResponseFromJson(json);
}

/// `PassengerInput`: who sits in one seat.
@freezed
abstract class PassengerInput with _$PassengerInput {
  const factory PassengerInput({
    required String seatId,
    required String fullName,
    String? phoneNumber,
  }) = _PassengerInput;

  factory PassengerInput.fromJson(Map<String, dynamic> json) =>
      _$PassengerInputFromJson(json);
}

/// `BookingCreateRequest` for `POST /bookings`: 1 to 10 passengers, one
/// seat each. The pickup is [originStopId] when the passenger chose a stop,
/// else the phone's position (both coordinates or neither).
@freezed
abstract class BookingCreateRequest with _$BookingCreateRequest {
  const factory BookingCreateRequest({
    required String tripId,
    required List<PassengerInput> passengers,
    String? originStopId,
    String? destinationStopId,
    double? pickupLatitude,
    double? pickupLongitude,
  }) = _BookingCreateRequest;

  factory BookingCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$BookingCreateRequestFromJson(json);
}

/// `BookingStatus` (backend/app/models/bookings.py). A new booking is
/// [awaitingAcceptance]: it holds its seats until the trip's driver (or an
/// admin) answers, by `expires_at`, and can't be paid for yet. Accepted, it
/// is [pending] (or [paymentPending] once payment started), with a new
/// `expires_at` to pay by.
@JsonEnum(fieldRename: FieldRename.snake)
enum BookingStatus {
  awaitingAcceptance,
  pending,
  paymentPending,
  confirmed,
  cancelled,
  expired,
  completed,
  refundPending,
  refunded,
}

/// Why a booking was cancelled: the four options P-16 shows, plus a
/// future `other` catch-all. Serialised as snake_case for the backend's
/// `reason` field (planned G37 enum uses the same convention as every
/// other TroSky enum). Add new values only after the backend adds them.
@JsonEnum(fieldRename: FieldRename.snake)
enum CancelReason { changeOfPlans, foundAnotherRide, departureTime, other }

/// Who cancelled a booking, as the backend will return on G37. The app
/// infers it from status until the field lands (see
/// `cancelledByFromStatus`). `system` covers the `expired` case.
@JsonEnum(fieldRename: FieldRename.snake)
enum CancelledBy { user, trosky, system }

/// Infer `cancelled_by` from a cancelled/expired booking's status when
/// the backend has not yet sent the field (G37). Paid-then-cancelled
/// bookings land in `refundPending`; the status alone can't tell who
/// cancelled, so the app assumes the passenger — admin-initiated
/// cancels are rare on staging today.
// TODO(G37): remove once BookingResponse.cancelledBy is populated.
CancelledBy? cancelledByFromStatus(BookingStatus status) => switch (status) {
  BookingStatus.cancelled || BookingStatus.refundPending => CancelledBy.user,
  BookingStatus.expired => CancelledBy.system,
  _ => null,
};

@freezed
abstract class BookingPassengerResponse with _$BookingPassengerResponse {
  const factory BookingPassengerResponse({
    required String id,
    required String seatId,
    required String fullName,
    String? phoneNumber,
  }) = _BookingPassengerResponse;

  factory BookingPassengerResponse.fromJson(Map<String, dynamic> json) =>
      _$BookingPassengerResponseFromJson(json);
}

/// `BookingTripSummaryResponse`: enough of the trip for a booking card.
@freezed
abstract class BookingTripSummaryResponse with _$BookingTripSummaryResponse {
  const factory BookingTripSummaryResponse({
    required DateTime scheduledDepartureAt,
    required String routeName,
    required String originStopName,
    required String destinationStopName,
    @JsonKey(unknownEnumValue: TripStatus.scheduled) required TripStatus status,
    String? vehicleRegistrationNumber,
  }) = _BookingTripSummaryResponse;

  factory BookingTripSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$BookingTripSummaryResponseFromJson(json);
}

/// `BookingSummaryResponse` from `GET /bookings/summary` (G25): the Trip
/// History card for one month.
@freezed
abstract class BookingSummaryResponse with _$BookingSummaryResponse {
  const factory BookingSummaryResponse({
    /// "2026-10".
    required String month,
    required String currency,

    /// Paid trips departing that month.
    required int tripsCount,

    /// What they cost, fees included.
    @JsonKey(fromJson: decimalString) required String totalSpent,
    @JsonKey(fromJson: decimalString) required String averageFare,

    /// What sharing saved: the unshared price less the fare paid.
    @JsonKey(fromJson: decimalString) required String totalSaved,
  }) = _BookingSummaryResponse;

  factory BookingSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$BookingSummaryResponseFromJson(json);
}

/// `BookingResponse`. Money stays exactly as sent ("16.50").
@freezed
abstract class BookingResponse with _$BookingResponse {
  const factory BookingResponse({
    required String id,
    required String bookingReference,
    required String tripId,
    @JsonKey(unknownEnumValue: BookingStatus.pending)
    required BookingStatus status,
    required int passengerCount,
    String? originStopId,
    String? destinationStopId,
    @JsonKey(fromJson: decimalString) required String fareAmount,
    @JsonKey(fromJson: decimalString) required String platformFee,
    @JsonKey(fromJson: decimalString) required String totalAmount,

    /// What paying in the app (MoMo, card, wallet) takes off.
    @Default('0.00') @JsonKey(fromJson: decimalString) String digitalDiscount,

    /// What was taken off, in [totalAmount] already; 0 for cash and until
    /// it is paid.
    @Default('0.00') @JsonKey(fromJson: decimalString) String discountAmount,

    /// How the latest payment was made, null before one. A later channel
    /// reads as null too.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    PaymentChannel? paymentChannel,

    /// Where that payment stands: cash stays [PaymentStatus.pending] until
    /// the driver has it.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    PaymentStatus? paymentStatus,

    /// What the driver collects: less than [totalAmount] when part of a
    /// group missed the vehicle. Null unless paid in cash.
    @JsonKey(fromJson: decimalStringOrNull) String? cashAmount,

    /// The deadline: for the driver's answer ([BookingStatus.
    /// awaitingAcceptance]), then for paying ([BookingStatus.pending]).
    DateTime? expiresAt,
    required DateTime createdAt,
    required List<BookingPassengerResponse> passengers,
    BookingTripSummaryResponse? trip,
    String? boardingStopName,
    String? alightingStopName,

    /// Set by the backend once G37 ships (cancel-reason flow). Until
    /// then the app leaves it null and falls back to the status.
    // TODO(G37): drop the fallback in cancelledByFromStatus once this
    // lands.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    CancelReason? cancelReason,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    CancelledBy? cancelledBy,
    DateTime? cancelledAt,

    /// Times the vehicle came and nobody was there. Above 0 cancelling gives
    /// nothing back, unless it missed the last one ([missedRefund]).
    @Default(0) int noShowCount,

    /// Missed its vehicle; [trip] is the one missed until a next one has
    /// room.
    @Default(false) bool awaitingNextVehicle,

    /// Missed the last vehicle it could be moved to: TroSky cancels it then,
    /// unless the passenger does first. [awaitingNextVehicle] is true too.
    DateTime? cancelBy,

    /// Missed its last vehicle: the part of what was paid that comes back,
    /// whoever cancels it. Null for every other booking, and when nothing
    /// was paid.
    @JsonKey(fromJson: decimalStringOrNull) String? missedRefund,
  }) = _BookingResponse;

  factory BookingResponse.fromJson(Map<String, dynamic> json) =>
      _$BookingResponseFromJson(json);
}

/// Paying in cash, on [BookingResponse].
extension BookingCash on BookingResponse {
  /// Booked to be paid in cash (whether or not the driver has it yet).
  bool get paysCash =>
      paymentChannel == PaymentChannel.cash &&
      paymentStatus != PaymentStatus.cancelled;

  /// The driver still has to be handed [totalAmount].
  bool get cashDue => paysCash && paymentStatus == PaymentStatus.pending;

  /// What a refund of it gives back: all that was paid, or [missedRefund].
  String get amountToRefund => missedRefund ?? amountToPay;

  /// What is or was to pay: [totalAmount], or in cash less when part of the
  /// group missed the vehicle.
  String get amountToPay => cashAmount ?? totalAmount;

  /// The driver said the cash never came.
  bool get cashNotPaid => paysCash && paymentStatus == PaymentStatus.failed;

  /// The money was received, whether or not some went back since.
  bool get isSettled =>
      paymentStatus == PaymentStatus.successful ||
      paymentStatus == PaymentStatus.refunded ||
      paymentStatus == PaymentStatus.partiallyRefunded;
}
