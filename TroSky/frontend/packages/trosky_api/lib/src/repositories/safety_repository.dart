import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/paginated.dart';
import '../dto/safety_dto.dart';

/// Backend/app/api/v1/safety.py — SOS + incident reporting. Idempotency
/// isn't baked in server-side (SOS is rate-limited instead), so the
/// outbox sends with a client-generated key via header for its own
/// replay protection; the backend ignores the header.
abstract interface class SafetyRepository {
  /// `POST /trips/{trip_id}/sos`: emergency alert for a trip the caller
  /// is on. Backend SMSes the user's registered emergency contacts
  /// immediately. Coords are optional — included only if location
  /// permission is already granted.
  Future<Result<SosAlertResponse>> triggerTripSos(
    String tripId,
    TriggerSosRequest request, {
    required String idempotencyKey,
  });

  /// `POST /sos`: off-trip SOS. Coords strongly recommended because
  /// there's no trip context to locate the user.
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  });

  /// `POST /sos/{id}/resolved`: "I'm safe now", from the person who raised
  /// the alert. Staff see it closed and the contacts who were texted are
  /// told. Safe to send twice: an alert already closed comes back as it is.
  Future<Result<SosAlertResponse>> markSosSafe(String alertId);

  /// `POST /trips/{trip_id}/incidents`: file a report on a trip the
  /// caller is part of.
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  });

  /// `POST /incidents/{id}/photo`: one JPEG or PNG, up to 8 MB. Replaces
  /// any previous photo.
  Future<Result<IncidentResponse>> uploadIncidentPhoto(
    String incidentId, {
    required List<int> bytes,
    required String filename,
    required String contentType,
  });

  /// `POST /complaints`: a problem reported away from a trip (Profile's
  /// "Report a problem"), or about a booking after its trip. The backend
  /// takes no `Idempotency-Key` here yet.
  Future<Result<ComplaintResponse>> fileComplaint(FileComplaintRequest request);

  /// `GET /complaints`: the caller's own, newest first.
  Future<Result<Paginated<ComplaintResponse>>> complaints({
    int limit = 20,
    int offset = 0,
  });

  /// `GET /complaints/{id}`. 404 for someone else's.
  Future<Result<ComplaintResponse>> complaint(String complaintId);

  /// `GET /complaints/{id}/messages`: what support and the caller wrote,
  /// oldest first.
  Future<Result<List<ComplaintMessageResponse>>> complaintMessages(
    String complaintId,
  );

  /// `POST /complaints/{id}/messages`: write back to support, 1 to 2000
  /// characters. A resolved report goes back to `in_review`; 409
  /// `COMPLAINT_CLOSED` when it was dismissed.
  Future<Result<ComplaintMessageResponse>> replyToComplaint(
    String complaintId,
    String body,
  );
}

class LiveSafetyRepository implements SafetyRepository {
  LiveSafetyRepository(this._dio);
  final Dio _dio;

  @override
  Future<Result<SosAlertResponse>> triggerTripSos(
    String tripId,
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/trips/$tripId/sos',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => SosAlertResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/sos',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => SosAlertResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<SosAlertResponse>> markSosSafe(String alertId) => apiCall(
    () => _dio.post<Object?>('/sos/$alertId/resolved'),
    (data) => SosAlertResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/trips/$tripId/incidents',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => IncidentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<IncidentResponse>> uploadIncidentPhoto(
    String incidentId, {
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/incidents/$incidentId/photo',
      data: FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: filename,
          contentType: DioMediaType.parse(contentType),
        ),
      }),
    ),
    (data) => IncidentResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<ComplaintResponse>> fileComplaint(
    FileComplaintRequest request,
  ) => apiCall(
    () => _dio.post<Object?>('/complaints', data: request.toJson()),
    (data) => ComplaintResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<Paginated<ComplaintResponse>>> complaints({
    int limit = 20,
    int offset = 0,
  }) => apiCall(
    () => _dio.get<Object?>(
      '/complaints',
      queryParameters: {'limit': limit, 'offset': offset},
    ),
    (data) => Paginated.fromJson(jsonObject(data), ComplaintResponse.fromJson),
  );

  @override
  Future<Result<ComplaintResponse>> complaint(String complaintId) => apiCall(
    () => _dio.get<Object?>('/complaints/$complaintId'),
    (data) => ComplaintResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<List<ComplaintMessageResponse>>> complaintMessages(
    String complaintId,
  ) => apiCall(
    () => _dio.get<Object?>('/complaints/$complaintId/messages'),
    (data) => [
      for (final message in data! as List)
        ComplaintMessageResponse.fromJson(jsonObject(message)),
    ],
  );

  @override
  Future<Result<ComplaintMessageResponse>> replyToComplaint(
    String complaintId,
    String body,
  ) => apiCall(
    () => _dio.post<Object?>(
      '/complaints/$complaintId/messages',
      data: {'body': body},
    ),
    (data) => ComplaintMessageResponse.fromJson(jsonObject(data)),
  );
}
