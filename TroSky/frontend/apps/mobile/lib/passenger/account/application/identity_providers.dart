import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';
import '../../../app/signed_in_user.dart';

/// The optional Ghana Card check. Mock mode keeps it in memory.
final ghanaCardRepositoryProvider = Provider<GhanaCardRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveGhanaCardRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => MockGhanaCardRepository(
      latency: ref.watch(mockLatencyProvider),
    ),
  },
);

/// Where the Ghana Card check stands: drives the Profile header pill, the
/// Verify card and the Ghana Card screen.
/// Keyed on the signed-in user, so the next account on the phone never
/// sees the last one's status.
final ghanaCardStatusProvider = FutureProvider<Result<GhanaCardStatusResponse>>(
  (ref) {
    ref.watch(signedInUserIdProvider);
    return ref.watch(ghanaCardRepositoryProvider).status();
  },
  retry: noRetry,
);

/// People SOS alerts are texted to.
final trustedContactsRepositoryProvider = Provider<TrustedContactsRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveTrustedContactsRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => MockTrustedContactsRepository(
      latency: ref.watch(mockLatencyProvider),
    ),
  },
);

final trustedContactsProvider =
    FutureProvider.autoDispose<Result<List<EmergencyContactResponse>>>((ref) {
      ref.watch(signedInUserIdProvider);
      return ref.watch(trustedContactsRepositoryProvider).list();
    }, retry: noRetry);

/// The phones and browsers signed in to this account (audit 04, P1 #18).
final deviceSessionRepositoryProvider = Provider<DeviceSessionRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveDeviceSessionRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => MockDeviceSessionRepository(
      latency: ref.watch(mockLatencyProvider),
    ),
  },
);

/// This account's signed-in devices: this one first, then most recently
/// active.
final deviceSessionsProvider =
    FutureProvider.autoDispose<Result<List<DeviceSessionResponse>>>((
      ref,
    ) async {
      ref.watch(signedInUserIdProvider);
      final result = await ref.watch(deviceSessionRepositoryProvider).list();
      return switch (result) {
        Ok(:final value) => Ok(
          [...value]..sort((a, b) {
            if (a.isCurrent != b.isCurrent) return a.isCurrent ? -1 : 1;
            return b.lastSeenAt.compareTo(a.lastSeenAt);
          }),
        ),
        Err(:final failure) => Err(failure),
      };
    }, retry: noRetry);

/// Changing the number the account signs in with.
final phoneChangeRepositoryProvider = Provider<PhoneChangeRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LivePhoneChangeRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => const MockPhoneChangeRepository(),
  },
);
