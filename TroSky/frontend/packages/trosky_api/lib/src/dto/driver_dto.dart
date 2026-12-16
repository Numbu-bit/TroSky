// `GET /drivers/me`, field for field as in backend/app/schemas/driver.py.

import 'package:freezed_annotation/freezed_annotation.dart';

import 'tracking_dto.dart' show VehicleType;

part 'driver_dto.freezed.dart';
part 'driver_dto.g.dart';

/// `ApprovalStatus` (backend/app/models/drivers.py), shared by drivers and
/// vehicles.
@JsonEnum(fieldRename: FieldRename.snake)
enum ApprovalStatus {
  pending,
  underReview,
  approved,
  rejected,
  suspended,
  expired,
}

/// `DriverResponse`: the driver profile created by `POST /drivers/me`.
@freezed
abstract class DriverResponse with _$DriverResponse {
  const factory DriverResponse({
    required String id,
    required String userId,

    /// The account's name and phone (PII: never log).
    String? fullName,
    String? phoneNumber,
    required String licenseNumber,
    required DateTime licenseExpiry,
    String? licenseClass,
    int? yearsOfExperience,
    required ApprovalStatus status,

    /// The Online/Offline switch (`PUT /drivers/me/availability`).
    @Default(false) bool isOnline,
    required DateTime createdAt,
  }) = _DriverResponse;

  factory DriverResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverResponseFromJson(json);
}

/// `AssignedVehicleResponse`: the vehicle in a driver's assignment.
@freezed
abstract class AssignedVehicleResponse with _$AssignedVehicleResponse {
  const factory AssignedVehicleResponse({
    required String id,
    required String registrationNumber,
    // A type added later reads as `other`, not a failed parse.
    @JsonKey(unknownEnumValue: VehicleType.other)
    required VehicleType vehicleType,
    String? makeModel,
    required int capacity,
    required ApprovalStatus status,
  }) = _AssignedVehicleResponse;

  factory AssignedVehicleResponse.fromJson(Map<String, dynamic> json) =>
      _$AssignedVehicleResponseFromJson(json);
}

/// `DriverAssignmentResponse` (`GET /drivers/me/assignments`).
@freezed
abstract class DriverAssignmentResponse with _$DriverAssignmentResponse {
  const factory DriverAssignmentResponse({
    required String id,
    required String driverId,
    required String vehicleId,
    required String fleetId,
    required bool isActive,
    required DateTime assignedAt,
    AssignedVehicleResponse? vehicle,
  }) = _DriverAssignmentResponse;

  factory DriverAssignmentResponse.fromJson(Map<String, dynamic> json) =>
      _$DriverAssignmentResponseFromJson(json);
}
