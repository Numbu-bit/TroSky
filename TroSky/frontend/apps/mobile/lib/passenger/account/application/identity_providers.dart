import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';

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
    ref.watch(_signedInUserId);
    return ref.watch(ghanaCardRepositoryProvider).status();
  },
  retry: noRetry,
);

final _signedInUserId = Provider<String?>(
  (ref) => switch (ref.watch(sessionControllerProvider).value) {
    SessionAuthenticated(:final user) => user.id,
    _ => null,
  },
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
      ref.watch(_signedInUserId);
      return ref.watch(trustedContactsRepositoryProvider).list();
    }, retry: noRetry);
