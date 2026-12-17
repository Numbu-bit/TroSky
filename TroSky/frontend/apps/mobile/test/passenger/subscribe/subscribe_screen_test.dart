import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/subscribe/data/subscription_repository.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'subscribe_test_helpers.dart';

Future<void> _open(
  WidgetTester tester, {
  SubscriptionRepository repo = const MockSubscriptionRepository(),
  RecordingTelemetry? telemetry,
  Size size = const Size(390, 3000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(subscribeHost(repo: repo, telemetry: telemetry));
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the design: route, days, times, plans and the button', (
    tester,
  ) async {
    final telemetry = RecordingTelemetry();
    await _open(tester, telemetry: telemetry);
    expect(find.text('Subscribe Commute'), findsOneWidget);
    expect(find.text('Madina Junction, Accra'), findsOneWidget);
    expect(find.text('Airport Hills, Accra'), findsOneWidget);
    for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat']) {
      expect(find.text(d), findsOneWidget);
    }
    // The chosen time shows in the pill and on its chip.
    expect(find.text('07:15'), findsNWidgets(2));
    expect(find.text('17:30'), findsNWidgets(2));
    expect(find.text('₵68'), findsOneWidget);
    expect(find.text('₵260'), findsOneWidget);
    expect(find.text('You save ₵72 this month'), findsOneWidget);
    expect(find.text('Subscribe — ₵260/month'), findsOneWidget);
    expect(telemetry.events.map((e) => e.name), contains('subscribe_opened'));
  });

  testWidgets('choosing the weekly plan, a day and the times', (tester) async {
    final telemetry = RecordingTelemetry();
    await _open(tester, telemetry: telemetry);
    await _tap(tester, 'Weekly');
    expect(find.text('Subscribe — ₵68/week'), findsOneWidget);
    expect(find.text('You save ₵14 this week'), findsOneWidget);
    await _tap(tester, '06:30');
    expect(find.text('06:30'), findsNWidgets(2));
    await _tap(tester, '18:00');
    expect(find.text('18:00'), findsNWidgets(2));
    await _tap(tester, 'Sat');
    final names = telemetry.events.map((e) => e.name).toList();
    expect(
      names,
      containsAll([
        'subscribe_plan_selected',
        'subscribe_slot_selected',
        'subscribe_day_toggled',
      ]),
    );
    for (final e in telemetry.events) {
      // No places or names in analytics.
      expect(e.params.values.join(' '), isNot(contains('Madina')));
    }
  });

  testWidgets('no day chosen: the button waits and says why', (tester) async {
    await _open(tester);
    for (final d in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri']) {
      await _tap(tester, d);
    }
    expect(find.text('Pick at least one commute day.'), findsOneWidget);
    final button = find.text('Subscribe — ₵260/month');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a demo build says nothing was paid', (tester) async {
    await _open(tester);
    await _tap(tester, 'Subscribe — ₵260/month');
    expect(find.textContaining('nothing was paid'), findsOneWidget);
  });

  testWidgets('live: no prices, and subscriptions are coming soon', (
    tester,
  ) async {
    await _open(tester, repo: const LiveSubscriptionRepository());
    expect(find.text('Price soon'), findsNWidgets(2));
    expect(find.textContaining('₵'), findsNothing);
    expect(find.text('Subscriptions coming soon'), findsOneWidget);
    expect(find.textContaining('as soon as plans open'), findsOneWidget);
    await _tap(tester, 'Subscriptions coming soon');
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('no Home or Work place yet: both rows say so', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      subscribeHost(repo: const MockSubscriptionRepository(), places: const []),
    );
    await tester.pumpAndSettle();
    expect(find.text('Not set yet'), findsNWidgets(2));
  });

  testWidgets('places fail to load: says so, and Retry asks again', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var calls = 0;
    final second = Completer<Result<List<FavouritePlaceResponse>>>();
    await tester.pumpWidget(
      subscribeHost(
        repo: const MockSubscriptionRepository(),
        placesLoader: () {
          calls++;
          return calls == 1
              ? Future.value(const Err(NetworkFailure()))
              : second.future;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("Couldn't load your Home"), findsOneWidget);
    expect(find.text('Not set yet'), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(calls, 2);
    // While it reloads: loading, not "Not set yet".
    expect(find.text('Not set yet'), findsNothing);
    expect(find.text('Loading…'), findsNWidgets(2));
    second.complete(Ok(designPlaces));
    await tester.pumpAndSettle();
    expect(find.text('Madina Junction, Accra'), findsOneWidget);
  });

  testWidgets('screen readers: days and plans say if they are chosen', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await _open(tester);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Mon')),
      matchesSemantics(
        label: 'Mon',
        isButton: true,
        hasSelectedState: true,
        isSelected: true,
        hasTapAction: true,
      ),
    );
    expect(find.bySemanticsLabel('Morning Departure, 06:30'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Monthly'))),
      matchesSemantics(
        label: 'Monthly, BEST VALUE, 20 days × 2 trips, ₵260, Save ₵72',
        isButton: true,
        hasCheckedState: true,
        isChecked: true,
        isInMutuallyExclusiveGroup: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('fits at 1.3x text on a 360 px phone', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(tester, size: const Size(360, 640));
    await tester.drag(
      find.byKey(const Key('subscribeList')),
      const Offset(0, -2000),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
