import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/booking_dto.dart';
import '../dto/driver_dto.dart';
import '../dto/driver_trip_dto.dart';
import '../dto/fleet_dto.dart'
    show DocumentSide, DocumentType, VehicleDocumentResponse;
import '../dto/paginated.dart';
import '../dto/route_dto.dart' show TripStatus;
import '../dto/ticket_dto.dart';
import '../dto/tracking_dto.dart';

/// `/drivers/me` (backend/app/api/v1/drivers.py): the driver profile.
abstract interface class DriverRepository {
  /// The signed-in driver's profile. 404 `NOT_FOUND` before the driver has
  /// registered one (D-01); 403 `FORBIDDEN` for an account without the
  /// driver role.
  Future<Result<DriverResponse>> getMe();

  /// D-01: creates the profile (status `pending`) and adds the driver role
  /// to this same account; the current token keeps working. 409 when a
  /// profile already exists, 422 on validation.
  Future<Result<DriverResponse>> register(DriverRegisterRequest request);

  /// The driver's rating, for the dashboard.
  Future<Result<DriverRatingSummaryResponse>> ratingSummary();

  /// Acceptance and cancellation rates over the last [days].
  Future<Result<DriverPerformanceResponse>> performance({int days = 30});

  /// D-10: the driver's uploaded documents and their review status
  /// (`GET /drivers/me/documents`, the same shape as a vehicle's).
  Future<Result<List<VehicleDocumentResponse>>> myDocuments();

  /// D-02: sends one document for an admin to check
  /// (`POST /drivers/me/documents`, multipart). [expiryDate] is the date the
  /// driver read off it; the admin confirms it. 422 `FILE_VALIDATION_ERROR`
  /// for a file the server won't take (not a JPEG, PNG or PDF),
  /// `VALIDATION_ERROR` for a date already passed, 413 over 5 MB. With a
  /// [side], front and back are checked apart; without one, the upload is
  /// the whole paper.
  Future<Result<VehicleDocumentResponse>> uploadMyDocument({
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
    DocumentSide? side,
  });

  /// Whether the driver's insurance is in date, and by when to renew it
  /// (`GET /drivers/me/insurance`).
  Future<Result<InsuranceStandingResponse>> myInsurance();

  /// D-10: the vehicles the driver is assigned to, active first
  /// (`GET /drivers/me/assignments`).
  Future<Result<List<DriverAssignmentResponse>>> myAssignments();

  /// The Online/Offline switch. Online needs an approved driver (403
  /// `DRIVER_NOT_APPROVED`, or `DRIVER_BLOCKED` when suspended); offline
  /// is refused (409 `PASSENGERS_ON_BOARD`) while a trip runs or anyone is
  /// still aboard. Starting a trip turns it on.
  Future<Result<DriverAvailabilityResponse>> setAvailability({
    required bool online,
  });
}

/// The driver's trips, booking requests, boarding and earnings
/// (backend/app/api/v1/driver_trips.py and `/drivers/me/trips|earnings`).
/// Every `/driver-trips/{id}` call is refused with 403 unless the signed-in
/// driver is the trip's active driver; the backend checks, not the app.
abstract interface class DriverTripRepository {
  /// Trips this driver is assigned to, soonest departure first unless
  /// [latestFirst]; [statuses], [day], and [from] and [to] (both days
  /// included) narrow them.
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  });

  /// Bookings waiting for this driver's answer, nearest deadline first.
  Future<Result<Paginated<BookingRequestResponse>>> bookingRequests({
    String? tripId,
    int limit = 20,
    int offset = 0,
  });

  Future<Result<TripAnswerResponse>> acceptTrip(String tripId);

  /// Before the trip starts. The driver is taken off it.
  Future<Result<TripAnswerResponse>> declineTrip(
    String tripId,
    DeclineRequest request,
  );

  /// Idempotent. The passenger is then asked to pay; returns the
  /// booking's new status (`pending`).
  Future<Result<BookingStatus>> acceptBooking(String tripId, String bookingId);

  /// The booking moves to another vehicle if one has seats.
  Future<Result<void>> declineBooking(
    String tripId,
    String bookingId,
    DeclineRequest request,
  );

  /// Idempotent for the same driver.
  Future<Result<TripStateResponse>> start(String tripId);

  Future<Result<TripStateResponse>> pause(
    String tripId, [
    PauseTripRequest request = const PauseTripRequest(),
  ]);

  Future<Result<TripStateResponse>> resume(String tripId);

  /// Idempotent for the same driver.
  Future<Result<TripStateResponse>> end(
    String tripId, [
    EndTripRequest request = const EndTripRequest(),
  ]);

  /// A GPS ping while the trip runs (rate-limited to 30 a minute).
  Future<Result<LiveLocationResponse>> reportLocation(
    String tripId,
    LocationPingRequest request,
  );

  /// Boards a passenger. The backend verifies the QR signature, that the
  /// ticket is for [tripId] and unused. 409 when already used, 410/422
  /// when expired, revoked or for another trip.
  Future<Result<TicketResponse>> validateTicket(
    String tripId,
    ValidateTicketRequest request,
  );

  /// The QR passengers scan to board. Only for the trip's online driver
  /// (409 `DRIVER_OFFLINE`), from an hour before departure (409
  /// `INVALID_STATE_TRANSITION` before then). It changes every
  /// [BoardingCodeResponse.refreshAfterSeconds]: fetch again then.
  Future<Result<BoardingCodeResponse>> boardingCode(String tripId);

  /// The manifest, in pickup order. Phone numbers come masked.
  Future<Result<List<ManifestEntryResponse>>> manifest(String tripId);

  /// Whether a booking's cash came: [received], or it didn't. Refused with
  /// 409 `NOT_A_CASH_BOOKING`, `CASH_ALREADY_SETTLED` (the trip is over),
  /// `CASH_WITH_ANOTHER_DRIVER` or `TRIP_NOT_BOARDING`. The same answer twice is fine.
  Future<Result<CashAnswerResponse>> recordCash(
    String tripId,
    String bookingId, {
    required bool received,
  });

  /// This passenger got off; their seat frees for the rest of the route.
  Future<Result<AlightResponse>> alight(
    String tripId,
    String bookingPassengerId,
  );

  /// The vehicle came and this passenger wasn't there: no refund, and the
  /// next vehicle for them. Idempotent. 409
  /// `NOT_DEPARTURE_TIME_YET` before the trip should leave its first stop,
  /// `NOT_AT_PICKUP_YET` before the
  /// vehicle reaches their stop, `PASSENGER_BOARDED` once they board.
  Future<Result<NoShowResponse>> noShow(
    String tripId,
    String bookingPassengerId,
  );

  /// Rates whoever made this booking, once, after their ride (409
  /// `ALREADY_RATED`, `BOOKING_NOT_COMPLETED`). They aren't told.
  Future<Result<void>> ratePassenger(
    String tripId,
    String bookingId,
    RatePassengerRequest request,
  );

  /// Earnings totalled per [period], for the current period by default.
  Future<Result<EarningsSummaryResponse>> earnings({
    EarningsPeriod period = EarningsPeriod.week,
    DateTime? from,
    DateTime? to,
  });

  /// What each trip earned between [from] and [to] (today by default).
  Future<Result<Paginated<EarningsTripResponse>>> earningsTrips({
    DateTime? from,
    DateTime? to,
    int limit = 20,
    int offset = 0,
  });

  /// `GET /driver-trips/{trip_id}/payments`: what the trip's passengers
  /// paid, per channel and per seat (D7). Only the trip's assigned driver
  /// may see it (403 otherwise). Passenger names are PII.
  Future<Result<TripPaymentsResponse>> tripPayments(String tripId);
}

/// [DriverRepository] against the backend.
class LiveDriverRepository implements DriverRepository {
  LiveDriverRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<DriverResponse>> getMe() => apiCall(
    () => _dio.get<Object?>('/drivers/me'),
    (data) => DriverResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<DriverResponse>> register(DriverRegisterRequest request) =>
      apiCall(
        () => _dio.post<Object?>('/drivers/me', data: request.toJson()),
        (data) => DriverResponse.fromJson(jsonObject(data)),
      );

  @override
  Future<Result<DriverPerformanceResponse>> performance({int days = 30}) =>
      apiCall(
        () => _dio.get<Object?>(
          '/drivers/me/performance',
          queryParameters: {'days': days},
        ),
        (data) => DriverPerformanceResponse.fromJson(jsonObject(data)),
      );

  @override
  Future<Result<DriverRatingSummaryResponse>> ratingSummary() => apiCall(
    () => _dio.get<Object?>('/drivers/me/rating-summary'),
    (data) => DriverRatingSummaryResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<VehicleDocumentResponse>>> myDocuments() => apiCall(
    () => _dio.get<Object?>('/drivers/me/documents'),
    (data) => [
      for (final item in data! as List)
        VehicleDocumentResponse.fromJson(jsonObject(item)),
    ],
  );

  @override
  Future<Result<VehicleDocumentResponse>> uploadMyDocument({
    required DocumentType documentType,
    required List<int> bytes,
    required String filename,
    required String contentType,
    DateTime? expiryDate,
    DocumentSide? side,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/drivers/me/documents',
      data: FormData.fromMap({
        'document_type': _documentTypeWire(documentType),
        if (side != null) 'side': side.name,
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
  Future<Result<InsuranceStandingResponse>> myInsurance() => apiCall(
    () => _dio.get<Object?>('/drivers/me/insurance'),
    (data) => InsuranceStandingResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<DriverAssignmentResponse>>> myAssignments() => apiCall(
    () => _dio.get<Object?>('/drivers/me/assignments'),
    (data) => [
      for (final item in data! as List)
        DriverAssignmentResponse.fromJson(jsonObject(item)),
    ],
  );

  @override
  Future<Result<DriverAvailabilityResponse>> setAvailability({
    required bool online,
  }) => apiCall(
    () => _dio.put<Object?>(
      '/drivers/me/availability',
      data: DriverAvailabilityRequest(online: online).toJson(),
    ),
    (data) => DriverAvailabilityResponse.fromJson(jsonObject(data)),
  );
}

/// [DriverTripRepository] against the backend.
class LiveDriverTripRepository implements DriverTripRepository {
  LiveDriverTripRepository(this._dio);

  final Dio _dio;

  /// Ids go into paths: anything but a UUID is refused before sending,
  /// so a crafted value can never reach another endpoint.
  static String _id(String value) {
    if (!_uuid.hasMatch(value)) {
      throw ArgumentError.value(value, 'id', 'Not a UUID');
    }
    return value;
  }

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
    r'[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  String _trip(String tripId) => '/driver-trips/${_id(tripId)}';

  @override
  Future<Result<Paginated<DriverTripSummary>>> myTrips({
    List<TripStatus>? statuses,
    DateTime? day,
    DateTime? from,
    DateTime? to,
    bool latestFirst = false,
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/drivers/me/trips',
      queryParameters: {
        if (statuses != null && statuses.isNotEmpty)
          'status': statuses.map(tripStatusName).join(','),
        if (day != null) 'date': dateOnly(day),
        if (from != null) 'from': dateOnly(from),
        if (to != null) 'to': dateOnly(to),
        if (latestFirst) 'order': 'desc',
        'limit': limit,
        'offset': offset,
      },
    ),
    (data) => Paginated.fromJson(jsonObject(data), DriverTripSummary.fromJson),
  );

  @override
  Future<Result<Paginated<BookingRequestResponse>>> bookingRequests({
    String? tripId,
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/driver-trips/booking-requests',
      queryParameters: {
        if (tripId != null) 'trip_id': _id(tripId),
        'limit': limit,
        'offset': offset,
      },
    ),
    (data) =>
        Paginated.fromJson(jsonObject(data), BookingRequestResponse.fromJson),
  );

  @override
  Future<Result<TripAnswerResponse>> acceptTrip(String tripId) => apiCall(
    () => _dio.post<Object?>('${_trip(tripId)}/accept'),
    (data) => TripAnswerResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<TripAnswerResponse>> declineTrip(
    String tripId,
    DeclineRequest request,
  ) => apiCall(
    () =>
        _dio.post<Object?>('${_trip(tripId)}/decline', data: request.toJson()),
    (data) => TripAnswerResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<BookingStatus>> acceptBooking(
    String tripId,
    String bookingId,
  ) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/bookings/${_id(bookingId)}/accept',
    ),
    (data) => BookingResponse.fromJson(jsonObject(data)).status,
  );

  @override
  Future<Result<void>> declineBooking(
    String tripId,
    String bookingId,
    DeclineRequest request,
  ) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/bookings/${_id(bookingId)}/decline',
      data: request.toJson(),
    ),
    (_) {},
  );

  Future<Result<TripStateResponse>> _transition(
    String tripId,
    String action, [
    Map<String, dynamic>? body,
  ]) => apiCall(
    () => _dio.post<Object?>('${_trip(tripId)}/$action', data: body),
    (data) => TripStateResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<TripStateResponse>> start(String tripId) =>
      _transition(tripId, 'start');

  @override
  Future<Result<TripStateResponse>> pause(
    String tripId, [
    PauseTripRequest request = const PauseTripRequest(),
  ]) => _transition(tripId, 'pause', request.toJson());

  @override
  Future<Result<TripStateResponse>> resume(String tripId) =>
      _transition(tripId, 'resume');

  @override
  Future<Result<TripStateResponse>> end(
    String tripId, [
    EndTripRequest request = const EndTripRequest(),
  ]) => _transition(tripId, 'end', request.toJson());

  @override
  Future<Result<LiveLocationResponse>> reportLocation(
    String tripId,
    LocationPingRequest request,
  ) => apiCall(
    () =>
        _dio.post<Object?>('${_trip(tripId)}/location', data: request.toJson()),
    (data) => LiveLocationResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<TicketResponse>> validateTicket(
    String tripId,
    ValidateTicketRequest request,
  ) {
    if ((request.qrToken == null) == (request.ticketReference == null)) {
      throw ArgumentError('Send either qrToken or ticketReference.');
    }
    return apiCall(
      () => _dio.post<Object?>(
        '${_trip(tripId)}/tickets/validate',
        data: request.toJson(),
      ),
      (data) => TicketResponse.fromJson(jsonObject(data)),
    );
  }

  @override
  Future<Result<BoardingCodeResponse>> boardingCode(String tripId) => apiCall(
    () => _dio.get<Object?>('${_trip(tripId)}/boarding-code'),
    (data) => BoardingCodeResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<ManifestEntryResponse>>> manifest(String tripId) =>
      apiCall(
        () => _dio.get<Object?>('${_trip(tripId)}/passengers'),
        (data) => [
          for (final entry in data! as List)
            ManifestEntryResponse.fromJson(jsonObject(entry)),
        ],
      );

  @override
  Future<Result<CashAnswerResponse>> recordCash(
    String tripId,
    String bookingId, {
    required bool received,
  }) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/bookings/${_id(bookingId)}/cash',
      data: {'received': received},
    ),
    (data) => CashAnswerResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<AlightResponse>> alight(
    String tripId,
    String bookingPassengerId,
  ) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/passengers/${_id(bookingPassengerId)}/alight',
    ),
    (data) => AlightResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<NoShowResponse>> noShow(
    String tripId,
    String bookingPassengerId,
  ) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/passengers/${_id(bookingPassengerId)}/no-show',
    ),
    (data) => NoShowResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<void>> ratePassenger(
    String tripId,
    String bookingId,
    RatePassengerRequest request,
  ) => apiCall(
    () => _dio.post<Object?>(
      '${_trip(tripId)}/bookings/${_id(bookingId)}/passenger-rating',
      data: request.toJson(),
    ),
    (_) {},
  );

  @override
  Future<Result<EarningsSummaryResponse>> earnings({
    EarningsPeriod period = EarningsPeriod.week,
    DateTime? from,
    DateTime? to,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/drivers/me/earnings',
      queryParameters: {
        'period': period.name,
        if (from != null) 'from': dateOnly(from),
        if (to != null) 'to': dateOnly(to),
      },
    ),
    (data) => EarningsSummaryResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<Paginated<EarningsTripResponse>>> earningsTrips({
    DateTime? from,
    DateTime? to,
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/drivers/me/earnings/trips',
      queryParameters: {
        if (from != null) 'from': dateOnly(from),
        if (to != null) 'to': dateOnly(to),
        'limit': limit,
        'offset': offset,
      },
    ),
    (data) =>
        Paginated.fromJson(jsonObject(data), EarningsTripResponse.fromJson),
  );
  @override
  Future<Result<TripPaymentsResponse>> tripPayments(String tripId) => apiCall(
    () => _dio.get<Object?>('/driver-trips/$tripId/payments'),
    (data) => TripPaymentsResponse.fromJson(jsonObject(data)),
  );
}

/// A [TripStatus] as the backend spells it (`in_progress`).
String tripStatusName(TripStatus status) => switch (status) {
  TripStatus.scheduled => 'scheduled',
  TripStatus.boarding => 'boarding',
  TripStatus.inProgress => 'in_progress',
  TripStatus.paused => 'paused',
  TripStatus.completed => 'completed',
  TripStatus.cancelled => 'cancelled',
};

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
