import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/device_session_dto.dart';

/// The devices signed in to this account (`/auth/sessions`), so a lost or
/// shared phone can be signed out from another one (audit 04, P1 #18).
abstract interface class DeviceSessionRepository {
  /// `GET /auth/sessions`: active sessions, this one marked `is_current`.
  Future<Result<List<DeviceSessionResponse>>> list();

  /// `DELETE /auth/sessions/{id}`: signs that device out. The server only
  /// revokes this account's own sessions.
  Future<Result<void>> revoke(String sessionId);
}

class LiveDeviceSessionRepository implements DeviceSessionRepository {
  LiveDeviceSessionRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<DeviceSessionResponse>>> list() => apiCall(
    () => _dio.get<Object?>('/auth/sessions'),
    (data) => (data as List)
        .map((item) => DeviceSessionResponse.fromJson(jsonObject(item)))
        .toList(),
  );

  @override
  Future<Result<void>> revoke(String sessionId) => apiCall(
    () => _dio.delete<Object?>(
      '/auth/sessions/${Uri.encodeComponent(sessionId)}',
    ),
    (_) {},
  );
}
