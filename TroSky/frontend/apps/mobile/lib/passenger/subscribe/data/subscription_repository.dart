import '../domain/subscription_offer.dart';

/// Commute subscriptions (P10). The backend has none yet (gap G14,
/// docs/backend-requests.md E3), so the live twin offers nothing and the
/// screen says "coming soon"; the mock twin shows the design's plans.
abstract interface class SubscriptionRepository {
  /// The plans for the passenger's commute, or null when subscribing
  /// isn't open.
  Future<SubscriptionOffer?> offer();
}

/// Live: no endpoint exists, so nothing is offered and no request is sent.
class LiveSubscriptionRepository implements SubscriptionRepository {
  const LiveSubscriptionRepository();

  @override
  Future<SubscriptionOffer?> offer() async => null;
}

/// Mock: the prices drawn in P10 (Madina Junction to Airport Hills).
class MockSubscriptionRepository implements SubscriptionRepository {
  const MockSubscriptionRepository();

  @override
  Future<SubscriptionOffer?> offer() async => const SubscriptionOffer(
    weekly: SubscriptionPlan(
      period: PlanPeriod.weekly,
      days: 5,
      tripsPerDay: 2,
      price: '68.00',
      saving: '14.00',
    ),
    monthly: SubscriptionPlan(
      period: PlanPeriod.monthly,
      days: 20,
      tripsPerDay: 2,
      price: '260.00',
      saving: '72.00',
    ),
  );
}
