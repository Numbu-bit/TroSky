// The fleet owner's side of the mock backend (backend/app/services/
// fleet_service.py): one Accra fleet owner with a fleet, its vehicles,
// documents, a seat layout, assigned drivers and trips on the road.
// Sample data only.

import 'package:trosky_core/trosky_core.dart';

import '../dto/booking_dto.dart' show SeatType;
import '../dto/driver_dto.dart' show ApprovalStatus;
import '../dto/fleet_dto.dart';
import '../dto/route_dto.dart' show TripStatus;
import '../dto/tracking_dto.dart' show VehicleType;

/// A driver the fleet owner can find by phone.
typedef MockFleetDriver = ({
  String driverId,
  String? fullName,
  String phone,
  ApprovalStatus status,
});

/// Fleets, vehicles and assignments, by owner. [MockBackend] signs the
/// caller in and passes their user id.
class MockFleetWorld {
  MockFleetWorld({
    required this._now,
    required this._uuid,
    required this._findDriverByPhone,
    required this._findDriverById,
    required this._grantRole,
  });

  final DateTime Function() _now;
  final String Function() _uuid;
  final MockFleetDriver? Function(String phone) _findDriverByPhone;
  final MockFleetDriver? Function(String driverId) _findDriverById;
  final void Function(String userId) _grantRole;

  final Map<String, FleetOwnerResponse> _owners = {};
  final Map<String, FleetResponse> _fleets = {};
  final Map<String, VehicleResponse> _vehicles = {};
  final Map<String, List<VehicleDocumentResponse>> _documents = {};
  final Map<String, SeatLayoutResponse> _layouts = {};

  /// vehicle id → driver id → assigned at.
  final Map<String, Map<String, DateTime>> _assignments = {};

  /// fleet id → its trips on the road.
  final Map<String, List<LiveTripResponse>> _live = {};

  /// fleet id → its analytics.
  final Map<String, FleetSummaryResponse> _summaries = {};

  /// Seeds [ownerUserId]'s company: Asante Transport, one fleet of four
  /// vehicles, two drivers, two trips on the road.
  void seed({
    required String ownerUserId,
    required MockFleetDriver driver,
    required DateTime createdAt,
  }) {
    const ownerId = '6d1f4b2a-8c3e-4a7d-b5e9-2f0c1a3d4e5b';
    const fleetId = '9a2c5e7b-1d4f-4b6a-8c3e-7f0d2b4a6c8e';
    _owners[ownerUserId] = FleetOwnerResponse(
      id: ownerId,
      userId: ownerUserId,
      businessName: 'Asante Transport Ltd',
      businessRegistrationNumber: 'CS123456789',
      status: ApprovalStatus.approved,
      createdAt: createdAt,
    );
    _fleets[fleetId] = FleetResponse(
      id: fleetId,
      fleetOwnerId: ownerId,
      name: 'Madina – Circle Express',
      description: 'Trotros on the Madina, Legon and Circle routes.',
      isActive: true,
      createdAt: createdAt,
    );
    final vehicles = [
      (
        'c1a2b3d4-0001-4e5f-8a9b-0c1d2e3f4a01',
        'GR 4821-22',
        VehicleType.minibus,
        'Toyota',
        'Hiace',
        2019,
        14,
        ApprovalStatus.approved,
      ),
      (
        'c1a2b3d4-0002-4e5f-8a9b-0c1d2e3f4a02',
        'GW 3390-21',
        VehicleType.minibus,
        'Nissan',
        'Urvan',
        2018,
        14,
        ApprovalStatus.approved,
      ),
      (
        'c1a2b3d4-0003-4e5f-8a9b-0c1d2e3f4a03',
        'GN 7781-22',
        VehicleType.bus,
        'Yutong',
        'ZK6729D',
        2021,
        33,
        ApprovalStatus.approved,
      ),
      (
        'c1a2b3d4-0004-4e5f-8a9b-0c1d2e3f4a04',
        'GE 1196-25',
        VehicleType.minibus,
        'Toyota',
        'Hiace',
        2023,
        14,
        ApprovalStatus.underReview,
      ),
    ];
    for (final v in vehicles) {
      _vehicles[v.$1] = VehicleResponse(
        id: v.$1,
        fleetId: fleetId,
        registrationNumber: v.$2,
        vehicleType: v.$3,
        make: v.$4,
        model: v.$5,
        year: v.$6,
        capacity: v.$7,
        status: v.$8,
        createdAt: createdAt,
      );
      _documents[v.$1] = [];
    }
    final first = vehicles.first.$1;
    _documents[first] = [
      VehicleDocumentResponse(
        id: 'd0c00001-4a1e-4000-8000-000000000001',
        documentType: DocumentType.vehicleInsurance,
        status: DocumentStatus.approved,
        originalFilename: 'insurance-GR4821.pdf',
        mimeType: 'application/pdf',
        fileSizeBytes: 482113,
        expiryDate: DateTime.utc(2027, 6, 30),
        createdAt: createdAt,
      ),
      VehicleDocumentResponse(
        id: 'd0c00002-4a1e-4000-8000-000000000002',
        documentType: DocumentType.roadworthinessCertificate,
        status: DocumentStatus.underReview,
        originalFilename: 'roadworthy-GR4821.jpg',
        mimeType: 'image/jpeg',
        fileSizeBytes: 1203554,
        expiryDate: DateTime.utc(2027, 1, 15),
        createdAt: createdAt,
      ),
    ];
    _layouts[first] = _minibusLayout(first);
    _assignments[first] = {driver.driverId: createdAt};
    _assignments[vehicles[1].$1] = {};
    _summaries[fleetId] = const FleetSummaryResponse(
      vehicleCount: 4,
      totalTrips: 1248,
      completedTrips: 1196,
      totalRevenue: '86420.50',
      averageRating: '4.70',
      ratingCount: 912,
    );
    final at = _now().toUtc();
    _live[fleetId] = [
      LiveTripResponse(
        tripId: 'c0000101-4a1e-4000-8000-000000000101',
        routeName: 'Madina → Circle',
        vehicleRegistrationNumber: 'GR 4821-22',
        driverName: driver.fullName,
        status: TripStatus.inProgress,
        latitude: 5.6505,
        longitude: -0.1870,
        heading: 210,
        updatedAt: at.subtract(const Duration(seconds: 12)),
        isStale: false,
      ),
      LiveTripResponse(
        tripId: 'c0000102-4a1e-4000-8000-000000000102',
        routeName: 'Legon → Osu',
        vehicleRegistrationNumber: 'GN 7781-22',
        driverName: 'Akosua Boateng',
        status: TripStatus.boarding,
        latitude: 5.6502,
        longitude: -0.1869,
        updatedAt: at.subtract(const Duration(minutes: 9)),
        isStale: true,
      ),
    ];
  }

  /// A 14-seat Hiace: driver's row of two, then four rows of three.
  SeatLayoutResponse _minibusLayout(String vehicleId) {
    final seats = <SeatResponse>[];
    var n = 0;
    for (var row = 1; row <= 5; row++) {
      for (var col = 1; col <= 3; col++) {
        if (row == 1 && col == 1) continue; // the driver
        if (seats.length == 14) break;
        n++;
        seats.add(
          SeatResponse(
            id: '5ea70000-4a1e-4000-8000-${n.toString().padLeft(12, '0')}',
            seatNumber: '$n',
            rowNumber: row,
            columnNumber: col,
            seatType: col == 3 ? SeatType.window : SeatType.standard,
            isActive: true,
          ),
        );
      }
    }
    return SeatLayoutResponse(
      id: '1a700000-4a1e-4000-8000-000000000001',
      vehicleId: vehicleId,
      name: 'Hiace 14',
      rows: 5,
      columns: 3,
      totalSeats: seats.length,
      seats: seats,
    );
  }

  // ----------------------------------------------------------------- errors

  /// The backend's error envelope, mapped as a live response is.
  static Err<T> _error<T>(int status, String code, String message) => Err(
    AppFailure.fromResponse(
      statusCode: status,
      body: {
        'error': {
          'code': code,
          'message': message,
          'details': const <String, Object?>{},
          'request_id': 'mock-fleet',
        },
      },
    ),
  );

  Result<FleetOwnerResponse> _owner(String userId) {
    final owner = _owners[userId];
    return owner == null
        ? _error(
            404,
            'NOT_FOUND',
            'No fleet-owner profile exists for this account.',
          )
        : Ok(owner);
  }

  Result<FleetResponse> _ownFleet(String userId, String fleetId) {
    final owner = _owners[userId];
    final fleet = _fleets[fleetId];
    if (owner == null || fleet == null || fleet.fleetOwnerId != owner.id) {
      return _error(404, 'NOT_FOUND', 'Fleet not found.');
    }
    return Ok(fleet);
  }

  Result<VehicleResponse> _ownVehicle(String userId, String vehicleId) {
    final vehicle = _vehicles[vehicleId];
    if (vehicle == null || _ownFleet(userId, vehicle.fleetId) is Err) {
      return _error(404, 'NOT_FOUND', 'Vehicle not found.');
    }
    return Ok(vehicle);
  }

  // ------------------------------------------------------------------ owner

  Result<FleetOwnerResponse> registerOwner(
    String userId,
    FleetOwnerRegisterRequest request,
  ) {
    if (_owners.containsKey(userId)) {
      return _error(
        409,
        'CONFLICT',
        'A fleet-owner profile already exists for this account.',
      );
    }
    final name = request.businessName.trim();
    if (name.length < 2 || name.length > 200) {
      return _error(422, 'VALIDATION_ERROR', 'Check the business name.');
    }
    _grantRole(userId);
    return Ok(
      _owners[userId] = FleetOwnerResponse(
        id: _uuid(),
        userId: userId,
        businessName: name,
        businessRegistrationNumber: request.businessRegistrationNumber,
        status: ApprovalStatus.pending,
        createdAt: _now().toUtc(),
      ),
    );
  }

  Result<FleetOwnerResponse> getOwner(String userId) => _owner(userId);

  // ----------------------------------------------------------------- fleets

  Result<FleetResponse> createFleet(String userId, FleetCreateRequest request) {
    final owner = _owners[userId];
    if (owner == null) return _owner(userId).cast();
    final name = request.name.trim();
    if (name.length < 2 || name.length > 200) {
      return _error(422, 'VALIDATION_ERROR', 'Check the fleet name.');
    }
    final fleet = FleetResponse(
      id: _uuid(),
      fleetOwnerId: owner.id,
      name: name,
      description: request.description,
      isActive: true,
      createdAt: _now().toUtc(),
    );
    _summaries[fleet.id] = const FleetSummaryResponse(
      vehicleCount: 0,
      totalTrips: 0,
      completedTrips: 0,
      totalRevenue: '0.00',
      ratingCount: 0,
    );
    return Ok(_fleets[fleet.id] = fleet);
  }

  Result<List<FleetResponse>> listFleets(String userId) {
    final owner = _owners[userId];
    if (owner == null) return _owner(userId).cast();
    return Ok(
      [
        for (final f in _fleets.values)
          if (f.fleetOwnerId == owner.id) f,
      ]..sort((a, b) => a.createdAt.compareTo(b.createdAt)),
    );
  }

  Result<FleetResponse> getFleet(String userId, String fleetId) =>
      _ownFleet(userId, fleetId);

  Result<FleetResponse> updateFleet(
    String userId,
    String fleetId,
    FleetUpdateRequest request,
  ) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found;
    final name = request.name?.trim();
    if (name != null && (name.length < 2 || name.length > 200)) {
      return _error(422, 'VALIDATION_ERROR', 'Check the fleet name.');
    }
    return Ok(
      _fleets[fleetId] = found.valueOrNull!.copyWith(
        name: name ?? found.valueOrNull!.name,
        description: request.description ?? found.valueOrNull!.description,
        isActive: request.isActive ?? found.valueOrNull!.isActive,
      ),
    );
  }

  Result<FleetSummaryResponse> analytics(String userId, String fleetId) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found.cast();
    final summary = _summaries[fleetId]!;
    final count = _vehicles.values.where((v) => v.fleetId == fleetId).length;
    return Ok(summary.copyWith(vehicleCount: count));
  }

  Result<List<LiveTripResponse>> liveTrips(String userId, String fleetId) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found.cast();
    return Ok(List.of(_live[fleetId] ?? const []));
  }

  Result<List<FleetDriverResponse>> fleetDrivers(
    String userId,
    String fleetId,
  ) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found.cast();
    final byDriver = <String, List<FleetDriverVehicleResponse>>{};
    for (final vehicle in _vehicles.values.where((v) => v.fleetId == fleetId)) {
      for (final entry in (_assignments[vehicle.id] ?? const {}).entries) {
        byDriver
            .putIfAbsent(entry.key, () => [])
            .add(
              FleetDriverVehicleResponse(
                vehicleId: vehicle.id,
                registrationNumber: vehicle.registrationNumber,
                assignedAt: entry.value,
              ),
            );
      }
    }
    return Ok([
      for (final entry in byDriver.entries)
        if (_findDriverById(entry.key) case final driver?)
          FleetDriverResponse(
            driverId: driver.driverId,
            fullName: driver.fullName,
            phoneNumber: driver.phone,
            approvalStatus: driver.status,
            vehicles: entry.value,
          ),
    ]);
  }

  Result<DriverLookupResponse> lookupDriver(String phone) {
    final normalized = tryNormalizePhoneNumber(phone);
    if (normalized == null) {
      return _error(422, 'VALIDATION_ERROR', 'Enter a valid phone number.');
    }
    final driver = _findDriverByPhone(normalized);
    if (driver == null || driver.status != ApprovalStatus.approved) {
      return _error(
        404,
        'NOT_FOUND',
        'No approved driver uses this phone number.',
      );
    }
    return Ok(
      DriverLookupResponse(
        driverId: driver.driverId,
        fullName: driver.fullName,
        phoneNumber: maskPhone(driver.phone),
        approvalStatus: driver.status,
      ),
    );
  }

  /// `mask_phone_number` (backend/app/utilities/phone.py).
  static String maskPhone(String phone) {
    if (phone.length <= 10) {
      return phone.length > 2
          ? '•••${phone.substring(phone.length - 2)}'
          : '•••';
    }
    return '${phone.substring(0, 6)}•••${phone.substring(phone.length - 4)}';
  }

  // --------------------------------------------------------------- vehicles

  Result<VehicleResponse> createVehicle(
    String userId,
    String fleetId,
    VehicleCreateRequest request,
  ) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found.cast();
    final registration = request.registrationNumber.trim().toUpperCase();
    if (registration.length < 3 || registration.length > 20) {
      return _error(422, 'VALIDATION_ERROR', 'Check the registration number.');
    }
    if (request.capacity <= 0 || request.capacity > 200) {
      return _error(422, 'VALIDATION_ERROR', 'Check the capacity.');
    }
    final year = request.year;
    if (year != null && (year < 1970 || year > 2100)) {
      return _error(422, 'VALIDATION_ERROR', 'Check the year.');
    }
    if (_vehicles.values.any((v) => v.registrationNumber == registration)) {
      return _error(
        409,
        'VEHICLE_ALREADY_REGISTERED',
        'A vehicle with this registration number already exists.',
      );
    }
    final vehicle = VehicleResponse(
      id: _uuid(),
      fleetId: fleetId,
      registrationNumber: registration,
      vehicleType: request.vehicleType,
      make: request.make,
      model: request.model,
      year: year,
      capacity: request.capacity,
      status: ApprovalStatus.pending,
      createdAt: _now().toUtc(),
    );
    _documents[vehicle.id] = [];
    return Ok(_vehicles[vehicle.id] = vehicle);
  }

  Result<List<VehicleResponse>> listVehicles(String userId, String fleetId) {
    final found = _ownFleet(userId, fleetId);
    if (found case Err()) return found.cast();
    return Ok([
      for (final v in _vehicles.values)
        if (v.fleetId == fleetId) v,
    ]);
  }

  Result<VehicleResponse> getVehicle(String userId, String vehicleId) =>
      _ownVehicle(userId, vehicleId);

  Result<VehicleResponse> updateVehicle(
    String userId,
    String vehicleId,
    VehicleUpdateRequest request,
  ) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found;
    final vehicle = found.valueOrNull!;
    final capacity = request.capacity;
    if (capacity != null && (capacity <= 0 || capacity > 200)) {
      return _error(422, 'VALIDATION_ERROR', 'Check the capacity.');
    }
    return Ok(
      _vehicles[vehicleId] = vehicle.copyWith(
        make: request.make ?? vehicle.make,
        model: request.model ?? vehicle.model,
        year: request.year ?? vehicle.year,
        capacity: capacity ?? vehicle.capacity,
      ),
    );
  }

  Result<List<VehicleDocumentResponse>> listDocuments(
    String userId,
    String vehicleId,
  ) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    return Ok(List.of(_documents[vehicleId] ?? const []));
  }

  /// The backend's limits: 10 MB; PDF, JPEG or PNG.
  static const int maxDocumentBytes = 10 * 1024 * 1024;
  static const Set<String> documentTypes = {
    'application/pdf',
    'image/jpeg',
    'image/png',
  };

  Result<VehicleDocumentResponse> uploadDocument(
    String userId,
    String vehicleId, {
    required DocumentType documentType,
    required int size,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
  }) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    if (size == 0 || size > maxDocumentBytes) {
      return _error(422, 'VALIDATION_ERROR', 'The file must be under 10 MB.');
    }
    if (!documentTypes.contains(contentType)) {
      return _error(422, 'VALIDATION_ERROR', 'Upload a PDF, JPEG or PNG.');
    }
    final document = VehicleDocumentResponse(
      id: _uuid(),
      documentType: documentType,
      status: DocumentStatus.pending,
      originalFilename: filename,
      mimeType: contentType,
      fileSizeBytes: size,
      expiryDate: expiryDate,
      createdAt: _now().toUtc(),
    );
    (_documents[vehicleId] ??= []).add(document);
    return Ok(document);
  }

  Result<DocumentDownloadUrlResponse> downloadUrl(
    String userId,
    String vehicleId,
    String documentId,
  ) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    if (!(_documents[vehicleId] ?? const []).any((d) => d.id == documentId)) {
      return _error(404, 'NOT_FOUND', 'Document not found.');
    }
    return const Ok(
      DocumentDownloadUrlResponse(
        downloadUrl: 'https://example.com/mock-document.pdf',
        expiresInSeconds: 300,
      ),
    );
  }

  // ------------------------------------------------------------ seat layout

  Result<SeatLayoutResponse> getLayout(String userId, String vehicleId) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    final layout = _layouts[vehicleId];
    return layout == null
        ? _error(
            404,
            'NOT_FOUND',
            'No seat layout has been configured for this vehicle.',
          )
        : Ok(layout);
  }

  Result<SeatLayoutResponse> setLayout(
    String userId,
    String vehicleId,
    SeatLayoutRequest request,
  ) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    final vehicle = found.valueOrNull!;
    final numbers = request.seats.map((s) => s.seatNumber).toList();
    if (request.rows <= 0 ||
        request.columns <= 0 ||
        request.seats.isEmpty ||
        request.seats.length > 200 ||
        numbers.toSet().length != numbers.length ||
        request.seats.any(
          (s) =>
              s.rowNumber <= 0 ||
              s.columnNumber <= 0 ||
              s.seatNumber.isEmpty ||
              s.seatNumber.length > 10,
        )) {
      return _error(422, 'VALIDATION_ERROR', 'Check the seat layout.');
    }
    if (request.seats.length > vehicle.capacity) {
      return _error(
        409,
        'SEAT_LAYOUT_EXCEEDS_CAPACITY',
        "Seat layout has ${request.seats.length} seats, exceeding the "
            "vehicle's capacity of ${vehicle.capacity}.",
      );
    }
    var n = 0;
    return Ok(
      _layouts[vehicleId] = SeatLayoutResponse(
        id: _layouts[vehicleId]?.id ?? _uuid(),
        vehicleId: vehicleId,
        name: request.name,
        rows: request.rows,
        columns: request.columns,
        totalSeats: request.seats.length,
        seats: [
          for (final s in request.seats)
            SeatResponse(
              id: '5ea71000-4a1e-4000-8000-${(++n).toString().padLeft(12, '0')}',
              seatNumber: s.seatNumber,
              rowNumber: s.rowNumber,
              columnNumber: s.columnNumber,
              seatType: s.seatType,
              isActive: true,
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ assignments

  Result<void> assignDriver(String userId, String vehicleId, String driverId) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    final driver = _findDriverById(driverId);
    if (driver == null) return _error(404, 'NOT_FOUND', 'Driver not found.');
    if (driver.status != ApprovalStatus.approved) {
      return _error(
        403,
        'FORBIDDEN',
        'Only approved drivers can be assigned to a vehicle.',
      );
    }
    final assigned = _assignments.putIfAbsent(vehicleId, () => {});
    if (assigned.containsKey(driverId)) {
      return _error(
        409,
        'CONFLICT',
        'This driver is already assigned to this vehicle.',
      );
    }
    assigned[driverId] = _now().toUtc();
    return const Ok(null);
  }

  Result<void> unassignDriver(
    String userId,
    String vehicleId,
    String driverId,
  ) {
    final found = _ownVehicle(userId, vehicleId);
    if (found case Err()) return found.cast();
    if (_assignments[vehicleId]?.remove(driverId) == null) {
      return _error(404, 'NOT_FOUND', 'Active assignment not found.');
    }
    return const Ok(null);
  }
}

extension on Result<Object?> {
  /// The same failure as another result type.
  Result<T> cast<T>() => switch (this) {
    Err(:final failure) => Err(failure),
    Ok() => throw StateError('cast() on Ok'),
  };
}
