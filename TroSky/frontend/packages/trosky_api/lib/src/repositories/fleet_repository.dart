import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/fleet_dto.dart';

final RegExp _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// An id put into a path must be a UUID: never a path of its own.
String _id(String value, String name) {
  if (!_uuid.hasMatch(value)) {
    throw ArgumentError.value(value, name, 'not a UUID');
  }
  return value;
}

/// The fleet owner's endpoints (backend/app/api/v1/fleets.py). Every one
/// but [registerOwner] needs the `fleet_owner` role (403 `FORBIDDEN`
/// without it), and the backend scopes each fleet and vehicle to the
/// caller's own: another owner's id is 404 `NOT_FOUND`.
abstract interface class FleetRepository {
  /// `POST /fleet-owners/me`: any signed-in account; adds the
  /// `fleet_owner` role. 409 when the profile exists.
  Future<Result<FleetOwnerResponse>> registerOwner(
    FleetOwnerRegisterRequest request,
  );

  /// `GET /fleet-owners/me`. 404 before [registerOwner].
  Future<Result<FleetOwnerResponse>> getOwner();

  Future<Result<FleetResponse>> createFleet(FleetCreateRequest request);

  Future<Result<List<FleetResponse>>> listFleets();

  Future<Result<FleetResponse>> getFleet(String fleetId);

  Future<Result<FleetResponse>> updateFleet(
    String fleetId,
    FleetUpdateRequest request,
  );

  Future<Result<FleetSummaryResponse>> fleetAnalytics(String fleetId);

  /// The fleet's vehicles out on trips now.
  Future<Result<List<LiveTripResponse>>> liveTrips(String fleetId);

  /// Drivers assigned to the fleet's vehicles.
  Future<Result<List<FleetDriverResponse>>> fleetDrivers(String fleetId);

  /// An approved driver by phone, to assign. 404 when none uses it;
  /// rate limited.
  Future<Result<DriverLookupResponse>> lookupDriver(String phone);

  Future<Result<VehicleResponse>> createVehicle(
    String fleetId,
    VehicleCreateRequest request,
  );

  Future<Result<List<VehicleResponse>>> listVehicles(String fleetId);

  Future<Result<VehicleResponse>> getVehicle(String vehicleId);

  Future<Result<VehicleResponse>> updateVehicle(
    String vehicleId,
    VehicleUpdateRequest request,
  );

  Future<Result<List<VehicleDocumentResponse>>> listVehicleDocuments(
    String vehicleId,
  );

  Future<Result<VehicleDocumentResponse>> uploadVehicleDocument(
    String vehicleId, {
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
  });

  Future<Result<DocumentDownloadUrlResponse>> vehicleDocumentDownloadUrl(
    String vehicleId,
    String documentId,
  );

  /// 404 before a layout is saved.
  Future<Result<SeatLayoutResponse>> getSeatLayout(String vehicleId);

  Future<Result<SeatLayoutResponse>> setSeatLayout(
    String vehicleId,
    SeatLayoutRequest request,
  );

  Future<Result<void>> assignDriver(String vehicleId, String driverId);

  Future<Result<void>> unassignDriver(String vehicleId, String driverId);
}

/// [FleetRepository] against the backend.
class LiveFleetRepository implements FleetRepository {
  LiveFleetRepository(this._dio);

  final Dio _dio;

  static List<T> _list<T>(Object? data, T Function(Map<String, dynamic>) f) => [
    for (final item in data! as List) f(jsonObject(item)),
  ];

  @override
  Future<Result<FleetOwnerResponse>> registerOwner(
    FleetOwnerRegisterRequest request,
  ) => apiCall(
    () => _dio.post<Object?>('/fleet-owners/me', data: request.toJson()),
    (data) => FleetOwnerResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<FleetOwnerResponse>> getOwner() => apiCall(
    () => _dio.get<Object?>('/fleet-owners/me'),
    (data) => FleetOwnerResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<FleetResponse>> createFleet(FleetCreateRequest request) =>
      apiCall(
        () => _dio.post<Object?>('/fleets', data: request.toJson()),
        (data) => FleetResponse.fromJson(jsonObject(data)),
      );

  @override
  Future<Result<List<FleetResponse>>> listFleets() => apiCall(
    () => _dio.get<Object?>('/fleets'),
    (data) => _list(data, FleetResponse.fromJson),
  );

  @override
  Future<Result<FleetResponse>> getFleet(String fleetId) => apiCall(
    () => _dio.get<Object?>('/fleets/${_id(fleetId, 'fleetId')}'),
    (data) => FleetResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<FleetResponse>> updateFleet(
    String fleetId,
    FleetUpdateRequest request,
  ) => apiCall(
    () => _dio.patch<Object?>(
      '/fleets/${_id(fleetId, 'fleetId')}',
      data: request.toJson(),
    ),
    (data) => FleetResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<FleetSummaryResponse>> fleetAnalytics(String fleetId) =>
      apiCall(
        () => _dio.get<Object?>('/fleets/${_id(fleetId, 'fleetId')}/analytics'),
        (data) => FleetSummaryResponse.fromJson(jsonObject(data)),
      );

  @override
  Future<Result<List<LiveTripResponse>>> liveTrips(String fleetId) => apiCall(
    () => _dio.get<Object?>('/fleets/${_id(fleetId, 'fleetId')}/live-trips'),
    (data) => _list(data, LiveTripResponse.fromJson),
  );

  @override
  Future<Result<List<FleetDriverResponse>>> fleetDrivers(String fleetId) =>
      apiCall(
        () => _dio.get<Object?>('/fleets/${_id(fleetId, 'fleetId')}/drivers'),
        (data) => _list(data, FleetDriverResponse.fromJson),
      );

  @override
  Future<Result<DriverLookupResponse>> lookupDriver(String phone) => apiCall(
    // A query parameter, encoded by Dio: never pasted into the path.
    () => _dio.get<Object?>(
      '/fleets/driver-lookup',
      queryParameters: {'phone': phone},
    ),
    (data) => DriverLookupResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<VehicleResponse>> createVehicle(
    String fleetId,
    VehicleCreateRequest request,
  ) => apiCall(
    () => _dio.post<Object?>(
      '/fleets/${_id(fleetId, 'fleetId')}/vehicles',
      data: request.toJson(),
    ),
    (data) => VehicleResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<VehicleResponse>>> listVehicles(String fleetId) => apiCall(
    () => _dio.get<Object?>('/fleets/${_id(fleetId, 'fleetId')}/vehicles'),
    (data) => _list(data, VehicleResponse.fromJson),
  );

  @override
  Future<Result<VehicleResponse>> getVehicle(String vehicleId) => apiCall(
    () => _dio.get<Object?>('/vehicles/${_id(vehicleId, 'vehicleId')}'),
    (data) => VehicleResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<VehicleResponse>> updateVehicle(
    String vehicleId,
    VehicleUpdateRequest request,
  ) => apiCall(
    () => _dio.patch<Object?>(
      '/vehicles/${_id(vehicleId, 'vehicleId')}',
      data: request.toJson(),
    ),
    (data) => VehicleResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<VehicleDocumentResponse>>> listVehicleDocuments(
    String vehicleId,
  ) => apiCall(
    () =>
        _dio.get<Object?>('/vehicles/${_id(vehicleId, 'vehicleId')}/documents'),
    (data) => _list(data, VehicleDocumentResponse.fromJson),
  );

  @override
  Future<Result<VehicleDocumentResponse>> uploadVehicleDocument(
    String vehicleId, {
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/vehicles/${_id(vehicleId, 'vehicleId')}/documents',
      data: FormData.fromMap({
        'document_type': _documentTypeWire(documentType),
        if (expiryDate != null)
          'expiry_date':
              '${expiryDate.year.toString().padLeft(4, '0')}-'
              '${expiryDate.month.toString().padLeft(2, '0')}-'
              '${expiryDate.day.toString().padLeft(2, '0')}',
        'file': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(contentType),
        ),
      }),
    ),
    (data) => VehicleDocumentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<DocumentDownloadUrlResponse>> vehicleDocumentDownloadUrl(
    String vehicleId,
    String documentId,
  ) => apiCall(
    () => _dio.get<Object?>(
      '/vehicles/${_id(vehicleId, 'vehicleId')}/documents/'
      '${_id(documentId, 'documentId')}/download-url',
    ),
    (data) => DocumentDownloadUrlResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<SeatLayoutResponse>> getSeatLayout(String vehicleId) => apiCall(
    () => _dio.get<Object?>(
      '/vehicles/${_id(vehicleId, 'vehicleId')}/seat-layout',
    ),
    (data) => SeatLayoutResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<SeatLayoutResponse>> setSeatLayout(
    String vehicleId,
    SeatLayoutRequest request,
  ) => apiCall(
    () => _dio.put<Object?>(
      '/vehicles/${_id(vehicleId, 'vehicleId')}/seat-layout',
      data: request.toJson(),
    ),
    (data) => SeatLayoutResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<void>> assignDriver(String vehicleId, String driverId) =>
      apiCall(
        () => _dio.post<Object?>(
          '/vehicles/${_id(vehicleId, 'vehicleId')}/assign-driver',
          data: {'driver_id': _id(driverId, 'driverId')},
        ),
        (_) {},
      );

  @override
  Future<Result<void>> unassignDriver(String vehicleId, String driverId) =>
      apiCall(
        () => _dio.delete<Object?>(
          '/vehicles/${_id(vehicleId, 'vehicleId')}/assign-driver/'
          '${_id(driverId, 'driverId')}',
        ),
        (_) {},
      );
}

/// The snake_case value the backend's `DocumentType` form field takes.
String _documentTypeWire(DocumentType type) => switch (type) {
  DocumentType.driverLicense => 'driver_license',
  DocumentType.profilePhoto => 'profile_photo',
  DocumentType.ghanaCard => 'ghana_card',
  DocumentType.policeReport => 'police_report',
  DocumentType.vehicleInsurance => 'vehicle_insurance',
  DocumentType.vehicleRegistration => 'vehicle_registration',
  DocumentType.roadworthinessCertificate => 'roadworthiness_certificate',
  DocumentType.other => 'other',
};
