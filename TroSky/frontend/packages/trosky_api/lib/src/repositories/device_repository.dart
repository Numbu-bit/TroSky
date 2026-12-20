import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/auth_dto.dart';

/// `POST /users/me/devices` (backend/app/api/v1/users.py): where the
/// backend sends this phone's push notifications.
abstract interface class DeviceRepository {
  /// Registers this phone for push, or refreshes its token. Idempotent per
  /// (user, [deviceId]). A null [pushToken] removes the token, so the phone
  /// stops getting this account's notifications (sign-out).
  Future<Result<void>> register({
    required String deviceId,
    required DevicePlatform platform,
    required String? pushToken,
  });
}

class LiveDeviceRepository implements DeviceRepository {
  LiveDeviceRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<void>> register({
    required String deviceId,
    required DevicePlatform platform,
    required String? pushToken,
  }) => apiCall(
    () => _dio.post<Object?>(
      '/users/me/devices',
      data: {
        'device_id': deviceId,
        'platform': platform.name,
        'push_token': pushToken,
      },
    ),
    (_) {},
  );
}

/// [DeviceRepository] for `API_MODE=mock` and tests: keeps the last
/// registration per device.
class MockDeviceRepository implements DeviceRepository {
  final Map<String, String?> tokens = {};

  @override
  Future<Result<void>> register({
    required String deviceId,
    required DevicePlatform platform,
    required String? pushToken,
  }) async {
    tokens[deviceId] = pushToken;
    return const Ok(null);
  }
}
