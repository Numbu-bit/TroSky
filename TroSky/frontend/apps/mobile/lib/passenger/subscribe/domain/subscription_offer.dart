/// How often a commute plan renews.
enum PlanPeriod { weekly, monthly }

/// One plan on Subscribe (P10). Money stays a decimal string, never a
/// double (frontend rule).
class SubscriptionPlan {
  const SubscriptionPlan({
    required this.period,
    required this.days,
    required this.tripsPerDay,
    required this.price,
    required this.saving,
  });

  final PlanPeriod period;

  /// Commute days the plan covers: 5 a week, 20 a month in the design.
  final int days;
  final int tripsPerDay;

  /// GHS, e.g. "260.00".
  final String price;

  /// GHS saved against booking each trip on its own, e.g. "72.00".
  final String saving;
}

/// What the passenger can subscribe to on a route. Null from the live
/// backend until it has subscriptions (gap G14).
class SubscriptionOffer {
  const SubscriptionOffer({required this.weekly, required this.monthly});

  final SubscriptionPlan weekly;
  final SubscriptionPlan monthly;

  SubscriptionPlan plan(PlanPeriod period) => switch (period) {
    PlanPeriod.weekly => weekly,
    PlanPeriod.monthly => monthly,
  };
}
