@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/trosky_mobile_app.dart';

import '../trips/trips_helpers.dart';
import 'reports_helpers.dart';

/// After the trip (decision 61) at the design frame, 390 x 844: help with
/// it, My reports, one report and the detailed rating.
void _goldenTest(
  String description,
  String name,
  Future<void> Function(WidgetTester tester) body,
) {
  testWidgets(description, (tester) async {
    debugDisableShadows = false;
    try {
      await body(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(TroskyMobileApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });
}

void main() {
  const frame = Size(390, 844);

  Future<void> openCompleted(WidgetTester tester) async {
    await openTrips(tester, size: frame, overrides: afterTripOn(FakeReports()));
    await showPast(tester);
    await openBooking(tester, 'Circle', 'Tema');
  }

  _goldenTest(
    'a completed trip: rate, book again, receipt, help',
    'after_trip_details_390',
    (tester) async {
      await openCompleted(tester);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await tester.pumpAndSettle();
    },
  );

  _goldenTest('help: a lost item', 'trip_help_lost_item_390', (tester) async {
    await openCompleted(tester);
    await tester.scrollUntilVisible(
      find.text('Get help with this trip'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    // Clear of the button at the bottom.
    await tester.ensureVisible(find.text('Get help with this trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get help with this trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lost item'));
    await tester.pumpAndSettle();
  });

  _goldenTest('rating, with the details', 'rate_details_390', (tester) async {
    await openCompleted(tester);
    await tester.tap(find.text('Rate your trip').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('4 stars'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Cleanliness, 3 stars'));
    await tester.pumpAndSettle();
  });

  _goldenTest('My reports', 'my_reports_390', (tester) async {
    await openReports(tester, someReports(), size: frame);
  });

  _goldenTest('My reports, none', 'my_reports_empty_390', (tester) async {
    await openReports(tester, FakeReports(), size: frame);
  });

  _goldenTest('one report, answered', 'report_details_390', (tester) async {
    await openReports(tester, someReports(), id: 'r1', size: frame);
  });
}
