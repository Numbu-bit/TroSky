// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DriverResponse _$DriverResponseFromJson(Map<String, dynamic> json) =>
    _DriverResponse(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      fullName: json['full_name'] as String?,
      phoneNumber: json['phone_number'] as String?,
      licenseNumber: json['license_number'] as String,
      licenseExpiry: DateTime.parse(json['license_expiry'] as String),
      licenseClass: json['license_class'] as String?,
      yearsOfExperience: (json['years_of_experience'] as num?)?.toInt(),
      status: $enumDecode(_$ApprovalStatusEnumMap, json['status']),
      isOnline: json['is_online'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$DriverResponseToJson(_DriverResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'full_name': ?instance.fullName,
      'phone_number': ?instance.phoneNumber,
      'license_number': instance.licenseNumber,
      'license_expiry': instance.licenseExpiry.toIso8601String(),
      'license_class': ?instance.licenseClass,
      'years_of_experience': ?instance.yearsOfExperience,
      'status': _$ApprovalStatusEnumMap[instance.status]!,
      'is_online': instance.isOnline,
      'created_at': instance.createdAt.toIso8601String(),
    };

const _$ApprovalStatusEnumMap = {
  ApprovalStatus.pending: 'pending',
  ApprovalStatus.underReview: 'under_review',
  ApprovalStatus.approved: 'approved',
  ApprovalStatus.rejected: 'rejected',
  ApprovalStatus.suspended: 'suspended',
  ApprovalStatus.expired: 'expired',
};

_InsuranceStandingResponse _$InsuranceStandingResponseFromJson(
  Map<String, dynamic> json,
) => _InsuranceStandingResponse(
  status: $enumDecode(
    _$InsuranceStatusEnumMap,
    json['status'],
    unknownValue: InsuranceStatus.unknown,
  ),
  expiryDate: json['expiry_date'] == null
      ? null
      : DateTime.parse(json['expiry_date'] as String),
  renewBy: json['renew_by'] == null
      ? null
      : DateTime.parse(json['renew_by'] as String),
);

Map<String, dynamic> _$InsuranceStandingResponseToJson(
  _InsuranceStandingResponse instance,
) => <String, dynamic>{
  'status': _$InsuranceStatusEnumMap[instance.status]!,
  'expiry_date': ?instance.expiryDate?.toIso8601String(),
  'renew_by': ?instance.renewBy?.toIso8601String(),
};

const _$InsuranceStatusEnumMap = {
  InsuranceStatus.unknown: 'unknown',
  InsuranceStatus.valid: 'valid',
  InsuranceStatus.expired: 'expired',
  InsuranceStatus.blocked: 'blocked',
};

_AssignedVehicleResponse _$AssignedVehicleResponseFromJson(
  Map<String, dynamic> json,
) => _AssignedVehicleResponse(
  id: json['id'] as String,
  registrationNumber: json['registration_number'] as String,
  vehicleType: $enumDecode(
    _$VehicleTypeEnumMap,
    json['vehicle_type'],
    unknownValue: VehicleType.other,
  ),
  makeModel: json['make_model'] as String?,
  capacity: (json['capacity'] as num).toInt(),
  status: $enumDecode(_$ApprovalStatusEnumMap, json['status']),
);

Map<String, dynamic> _$AssignedVehicleResponseToJson(
  _AssignedVehicleResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'registration_number': instance.registrationNumber,
  'vehicle_type': _$VehicleTypeEnumMap[instance.vehicleType]!,
  'make_model': ?instance.makeModel,
  'capacity': instance.capacity,
  'status': _$ApprovalStatusEnumMap[instance.status]!,
};

const _$VehicleTypeEnumMap = {
  VehicleType.bus: 'bus',
  VehicleType.minibus: 'minibus',
  VehicleType.shuttle: 'shuttle',
  VehicleType.sedan: 'sedan',
  VehicleType.other: 'other',
};

_DriverAssignmentResponse _$DriverAssignmentResponseFromJson(
  Map<String, dynamic> json,
) => _DriverAssignmentResponse(
  id: json['id'] as String,
  driverId: json['driver_id'] as String,
  vehicleId: json['vehicle_id'] as String,
  fleetId: json['fleet_id'] as String,
  isActive: json['is_active'] as bool,
  assignedAt: DateTime.parse(json['assigned_at'] as String),
  vehicle: json['vehicle'] == null
      ? null
      : AssignedVehicleResponse.fromJson(
          json['vehicle'] as Map<String, dynamic>,
        ),
);

Map<String, dynamic> _$DriverAssignmentResponseToJson(
  _DriverAssignmentResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'driver_id': instance.driverId,
  'vehicle_id': instance.vehicleId,
  'fleet_id': instance.fleetId,
  'is_active': instance.isActive,
  'assigned_at': instance.assignedAt.toIso8601String(),
  'vehicle': ?instance.vehicle?.toJson(),
};
