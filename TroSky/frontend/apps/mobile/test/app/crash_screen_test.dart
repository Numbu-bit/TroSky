// "Something went wrong, try again" (lib/app/crash_screen.dart).

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/crash_screen.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _Events implements TelemetryService {
  final List<TelemetryEvent> events = [];

  @override
  void emit(TelemetryEvent event) => events.add(event);

  List<String> get names => [for (final e in events) e.name];
}

/// Fails to build the first [failures] times; builds the app after that.
class _Flaky extends StatelessWidget {
  const _Flaky(this.builds, {this.failures = 1});

  final List<int> builds;
  final int failures;

  @override
  Widget build(BuildContext context) {
    builds.add(builds.length);
    if (builds.length <= failures) throw StateError('broken screen');
    return const MaterialApp(home: Text('The app'));
  }
}

/// Runs [body] with the crash screen installed. The test framework checks
/// ErrorWidget.builder is back to normal before tearDown runs, so it is
/// restored here.
Future<void> _withCrashScreen(Future<void> Function() body) async {
  final original = ErrorWidget.builder;
  installCrashScreen(always: true);
  try {
    await body();
  } finally {
    ErrorWidget.builder = original;
  }
}

Widget _screen({required VoidCallback onRetry}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: CrashScreen(onRetry: onRetry),
);

void main() {
  group('CrashScreen', () {
    testWidgets('says what happened and offers to try again', (tester) async {
      var retried = 0;
      await tester.pumpWidget(_screen(onRetry: () => retried++));

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text(
          'Sorry about that. Try again, and if it keeps happening, close '
          'TroSky and open it again.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Try again'));
      expect(retried, 1);
    });

    testWidgets('asks for dark status bar icons', (tester) async {
      await tester.pumpWidget(_screen(onRetry: () {}));

      final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
        find.byType(AnnotatedRegion<SystemUiOverlayStyle>).first,
      );
      expect(region.value, TroskySystemUi.darkIcons);
    });

    testWidgets('the title is a heading for screen readers', (tester) async {
      await tester.pumpWidget(_screen(onRetry: () {}));

      expect(
        tester.getSemantics(find.text('Something went wrong')),
        matchesSemantics(label: 'Something went wrong', isHeader: true),
      );
    });

    testWidgets('the button is at least 48 dp tall', (tester) async {
      await tester.pumpWidget(_screen(onRetry: () {}));

      expect(
        tester.getSize(find.byType(TroskyButton)).height,
        greaterThanOrEqualTo(48),
      );
    });

    testWidgets('fits a small phone with text at 130 %', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(360, 640),
            textScaler: TextScaler.linear(1.3),
          ),
          child: _screen(onRetry: () {}),
        ),
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('CrashBoundary', () {
    testWidgets('a screen that fails to build gives way to the crash screen, '
        'and Try again builds the app afresh', (tester) async {
      await _withCrashScreen(() => _failToBuildThenRetry(tester));
    });

    testWidgets('the same failure straight after Try again leaves the app up '
        "with Flutter's grey box, so SOS stays in reach", (tester) async {
      await _withCrashScreen(() async {
        final events = _Events();
        final builds = <int>[];

        await tester.pumpWidget(
          CrashBoundary(telemetry: events, child: _Flaky(builds, failures: 2)),
        );
        expect(tester.takeException(), isA<StateError>());
        await tester.pump();
        await tester.tap(find.text('Try again'));
        await tester.pump();
        expect(tester.takeException(), isA<StateError>());
        await tester.pump();

        expect(find.text('Something went wrong'), findsNothing);
        expect(find.byType(ErrorWidget), findsOneWidget);
        expect(events.names, [
          'crash_screen_shown',
          'crash_screen_retry_tapped',
        ]);
      });
    });

    testWidgets('after that, the app stays up for good, even minutes later', (
      tester,
    ) async {
      final start = DateTime(2026, 12, 15, 9);
      var now = start;
      CrashBoundary.clock = () => now;
      addTearDown(() => CrashBoundary.clock = DateTime.now);

      await _withCrashScreen(() async {
        final events = _Events();
        final builds = <int>[];
        Widget app() => CrashBoundary(
          telemetry: events,
          child: _Flaky(builds, failures: 3),
        );

        await tester.pumpWidget(app());
        expect(tester.takeException(), isA<StateError>());
        await tester.pump();
        await tester.tap(find.text('Try again'));
        await tester.pump();
        expect(tester.takeException(), isA<StateError>());

        // Well past the 30 s window, the broken part is built again.
        now = start.add(const Duration(minutes: 5));
        await tester.pumpWidget(app());
        expect(tester.takeException(), isA<StateError>());
        await tester.pump();

        expect(builds, hasLength(3));
        expect(find.text('Something went wrong'), findsNothing);
        expect(find.byType(ErrorWidget), findsOneWidget);
        expect(
          events.names.where((name) => name == 'crash_screen_shown'),
          hasLength(1),
        );
      });
    });

    testWidgets('when the app failed to start, Try again starts it again', (
      tester,
    ) async {
      final events = _Events();
      var restarts = 0;

      await tester.pumpWidget(
        CrashBoundary.failedToStart(
          telemetry: events,
          onRetry: () => restarts++,
        ),
      );
      expect(find.text('Something went wrong'), findsOneWidget);
      expect(events.events.single.sanitised, {'cause': 'start'});

      await tester.tap(find.text('Try again'));

      expect(restarts, 1);
    });

    testWidgets('once a retried start works, the app shows at once', (
      tester,
    ) async {
      await tester.pumpWidget(CrashBoundary.failedToStart(onRetry: () {}));
      expect(find.text('Something went wrong'), findsOneWidget);

      // What main.dart does when the next start works.
      await tester.pumpWidget(
        const CrashBoundary(child: MaterialApp(home: Text('The app'))),
      );

      expect(find.text('Something went wrong'), findsNothing);
      expect(find.text('The app'), findsOneWidget);
    });

    testWidgets('a second failed start is counted again', (tester) async {
      final events = _Events();

      // main.dart gives each start its own key.
      for (final attempt in [1, 2]) {
        await tester.pumpWidget(
          CrashBoundary.failedToStart(
            key: ValueKey(attempt),
            telemetry: events,
            onRetry: () {},
          ),
        );
      }

      expect(events.names, ['crash_screen_shown', 'crash_screen_shown']);
    });
  });
}

Future<void> _failToBuildThenRetry(WidgetTester tester) async {
  final events = _Events();
  final builds = <int>[];

  await tester.pumpWidget(
    CrashBoundary(telemetry: events, child: _Flaky(builds)),
  );
  expect(tester.takeException(), isA<StateError>());
  await tester.pump();

  expect(find.text('Something went wrong'), findsOneWidget);
  expect(events.names, ['crash_screen_shown']);
  expect(events.events.single.sanitised, {'cause': 'build'});

  await tester.tap(find.text('Try again'));
  await tester.pump();

  expect(find.text('The app'), findsOneWidget);
  expect(builds, hasLength(2));
  expect(events.names.last, 'crash_screen_retry_tapped');
}
