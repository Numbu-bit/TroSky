import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/identity_dto.dart';

/// The passenger's optional Ghana Card check (`/users/me/ghana-card`,
/// requested in docs/backend-requests.md as G17).
abstract interface class GhanaCardRepository {
  /// Where the check stands. Until the backend has the endpoint (404),
  /// answers [GhanaCardStatus.unverified] so Profile still renders.
  Future<Result<GhanaCardStatusResponse>> status();

  /// Sends the card for an admin to check. 409 when one is waiting, the
  /// card is already verified, or after three tries in a day; 422 for a
  /// bad number or photo; 429 past the rate limit; 404 `NOT_AVAILABLE`
  /// while the backend lacks it. Resend with the same [idempotencyKey]
  /// after a lost answer.
  Future<Result<GhanaCardStatusResponse>> submit({
    required String cardNumber,
    required UploadPhoto cardFront,
    required UploadPhoto selfie,
    required String idempotencyKey,
  });
}

/// The code the app shows "not available yet" for.
const ghanaCardNotAvailableCode = 'GHANA_CARD_NOT_AVAILABLE';

class LiveGhanaCardRepository implements GhanaCardRepository {
  LiveGhanaCardRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<GhanaCardStatusResponse>> status() async {
    final result = await apiCall(
      () => _dio.get<Object?>('/users/me/ghana-card'),
      (data) => GhanaCardStatusResponse.fromJson(jsonObject(data)),
    );
    if (result case Err(failure: NotFoundFailure())) {
      return const Ok(GhanaCardStatusResponse.unverified());
    }
    return result;
  }

  @override
  Future<Result<GhanaCardStatusResponse>> submit({
    required String cardNumber,
    required UploadPhoto cardFront,
    required UploadPhoto selfie,
    required String idempotencyKey,
  }) async {
    MultipartFile part(UploadPhoto photo) => MultipartFile.fromBytes(
      photo.bytes,
      filename: photo.filename,
      contentType: DioMediaType.parse(photo.contentType),
    );
    final result = await apiCall(
      () => _dio.post<Object?>(
        '/users/me/ghana-card',
        data: FormData.fromMap({
          'card_number': cardNumber,
          'card_front': part(cardFront),
          'selfie': part(selfie),
        }),
        options: Options(headers: {'Idempotency-Key': idempotencyKey}),
      ),
      (data) => GhanaCardStatusResponse.fromJson(jsonObject(data)),
    );
    if (result case Err(failure: NotFoundFailure(:final requestId))) {
      return Err(
        NotFoundFailure(
          code: ghanaCardNotAvailableCode,
          message: 'Ghana Card verification is not available yet.',
          requestId: requestId,
          statusCode: 404,
        ),
      );
    }
    return result;
  }
}

/// People SOS alerts are texted to (`/users/me/emergency-contacts`).
abstract interface class TrustedContactsRepository {
  /// Primary contact first.
  Future<Result<List<EmergencyContactResponse>>> list();

  /// 422 for a bad phone number. Resend with the same [idempotencyKey]
  /// after a lost answer.
  Future<Result<EmergencyContactResponse>> add(
    EmergencyContactCreateRequest request, {
    required String idempotencyKey,
  });

  Future<Result<void>> delete(String contactId);
}

class LiveTrustedContactsRepository implements TrustedContactsRepository {
  LiveTrustedContactsRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<EmergencyContactResponse>>> list() => apiCall(
    () => _dio.get<Object?>('/users/me/emergency-contacts'),
    (data) => (data as List)
        .map((item) => EmergencyContactResponse.fromJson(jsonObject(item)))
        .toList(),
  );

  @override
  Future<Result<EmergencyContactResponse>> add(
    EmergencyContactCreateRequest request, {
    required String idempotencyKey,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/users/me/emergency-contacts',
      data: request.toJson(),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    ),
    (data) => EmergencyContactResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<void>> delete(String contactId) => apiCall(
    () => _dio.delete<Object?>('/users/me/emergency-contacts/$contactId'),
    (_) {},
  );
}
