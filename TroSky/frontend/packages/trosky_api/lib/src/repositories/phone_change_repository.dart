import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/phone_change_dto.dart';
import '../dto/user_dto.dart';

/// Changing the number the account signs in with.
abstract interface class PhoneChangeRepository {
  /// Sends a code; the current number stays in use until [confirm]. Call
  /// again to resend. 401 `INVALID_CREDENTIALS`; 409 `PHONE_UNCHANGED`,
  /// `PHONE_ALREADY_REGISTERED` or `EMAIL_REQUIRED`; 422
  /// `INVALID_PHONE_NUMBER`; 429 inside the resend cooldown.
  Future<Result<PhoneChangeStartedResponse>> start(ChangePhoneRequest request);

  /// Wrong, expired or used codes answer as `POST /auth/verify-otp` does.
  Future<Result<UserResponse>> confirm(ChangePhoneConfirmRequest request);
}

class LivePhoneChangeRepository implements PhoneChangeRepository {
  LivePhoneChangeRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<PhoneChangeStartedResponse>> start(
    ChangePhoneRequest request,
  ) => apiCall(
    () => _dio.post<Object?>('/users/me/change-phone', data: request.toJson()),
    (data) => PhoneChangeStartedResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<UserResponse>> confirm(ChangePhoneConfirmRequest request) =>
      apiCall(
        () => _dio.post<Object?>(
          '/users/me/change-phone/confirm',
          data: request.toJson(),
        ),
        (data) => UserResponse.fromJson(jsonObject(data)),
      );
}
