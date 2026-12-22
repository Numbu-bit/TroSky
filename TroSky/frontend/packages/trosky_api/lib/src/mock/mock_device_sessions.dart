import 'package:trosky_core/trosky_core.dart';

import '../dto/device_session_dto.dart';
import '../repositories/device_session_repository.dart';

/// [DeviceSessionRepository] in memory (`API_MODE=mock`): this phone and
/// two others, so the screen has something to sign out.
class MockDeviceSessionRepository implements DeviceSessionRepository {
  MockDeviceSessionRepository({this.latency = Duration.zero});

  final Duration latency;
  final List<DeviceSessionResponse> _sessions = [
    DeviceSessionResponse(
      id: 'mock-session-this',
      deviceName: 'TECNO BG6',
      userAgent: 'TroSky/0.1 (Android 14)',
      createdAt: DateTime.utc(2026, 12, 1, 8),
      lastSeenAt: DateTime.utc(2026, 12, 21, 9),
      isCurrent: true,
    ),
    DeviceSessionResponse(
      id: 'mock-session-iphone',
      deviceName: 'iPhone 12',
      userAgent: 'TroSky/0.1 (iOS 18)',
      createdAt: DateTime.utc(2026, 11, 20, 17),
      lastSeenAt: DateTime.utc(2026, 12, 19, 18, 30),
      isCurrent: false,
    ),
    DeviceSessionResponse(
      id: 'mock-session-web',
      userAgent: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) Chrome/131.0',
      createdAt: DateTime.utc(2026, 11, 2, 12),
      lastSeenAt: DateTime.utc(2026, 11, 2, 12, 20),
      isCurrent: false,
    ),
  ];

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  @override
  Future<Result<List<DeviceSessionResponse>>> list() async {
    await _wait();
    return Ok(List.unmodifiable(_sessions));
  }

  @override
  Future<Result<void>> revoke(String sessionId) async {
    await _wait();
    final before = _sessions.length;
    _sessions.removeWhere((s) => s.id == sessionId);
    if (_sessions.length == before) {
      return const Err(
        NotFoundFailure(code: 'NOT_FOUND', message: 'Session not found.'),
      );
    }
    return const Ok(null);
  }
}
