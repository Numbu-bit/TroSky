// The fleet owner's API, field for field as in backend/app/schemas/fleet.py,
// FleetSummaryResponse (schemas/analytics.py), LiveTripResponse
// (schemas/trip.py) and DriverDocumentResponse (schemas/driver.py).

import 'package:freezed_annotation/freezed_annotation.dart';

import 'booking_dto.dart' show SeatType;
import 'driver_dto.dart' show ApprovalStatus;
import 'json_decimal.dart';
import 'tracking_dto.dart' show VehicleType;
import 'route_dto.dart' show TripStatus;

part 'fleet_dto.freezed.dart';
part 'fleet_dto.g.dart';

/// `FleetOwnerRegisterRequest`: `POST /fleet-owners/me`.
@freezed
abstract class FleetOwnerRegisterRequest with _$FleetOwnerRegisterRequest {
  const factory FleetOwnerRegisterRequest({
    required String businessName,
    @JsonKey(includeIfNull: false) String? businessRegistrationNumber,
  }) = _FleetOwnerRegisterRequest;

  factory FleetOwnerRegisterRequest.fromJson(Map<String, dynamic> json) =>
      _$FleetOwnerRegisterRequestFromJson(json);
}

/// `FleetOwnerResponse`: the company profile.
@freezed
abstract class FleetOwnerResponse with _$FleetOwnerResponse {
  const factory FleetOwnerResponse({
    required String id,
    required String userId,
    required String businessName,
    String? businessRegistrationNumber,
    required ApprovalStatus status,
    required DateTime createdAt,
  }) = _FleetOwnerResponse;

  factory FleetOwnerResponse.fromJson(Map<String, dynamic> json) =>
      _$FleetOwnerResponseFromJson(json);
}

/// `FleetCreateRequest`: `POST /fleets`.
@freezed
abstract class FleetCreateRequest with _$FleetCreateRequest {
  const factory FleetCreateRequest({
    required String name,
    @JsonKey(includeIfNull: false) String? description,
  }) = _FleetCreateRequest;

  factory FleetCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$FleetCreateRequestFromJson(json);
}

/// `FleetUpdateRequest`: `PATCH /fleets/{id}`. Only the fields given change.
@freezed
abstract class FleetUpdateRequest with _$FleetUpdateRequest {
  const factory FleetUpdateRequest({
    @JsonKey(includeIfNull: false) String? name,
    @JsonKey(includeIfNull: false) String? description,
    @JsonKey(includeIfNull: false) bool? isActive,
  }) = _FleetUpdateRequest;

  factory FleetUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$FleetUpdateRequestFromJson(json);
}

/// `FleetResponse`.
@freezed
abstract class FleetResponse with _$FleetResponse {
  const factory FleetResponse({
    required String id,
    required String fleetOwnerId,
    required String name,
    String? description,
    required bool isActive,
    required DateTime createdAt,
  }) = _FleetResponse;

  factory FleetResponse.fromJson(Map<String, dynamic> json) =>
      _$FleetResponseFromJson(json);
}

/// `FleetSummaryResponse`: `GET /fleets/{id}/analytics`. Money and the
/// rating stay strings, as the backend's Decimals are sent.
@freezed
abstract class FleetSummaryResponse with _$FleetSummaryResponse {
  const factory FleetSummaryResponse({
    required int vehicleCount,
    required int totalTrips,
    required int completedTrips,
    @JsonKey(fromJson: decimalString) required String totalRevenue,
    @JsonKey(fromJson: decimalStringOrNull) String? averageRating,
    required int ratingCount,
  }) = _FleetSummaryResponse;

  factory FleetSummaryResponse.fromJson(Map<String, dynamic> json) =>
      _$FleetSummaryResponseFromJson(json);
}

/// `VehicleCreateRequest`: `POST /fleets/{id}/vehicles`. The backend
/// upper-cases and trims the registration number.
@freezed
abstract class VehicleCreateRequest with _$VehicleCreateRequest {
  const factory VehicleCreateRequest({
    required String registrationNumber,
    required VehicleType vehicleType,
    @JsonKey(includeIfNull: false) String? make,
    @JsonKey(includeIfNull: false) String? model,
    @JsonKey(includeIfNull: false) int? year,
    required int capacity,
  }) = _VehicleCreateRequest;

  factory VehicleCreateRequest.fromJson(Map<String, dynamic> json) =>
      _$VehicleCreateRequestFromJson(json);
}

/// `VehicleUpdateRequest`: `PATCH /vehicles/{id}`.
@freezed
abstract class VehicleUpdateRequest with _$VehicleUpdateRequest {
  const factory VehicleUpdateRequest({
    @JsonKey(includeIfNull: false) String? make,
    @JsonKey(includeIfNull: false) String? model,
    @JsonKey(includeIfNull: false) int? year,
    @JsonKey(includeIfNull: false) int? capacity,
  }) = _VehicleUpdateRequest;

  factory VehicleUpdateRequest.fromJson(Map<String, dynamic> json) =>
      _$VehicleUpdateRequestFromJson(json);
}

/// `VehicleResponse`.
@freezed
abstract class VehicleResponse with _$VehicleResponse {
  const factory VehicleResponse({
    required String id,
    required String fleetId,
    required String registrationNumber,
    required VehicleType vehicleType,
    String? make,
    String? model,
    int? year,
    required int capacity,
    required ApprovalStatus status,
    required DateTime createdAt,
  }) = _VehicleResponse;

  factory VehicleResponse.fromJson(Map<String, dynamic> json) =>
      _$VehicleResponseFromJson(json);
}

/// `DocumentType` (backend/app/models/drivers.py). The vehicle ones are
/// [vehicleInsurance], [vehicleRegistration] and
/// [roadworthinessCertificate].
@JsonEnum(fieldRename: FieldRename.snake)
enum DocumentType {
  driverLicense,
  profilePhoto,
  ghanaCard,
  policeReport,
  vehicleInsurance,
  vehicleRegistration,
  roadworthinessCertificate,
  other,
}

/// `DocumentSide`: which side of a two-sided paper a photo shows.
@JsonEnum(fieldRename: FieldRename.snake)
enum DocumentSide { front, back }

/// `DocumentStatus`.
@JsonEnum(fieldRename: FieldRename.snake)
enum DocumentStatus { pending, underReview, approved, rejected, expired }

/// `DriverDocumentResponse`, as `GET /vehicles/{id}/documents` sends it.
@freezed
abstract class VehicleDocumentResponse with _$VehicleDocumentResponse {
  const factory VehicleDocumentResponse({
    required String id,
    required DocumentType documentType,

    /// Null when the upload didn't say, and on a vehicle's papers.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    DocumentSide? side,
    required DocumentStatus status,
    required String originalFilename,
    required String mimeType,
    required int fileSizeBytes,
    DateTime? expiryDate,
    String? rejectionReason,
    required DateTime createdAt,
  }) = _VehicleDocumentResponse;

  factory VehicleDocumentResponse.fromJson(Map<String, dynamic> json) =>
      _$VehicleDocumentResponseFromJson(json);
}

/// `DocumentDownloadUrlResponse`: a short-lived link to one document.
@freezed
abstract class DocumentDownloadUrlResponse with _$DocumentDownloadUrlResponse {
  const DocumentDownloadUrlResponse._();

  const factory DocumentDownloadUrlResponse({
    required String downloadUrl,
    required int expiresInSeconds,
  }) = _DocumentDownloadUrlResponse;

  factory DocumentDownloadUrlResponse.fromJson(Map<String, dynamic> json) =>
      _$DocumentDownloadUrlResponseFromJson(json);

  // The link is a bearer credential while it lasts: never in logs.
  @override
  String toString() =>
      'DocumentDownloadUrlResponse(expiresInSeconds: $expiresInSeconds)';
}

/// `SeatInput`: one seat of a layout being saved.
@freezed
abstract class SeatInput with _$SeatInput {
  const factory SeatInput({
    required String seatNumber,
    required int rowNumber,
    required int columnNumber,
    @Default(SeatType.standard) SeatType seatType,
  }) = _SeatInput;

  factory SeatInput.fromJson(Map<String, dynamic> json) =>
      _$SeatInputFromJson(json);
}

/// `SeatLayoutRequest`: `PUT /vehicles/{id}/seat-layout`. Seat numbers
/// are unique; 1 to 200 seats.
@freezed
abstract class SeatLayoutRequest with _$SeatLayoutRequest {
  const factory SeatLayoutRequest({
    @JsonKey(includeIfNull: false) String? name,
    required int rows,
    required int columns,
    required List<SeatInput> seats,
  }) = _SeatLayoutRequest;

  factory SeatLayoutRequest.fromJson(Map<String, dynamic> json) =>
      _$SeatLayoutRequestFromJson(json);
}

/// `SeatResponse`.
@freezed
abstract class SeatResponse with _$SeatResponse {
  const factory SeatResponse({
    required String id,
    required String seatNumber,
    required int rowNumber,
    required int columnNumber,
    required SeatType seatType,
    required bool isActive,
  }) = _SeatResponse;

  factory SeatResponse.fromJson(Map<String, dynamic> json) =>
      _$SeatResponseFromJson(json);
}

/// `SeatLayoutResponse`. 404 from `GET` before a layout is saved.
@freezed
abstract class SeatLayoutResponse with _$SeatLayoutResponse {
  const factory SeatLayoutResponse({
    required String id,
    required String vehicleId,
    String? name,
    required int rows,
    required int columns,
    required int totalSeats,
    required List<SeatResponse> seats,
  }) = _SeatLayoutResponse;

  factory SeatLayoutResponse.fromJson(Map<String, dynamic> json) =>
      _$SeatLayoutResponseFromJson(json);
}

/// `FleetDriverVehicleResponse`.
@freezed
abstract class FleetDriverVehicleResponse with _$FleetDriverVehicleResponse {
  const factory FleetDriverVehicleResponse({
    required String vehicleId,
    required String registrationNumber,
    required DateTime assignedAt,
  }) = _FleetDriverVehicleResponse;

  factory FleetDriverVehicleResponse.fromJson(Map<String, dynamic> json) =>
      _$FleetDriverVehicleResponseFromJson(json);
}

/// `FleetDriverResponse`: a driver assigned to one or more of the fleet's
/// vehicles.
@freezed
abstract class FleetDriverResponse with _$FleetDriverResponse {
  const factory FleetDriverResponse({
    required String driverId,
    String? fullName,
    required String phoneNumber,
    required ApprovalStatus approvalStatus,
    required List<FleetDriverVehicleResponse> vehicles,
  }) = _FleetDriverResponse;

  factory FleetDriverResponse.fromJson(Map<String, dynamic> json) =>
      _$FleetDriverResponseFromJson(json);
}

/// `DriverLookupResponse`: `GET /fleets/driver-lookup?phone=`. The phone
/// number comes back masked ("+23324•••4567").
@freezed
abstract class DriverLookupResponse with _$DriverLookupResponse {
  const factory DriverLookupResponse({
    required String driverId,
    String? fullName,
    required String phoneNumber,
    required ApprovalStatus approvalStatus,
  }) = _DriverLookupResponse;

  factory DriverLookupResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverLookupResponseFromJson(json);
}

/// `LiveTripResponse`: one of the fleet's vehicles out on a trip, with its
/// last position (null until the driver's phone reports one).
@freezed
abstract class LiveTripResponse with _$LiveTripResponse {
  const factory LiveTripResponse({
    required String tripId,
    required String routeName,
    String? vehicleRegistrationNumber,
    String? driverName,
    required TripStatus status,
    double? latitude,
    double? longitude,
    @JsonKey(fromJson: decimalOrNull) double? heading,
    DateTime? updatedAt,
    bool? isStale,
  }) = _LiveTripResponse;

  factory LiveTripResponse.fromJson(Map<String, dynamic> json) =>
      _$LiveTripResponseFromJson(json);
}
