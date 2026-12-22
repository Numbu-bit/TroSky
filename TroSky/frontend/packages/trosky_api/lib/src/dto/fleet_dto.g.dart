// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'fleet_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_FleetOwnerRegisterRequest _$FleetOwnerRegisterRequestFromJson(
  Map<String, dynamic> json,
) => _FleetOwnerRegisterRequest(
  businessName: json['business_name'] as String,
  businessRegistrationNumber: json['business_registration_number'] as String?,
);

Map<String, dynamic> _$FleetOwnerRegisterRequestToJson(
  _FleetOwnerRegisterRequest instance,
) => <String, dynamic>{
  'business_name': instance.businessName,
  'business_registration_number': ?instance.businessRegistrationNumber,
};

_FleetOwnerResponse _$FleetOwnerResponseFromJson(Map<String, dynamic> json) =>
    _FleetOwnerResponse(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      businessName: json['business_name'] as String,
      businessRegistrationNumber:
          json['business_registration_number'] as String?,
      status: $enumDecode(_$ApprovalStatusEnumMap, json['status']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$FleetOwnerResponseToJson(_FleetOwnerResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'business_name': instance.businessName,
      'business_registration_number': ?instance.businessRegistrationNumber,
      'status': _$ApprovalStatusEnumMap[instance.status]!,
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

_FleetCreateRequest _$FleetCreateRequestFromJson(Map<String, dynamic> json) =>
    _FleetCreateRequest(
      name: json['name'] as String,
      description: json['description'] as String?,
    );

Map<String, dynamic> _$FleetCreateRequestToJson(_FleetCreateRequest instance) =>
    <String, dynamic>{
      'name': instance.name,
      'description': ?instance.description,
    };

_FleetUpdateRequest _$FleetUpdateRequestFromJson(Map<String, dynamic> json) =>
    _FleetUpdateRequest(
      name: json['name'] as String?,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool?,
    );

Map<String, dynamic> _$FleetUpdateRequestToJson(_FleetUpdateRequest instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'description': ?instance.description,
      'is_active': ?instance.isActive,
    };

_FleetResponse _$FleetResponseFromJson(Map<String, dynamic> json) =>
    _FleetResponse(
      id: json['id'] as String,
      fleetOwnerId: json['fleet_owner_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String?,
      isActive: json['is_active'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$FleetResponseToJson(_FleetResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'fleet_owner_id': instance.fleetOwnerId,
      'name': instance.name,
      'description': ?instance.description,
      'is_active': instance.isActive,
      'created_at': instance.createdAt.toIso8601String(),
    };

_FleetSummaryResponse _$FleetSummaryResponseFromJson(
  Map<String, dynamic> json,
) => _FleetSummaryResponse(
  vehicleCount: (json['vehicle_count'] as num).toInt(),
  totalTrips: (json['total_trips'] as num).toInt(),
  completedTrips: (json['completed_trips'] as num).toInt(),
  totalRevenue: decimalString(json['total_revenue']),
  averageRating: decimalStringOrNull(json['average_rating']),
  ratingCount: (json['rating_count'] as num).toInt(),
);

Map<String, dynamic> _$FleetSummaryResponseToJson(
  _FleetSummaryResponse instance,
) => <String, dynamic>{
  'vehicle_count': instance.vehicleCount,
  'total_trips': instance.totalTrips,
  'completed_trips': instance.completedTrips,
  'total_revenue': instance.totalRevenue,
  'average_rating': ?instance.averageRating,
  'rating_count': instance.ratingCount,
};

_VehicleCreateRequest _$VehicleCreateRequestFromJson(
  Map<String, dynamic> json,
) => _VehicleCreateRequest(
  registrationNumber: json['registration_number'] as String,
  vehicleType: $enumDecode(_$VehicleTypeEnumMap, json['vehicle_type']),
  make: json['make'] as String?,
  model: json['model'] as String?,
  year: (json['year'] as num?)?.toInt(),
  capacity: (json['capacity'] as num).toInt(),
);

Map<String, dynamic> _$VehicleCreateRequestToJson(
  _VehicleCreateRequest instance,
) => <String, dynamic>{
  'registration_number': instance.registrationNumber,
  'vehicle_type': _$VehicleTypeEnumMap[instance.vehicleType]!,
  'make': ?instance.make,
  'model': ?instance.model,
  'year': ?instance.year,
  'capacity': instance.capacity,
};

const _$VehicleTypeEnumMap = {
  VehicleType.bus: 'bus',
  VehicleType.minibus: 'minibus',
  VehicleType.shuttle: 'shuttle',
  VehicleType.sedan: 'sedan',
  VehicleType.other: 'other',
};

_VehicleUpdateRequest _$VehicleUpdateRequestFromJson(
  Map<String, dynamic> json,
) => _VehicleUpdateRequest(
  make: json['make'] as String?,
  model: json['model'] as String?,
  year: (json['year'] as num?)?.toInt(),
  capacity: (json['capacity'] as num?)?.toInt(),
);

Map<String, dynamic> _$VehicleUpdateRequestToJson(
  _VehicleUpdateRequest instance,
) => <String, dynamic>{
  'make': ?instance.make,
  'model': ?instance.model,
  'year': ?instance.year,
  'capacity': ?instance.capacity,
};

_VehicleResponse _$VehicleResponseFromJson(Map<String, dynamic> json) =>
    _VehicleResponse(
      id: json['id'] as String,
      fleetId: json['fleet_id'] as String,
      registrationNumber: json['registration_number'] as String,
      vehicleType: $enumDecode(_$VehicleTypeEnumMap, json['vehicle_type']),
      make: json['make'] as String?,
      model: json['model'] as String?,
      year: (json['year'] as num?)?.toInt(),
      capacity: (json['capacity'] as num).toInt(),
      status: $enumDecode(_$ApprovalStatusEnumMap, json['status']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$VehicleResponseToJson(_VehicleResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'fleet_id': instance.fleetId,
      'registration_number': instance.registrationNumber,
      'vehicle_type': _$VehicleTypeEnumMap[instance.vehicleType]!,
      'make': ?instance.make,
      'model': ?instance.model,
      'year': ?instance.year,
      'capacity': instance.capacity,
      'status': _$ApprovalStatusEnumMap[instance.status]!,
      'created_at': instance.createdAt.toIso8601String(),
    };

_VehicleDocumentResponse _$VehicleDocumentResponseFromJson(
  Map<String, dynamic> json,
) => _VehicleDocumentResponse(
  id: json['id'] as String,
  documentType: $enumDecode(_$DocumentTypeEnumMap, json['document_type']),
  side: $enumDecodeNullable(
    _$DocumentSideEnumMap,
    json['side'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
  status: $enumDecode(_$DocumentStatusEnumMap, json['status']),
  originalFilename: json['original_filename'] as String,
  mimeType: json['mime_type'] as String,
  fileSizeBytes: (json['file_size_bytes'] as num).toInt(),
  expiryDate: json['expiry_date'] == null
      ? null
      : DateTime.parse(json['expiry_date'] as String),
  rejectionReason: json['rejection_reason'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
);

Map<String, dynamic> _$VehicleDocumentResponseToJson(
  _VehicleDocumentResponse instance,
) => <String, dynamic>{
  'id': instance.id,
  'document_type': _$DocumentTypeEnumMap[instance.documentType]!,
  'side': ?_$DocumentSideEnumMap[instance.side],
  'status': _$DocumentStatusEnumMap[instance.status]!,
  'original_filename': instance.originalFilename,
  'mime_type': instance.mimeType,
  'file_size_bytes': instance.fileSizeBytes,
  'expiry_date': ?instance.expiryDate?.toIso8601String(),
  'rejection_reason': ?instance.rejectionReason,
  'created_at': instance.createdAt.toIso8601String(),
};

const _$DocumentTypeEnumMap = {
  DocumentType.driverLicense: 'driver_license',
  DocumentType.profilePhoto: 'profile_photo',
  DocumentType.ghanaCard: 'ghana_card',
  DocumentType.policeReport: 'police_report',
  DocumentType.vehicleInsurance: 'vehicle_insurance',
  DocumentType.vehicleRegistration: 'vehicle_registration',
  DocumentType.roadworthinessCertificate: 'roadworthiness_certificate',
  DocumentType.other: 'other',
};

const _$DocumentSideEnumMap = {
  DocumentSide.front: 'front',
  DocumentSide.back: 'back',
};

const _$DocumentStatusEnumMap = {
  DocumentStatus.pending: 'pending',
  DocumentStatus.underReview: 'under_review',
  DocumentStatus.approved: 'approved',
  DocumentStatus.rejected: 'rejected',
  DocumentStatus.expired: 'expired',
};

_DocumentDownloadUrlResponse _$DocumentDownloadUrlResponseFromJson(
  Map<String, dynamic> json,
) => _DocumentDownloadUrlResponse(
  downloadUrl: json['download_url'] as String,
  expiresInSeconds: (json['expires_in_seconds'] as num).toInt(),
);

Map<String, dynamic> _$DocumentDownloadUrlResponseToJson(
  _DocumentDownloadUrlResponse instance,
) => <String, dynamic>{
  'download_url': instance.downloadUrl,
  'expires_in_seconds': instance.expiresInSeconds,
};

_SeatInput _$SeatInputFromJson(Map<String, dynamic> json) => _SeatInput(
  seatNumber: json['seat_number'] as String,
  rowNumber: (json['row_number'] as num).toInt(),
  columnNumber: (json['column_number'] as num).toInt(),
  seatType:
      $enumDecodeNullable(_$SeatTypeEnumMap, json['seat_type']) ??
      SeatType.standard,
);

Map<String, dynamic> _$SeatInputToJson(_SeatInput instance) =>
    <String, dynamic>{
      'seat_number': instance.seatNumber,
      'row_number': instance.rowNumber,
      'column_number': instance.columnNumber,
      'seat_type': _$SeatTypeEnumMap[instance.seatType]!,
    };

const _$SeatTypeEnumMap = {
  SeatType.standard: 'standard',
  SeatType.vip: 'vip',
  SeatType.window: 'window',
  SeatType.aisle: 'aisle',
};

_SeatLayoutRequest _$SeatLayoutRequestFromJson(Map<String, dynamic> json) =>
    _SeatLayoutRequest(
      name: json['name'] as String?,
      rows: (json['rows'] as num).toInt(),
      columns: (json['columns'] as num).toInt(),
      seats: (json['seats'] as List<dynamic>)
          .map((e) => SeatInput.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SeatLayoutRequestToJson(_SeatLayoutRequest instance) =>
    <String, dynamic>{
      'name': ?instance.name,
      'rows': instance.rows,
      'columns': instance.columns,
      'seats': instance.seats.map((e) => e.toJson()).toList(),
    };

_SeatResponse _$SeatResponseFromJson(Map<String, dynamic> json) =>
    _SeatResponse(
      id: json['id'] as String,
      seatNumber: json['seat_number'] as String,
      rowNumber: (json['row_number'] as num).toInt(),
      columnNumber: (json['column_number'] as num).toInt(),
      seatType: $enumDecode(_$SeatTypeEnumMap, json['seat_type']),
      isActive: json['is_active'] as bool,
    );

Map<String, dynamic> _$SeatResponseToJson(_SeatResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'seat_number': instance.seatNumber,
      'row_number': instance.rowNumber,
      'column_number': instance.columnNumber,
      'seat_type': _$SeatTypeEnumMap[instance.seatType]!,
      'is_active': instance.isActive,
    };

_SeatLayoutResponse _$SeatLayoutResponseFromJson(Map<String, dynamic> json) =>
    _SeatLayoutResponse(
      id: json['id'] as String,
      vehicleId: json['vehicle_id'] as String,
      name: json['name'] as String?,
      rows: (json['rows'] as num).toInt(),
      columns: (json['columns'] as num).toInt(),
      totalSeats: (json['total_seats'] as num).toInt(),
      seats: (json['seats'] as List<dynamic>)
          .map((e) => SeatResponse.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$SeatLayoutResponseToJson(_SeatLayoutResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'vehicle_id': instance.vehicleId,
      'name': ?instance.name,
      'rows': instance.rows,
      'columns': instance.columns,
      'total_seats': instance.totalSeats,
      'seats': instance.seats.map((e) => e.toJson()).toList(),
    };

_FleetDriverVehicleResponse _$FleetDriverVehicleResponseFromJson(
  Map<String, dynamic> json,
) => _FleetDriverVehicleResponse(
  vehicleId: json['vehicle_id'] as String,
  registrationNumber: json['registration_number'] as String,
  assignedAt: DateTime.parse(json['assigned_at'] as String),
);

Map<String, dynamic> _$FleetDriverVehicleResponseToJson(
  _FleetDriverVehicleResponse instance,
) => <String, dynamic>{
  'vehicle_id': instance.vehicleId,
  'registration_number': instance.registrationNumber,
  'assigned_at': instance.assignedAt.toIso8601String(),
};

_FleetDriverResponse _$FleetDriverResponseFromJson(Map<String, dynamic> json) =>
    _FleetDriverResponse(
      driverId: json['driver_id'] as String,
      fullName: json['full_name'] as String?,
      phoneNumber: json['phone_number'] as String,
      approvalStatus: $enumDecode(
        _$ApprovalStatusEnumMap,
        json['approval_status'],
      ),
      vehicles: (json['vehicles'] as List<dynamic>)
          .map(
            (e) =>
                FleetDriverVehicleResponse.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
    );

Map<String, dynamic> _$FleetDriverResponseToJson(
  _FleetDriverResponse instance,
) => <String, dynamic>{
  'driver_id': instance.driverId,
  'full_name': ?instance.fullName,
  'phone_number': instance.phoneNumber,
  'approval_status': _$ApprovalStatusEnumMap[instance.approvalStatus]!,
  'vehicles': instance.vehicles.map((e) => e.toJson()).toList(),
};

_DriverLookupResponse _$DriverLookupResponseFromJson(
  Map<String, dynamic> json,
) => _DriverLookupResponse(
  driverId: json['driver_id'] as String,
  fullName: json['full_name'] as String?,
  phoneNumber: json['phone_number'] as String,
  approvalStatus: $enumDecode(_$ApprovalStatusEnumMap, json['approval_status']),
);

Map<String, dynamic> _$DriverLookupResponseToJson(
  _DriverLookupResponse instance,
) => <String, dynamic>{
  'driver_id': instance.driverId,
  'full_name': ?instance.fullName,
  'phone_number': instance.phoneNumber,
  'approval_status': _$ApprovalStatusEnumMap[instance.approvalStatus]!,
};

_LiveTripResponse _$LiveTripResponseFromJson(Map<String, dynamic> json) =>
    _LiveTripResponse(
      tripId: json['trip_id'] as String,
      routeName: json['route_name'] as String,
      vehicleRegistrationNumber: json['vehicle_registration_number'] as String?,
      driverName: json['driver_name'] as String?,
      status: $enumDecode(_$TripStatusEnumMap, json['status']),
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      heading: decimalOrNull(json['heading']),
      updatedAt: json['updated_at'] == null
          ? null
          : DateTime.parse(json['updated_at'] as String),
      isStale: json['is_stale'] as bool?,
    );

Map<String, dynamic> _$LiveTripResponseToJson(_LiveTripResponse instance) =>
    <String, dynamic>{
      'trip_id': instance.tripId,
      'route_name': instance.routeName,
      'vehicle_registration_number': ?instance.vehicleRegistrationNumber,
      'driver_name': ?instance.driverName,
      'status': _$TripStatusEnumMap[instance.status]!,
      'latitude': ?instance.latitude,
      'longitude': ?instance.longitude,
      'heading': ?instance.heading,
      'updated_at': ?instance.updatedAt?.toIso8601String(),
      'is_stale': ?instance.isStale,
    };

const _$TripStatusEnumMap = {
  TripStatus.scheduled: 'scheduled',
  TripStatus.boarding: 'boarding',
  TripStatus.inProgress: 'in_progress',
  TripStatus.paused: 'paused',
  TripStatus.completed: 'completed',
  TripStatus.cancelled: 'cancelled',
};
