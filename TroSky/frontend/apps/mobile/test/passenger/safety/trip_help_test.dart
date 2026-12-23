// Help with a trip and My reports (decision 61), in the whole app.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/safety/presentation/my_reports_screen.dart';
import 'package:mobile/passenger/safety/presentation/trip_help_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../trips/trips_helpers.dart';
import 'reports_helpers.dart';

Future<void> _openHelp(
  WidgetTester tester,
  FakeReports safety, {
  Size size = const Size(390, 1200),
}) async {
  await openTrips(tester, size: size, overrides: afterTripOn(safety));
  await showPast(tester);
  await openBooking(tester, 'Circle', 'Tema');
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
  expect(find.byType(TripHelpScreen), findsOneWidget);
}

const _what = 'I left a black umbrella under seat 4.';

TroskyButton _sendReply(WidgetTester tester) => tester.widget<TroskyButton>(
  find.widgetWithText(TroskyButton, 'Send reply'),
);

void main() {
  group('Get help with this trip', () {
    testWidgets('a lost item is filed on the booking, then My reports', (
      tester,
    ) async {
      final safety = FakeReports();
      await _openHelp(tester, safety);

      // Nothing goes without a topic and some detail.
      await tester.enterText(find.byType(TextField), _what);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send to TroSky support'));
      await tester.pumpAndSettle();
      expect(safety.filed, isEmpty);

      await tester.tap(find.text('Lost item'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send to TroSky support'));
      await tester.pumpAndSettle();

      final filed = safety.filed.single;
      expect(filed.bookingId, isNotNull);
      expect(filed.category, ComplaintCategory.lostItem);
      expect(filed.subject, startsWith('Lost item (TS-'));
      expect(filed.description, _what);
      expect(find.byType(TripHelpScreen), findsNothing);
      expect(find.byType(MyReportsScreen), findsOneWidget);
      expect(find.text(filed.subject), findsOneWidget);
    });

    testWidgets('a failed send says so, keeps the text and can go again', (
      tester,
    ) async {
      final safety = FakeReports()..failures.add(const NetworkFailure());
      await _openHelp(tester, safety);
      await tester.tap(find.text('Driver'));
      await tester.enterText(find.byType(TextField), _what);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send to TroSky support'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't submit. Please try again."), findsOneWidget);
      expect(find.text(_what), findsOneWidget);

      await tester.tap(find.text('Send to TroSky support'));
      await tester.pumpAndSettle();
      expect(safety.filed, hasLength(2));
      expect(safety.filed.last.category, ComplaintCategory.driverConduct);
      expect(find.byType(MyReportsScreen), findsOneWidget);
    });

    testWidgets('safety points to 112 and SOS first', (tester) async {
      await _openHelp(tester, FakeReports());
      expect(find.textContaining('112'), findsNothing);
      await tester.tap(find.text('Safety'));
      await tester.pumpAndSettle();
      expect(find.textContaining('112'), findsOneWidget);
    });

    testWidgets('no overflow at 360 x 640 and text scale 1.3', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _openHelp(tester, FakeReports(), size: const Size(360, 640));
      await tester.tap(find.text('Lost item'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('My reports', () {
    testWidgets('each report with where it stands; one opens', (tester) async {
      await openReports(tester, someReports());
      expect(find.text('Lost item (TS-9PLM)'), findsOneWidget);
      expect(find.text('In review'), findsOneWidget);
      expect(find.text('Resolved'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      await tester.tap(find.text('Lost item (TS-9PLM)'));
      await tester.pumpAndSettle();
      expect(find.byType(ReportDetailsScreen), findsOneWidget);
      expect(find.text(_what), findsOneWidget);
      expect(find.textContaining('We asked the driver'), findsOneWidget);
    });

    testWidgets('none yet', (tester) async {
      await openReports(tester, FakeReports());
      expect(find.text('No reports yet'), findsOneWidget);
    });

    testWidgets('a failure, then Retry', (tester) async {
      await openReports(
        tester,
        someReports()..failures.add(const NetworkFailure()),
      );
      expect(find.text("We couldn't load this"), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('In review'), findsOneWidget);
    });

    testWidgets('the next page: a failure keeps the list, then it loads', (
      tester,
    ) async {
      final safety = FakeReports([
        for (var i = 0; i < 23; i++) report('r$i', subject: 'Report $i'),
      ]);
      await openReports(tester, safety, size: const Size(390, 1500));
      expect(find.text('Report 19'), findsOneWidget);
      expect(find.text('Report 20'), findsNothing);

      safety.failures.add(const NetworkFailure());
      await tester.tap(find.text('Show more'));
      await tester.pumpAndSettle();
      expect(find.textContaining("couldn't load more"), findsOneWidget);
      expect(find.text('Report 19'), findsOneWidget);

      await tester.tap(find.text('Show more'));
      await tester.pumpAndSettle();
      expect(find.text('Report 22'), findsOneWidget);
      expect(find.text('Show more'), findsNothing);
    });

    testWidgets('no overflow at 360 x 640 and text scale 1.3', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openReports(tester, someReports(), size: const Size(360, 640));
      expect(tester.takeException(), isNull);
    });
  });

  group('one report', () {
    testWidgets('no reply yet', (tester) async {
      await openReports(tester, FakeReports([report('r1')]), id: 'r1');
      expect(find.textContaining('No reply yet'), findsOneWidget);
    });

    testWidgets('closed: how it was settled', (tester) async {
      await openReports(
        tester,
        FakeReports([
          report(
            'r1',
            status: ComplaintStatus.resolved,
            resolutionNotes: 'Your umbrella is at the Tema office.',
          ),
        ]),
        id: 'r1',
      );
      expect(find.text('Your umbrella is at the Tema office.'), findsOneWidget);
      expect(find.textContaining('No reply yet'), findsNothing);
    });

    testWidgets('write back: it shows under You, and the box empties', (
      tester,
    ) async {
      final safety = someReports();
      await openReports(tester, safety, id: 'r1', size: const Size(390, 1200));
      expect(find.text('TroSky support'), findsOneWidget);
      expect(_sendReply(tester).onPressed, isNull); // Nothing typed yet.
      await tester.enterText(find.byType(TextField), '  It has a red strap. ');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      expect(safety.written, ['It has a red strap.']);
      expect(find.text('You'), findsOneWidget);
      expect(find.text('It has a red strap.'), findsOneWidget);
      expect(_sendReply(tester).onPressed, isNull);
    });

    testWidgets('a reply that fails stays typed, then sends', (tester) async {
      final safety = someReports();
      await openReports(tester, safety, id: 'r1', size: const Size(390, 1200));
      safety.failures.add(const NetworkFailure());
      await tester.enterText(find.byType(TextField), 'Any news?');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      expect(find.textContaining("couldn't send your reply"), findsOneWidget);
      expect(find.text('Any news?'), findsOneWidget);
      await tester.tap(find.text('Send reply'));
      await tester.pumpAndSettle();
      expect(safety.written, ['Any news?']);
      expect(find.textContaining("couldn't send your reply"), findsNothing);
    });

    testWidgets('resolved: writing back opens it again', (tester) async {
      await openReports(
        tester,
        someReports(),
        id: 'r2',
        size: const Size(390, 1200),
      );
      expect(find.textContaining('open this report again'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('closed by support: no box, and why', (tester) async {
      await openReports(
        tester,
        someReports(),
        id: 'r3',
        size: const Size(390, 1200),
      );
      expect(find.byType(TextField), findsNothing);
      expect(find.textContaining('takes no more replies'), findsOneWidget);
    });

    testWidgets("the replies didn't load: the report shows, and says so", (
      tester,
    ) async {
      await openReports(tester, someReports()..repliesFail = true, id: 'r1');
      expect(find.text(_what), findsOneWidget);
      expect(find.textContaining("couldn't load the replies"), findsOneWidget);
    });
  });
}
