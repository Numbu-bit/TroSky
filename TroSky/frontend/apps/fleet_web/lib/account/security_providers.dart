import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../app/providers.dart';

/// The phones and browsers signed in to this account (`/auth/sessions`).
final deviceSessionRepositoryProvider = Provider<DeviceSessionRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveDeviceSessionRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => MockDeviceSessionRepository(
      latency: ref.watch(mockLatencyProvider),
    ),
  },
);

/// `GET /auth/sessions`: this browser first, then the last used.
final deviceSessionsProvider =
    FutureProvider.autoDispose<List<DeviceSessionResponse>>((ref) async {
      final sessions = unwrap(
        await ref.watch(deviceSessionRepositoryProvider).list(),
      );
      return [...sessions]..sort(
        (a, b) => a.isCurrent != b.isCurrent
            ? (a.isCurrent ? -1 : 1)
            : b.lastSeenAt.compareTo(a.lastSeenAt),
      );
    }, retry: noRetry);
