// "Something went wrong, try again" (lib/app/crash_screen.dart).

import 'package:flutter/material.dart';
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

/// Fails to build the first time; builds the app after that.
class _Flaky extends StatelessWidget {
  const _Flaky(this.builds);

  final List<int> builds;

  @override
  Widget build(BuildContext context) {
    builds.add(builds.length);
    if (builds.length == 1) throw StateError('broken screen');
    return const MaterialApp(home: Text('The app'));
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
      // The test framework checks ErrorWidget.builder is back to normal
      // before tearDown runs, so it is restored here.
      final original = ErrorWidget.builder;
      installCrashScreen(always: true);
      try {
        await _failToBuildThenRetry(tester);
      } finally {
        ErrorWidget.builder = original;
      }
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
