import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';
import '../../../app/signed_in_user.dart';

/// The waiting list and route requests. Mock mode keeps them in memory.
final demandRepositoryProvider = Provider<DemandRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => LiveDemandRepository(ref.watch(apiClientProvider)),
    ApiMode.mock => MockDemandRepository(
      latency: ref.watch(mockLatencyProvider),
    ),
  },
);

/// The rides the passenger waits for a seat on.
final waitingListProvider =
    FutureProvider.autoDispose<List<WaitingListEntryResponse>>((ref) async {
      ref.watch(signedInUserIdProvider);
      return switch (await ref.watch(demandRepositoryProvider).waitingList()) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
    }, retry: noRetry);

/// The rides they asked TroSky to run.
final routeRequestsProvider =
    FutureProvider.autoDispose<List<RouteRequestResponse>>((ref) async {
      ref.watch(signedInUserIdProvider);
      return switch (await ref
          .watch(demandRepositoryProvider)
          .routeRequests()) {
        Ok(:final value) => value,
        Err(:final failure) => throw failure,
      };
    }, retry: noRetry);
