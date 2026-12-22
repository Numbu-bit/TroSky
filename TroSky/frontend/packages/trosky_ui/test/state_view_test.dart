import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_ui/trosky_ui.dart';

Future<void> _pump(WidgetTester tester, Widget child, {double scale = 1}) =>
    tester.pumpWidget(
      MaterialApp(
        theme: TroskyTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Scaffold(body: child),
        ),
      ),
    );

void main() {
  testWidgets('state view: title, message, icon and one action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await _pump(
      tester,
      TroskyStateView(
        icon: TroskyIcons.bell(color: TroskyColors.navySlate, size: 36),
        title: 'No trips yet',
        message: 'Book one to see it here.',
        actionLabel: 'Find a ride',
        onAction: () => taps++,
      ),
    );
    expect(find.byType(TroskyStatusTile), findsOneWidget);
    expect(
      tester.getSemantics(find.text('No trips yet')),
      isSemantics(
        label: 'No trips yet\nBook one to see it here.',
        isLiveRegion: true,
      ),
    );
    await tester.tap(find.text('Find a ride'));
    expect(taps, 1);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('state view: no button without an action', (tester) async {
    await _pump(
      tester,
      const TroskyStateView(title: 'Nothing here', actionLabel: 'Retry'),
    );
    expect(find.byType(TroskyButton), findsNothing);
  });

  testWidgets('state view: scrolls instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(320, 260);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pump(
      tester,
      TroskyStateView(
        icon: TroskyIcons.bell(color: TroskyColors.navySlate, size: 36),
        title: 'Couldn’t load your trips',
        message: 'Check your connection and try again in a moment.',
        actionLabel: 'Retry',
        onAction: () {},
      ),
      scale: 2,
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Retry'),
      80,
      scrollable: find.byType(Scrollable).first,
    );
  });

  testWidgets('state view: a pull refreshes', (tester) async {
    var refreshes = 0;
    await _pump(
      tester,
      RefreshIndicator(
        onRefresh: () async => refreshes++,
        child: const TroskyStateView(title: 'No notifications yet.'),
      ),
    );
    await tester.fling(
      find.text('No notifications yet.'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(refreshes, 1);
  });

  testWidgets('inline error: Retry is a full-size, readable target', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var retries = 0;
    await _pump(
      tester,
      TroskyInlineError(
        message: 'Couldn’t load.',
        retryLabel: 'Retry',
        onRetry: () => retries++,
      ),
    );
    await tester.tap(find.text('Retry'));
    expect(retries, 1);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });

  testWidgets('loading blocks: one label, and no overflow when short', (
    tester,
  ) async {
    await _pump(
      tester,
      const SizedBox(
        height: 100,
        child: TroskyLoadingBlocks(label: 'Loading', count: 5),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(TroskySkeleton), findsNWidgets(5));
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
  });
}
