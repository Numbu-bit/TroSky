@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/subscribe/data/subscription_repository.dart';
import 'package:mobile/passenger/subscribe/presentation/subscribe_screen.dart';

import 'subscribe_test_helpers.dart';

/// Subscribe (P10) at the design frame, 390 x 844: the top, scrolled to the
/// plans, and a live build (no plans yet, gap G14).
void main() {
  Future<void> shot(
    WidgetTester tester,
    String name, {
    SubscriptionRepository repo = const MockSubscriptionRepository(),
    bool scrolled = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    debugDisableShadows = false;
    try {
      await tester.pumpWidget(subscribeHost(repo: repo));
      await tester.pumpAndSettle();
      if (scrolled) {
        await tester.drag(
          find.byKey(const Key('subscribeList')),
          const Offset(0, -3000),
        );
        await tester.pumpAndSettle();
      }
      await expectLater(
        find.byType(SubscribeScreen),
        matchesGoldenFile('goldens/$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  }

  testWidgets('top', (tester) => shot(tester, 'subscribe_top_390'));
  testWidgets(
    'plans',
    (tester) => shot(tester, 'subscribe_plans_390', scrolled: true),
  );
  testWidgets(
    'live, plans not open yet',
    (tester) => shot(
      tester,
      'subscribe_live_390',
      repo: const LiveSubscriptionRepository(),
      scrolled: true,
    ),
  );
}
