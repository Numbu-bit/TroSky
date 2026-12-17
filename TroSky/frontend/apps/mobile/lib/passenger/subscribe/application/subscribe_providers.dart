import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart' show noRetry;
import '../data/subscription_repository.dart';
import '../domain/subscription_offer.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => switch (ref.watch(envProvider).apiMode) {
    ApiMode.live => const LiveSubscriptionRepository(),
    ApiMode.mock => const MockSubscriptionRepository(),
  },
);

final subscriptionOfferProvider =
    FutureProvider.autoDispose<SubscriptionOffer?>(
      (ref) => ref.watch(subscriptionRepositoryProvider).offer(),
      retry: noRetry,
    );
