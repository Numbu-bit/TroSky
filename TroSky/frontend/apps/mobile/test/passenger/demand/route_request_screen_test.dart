import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/demand/presentation/route_request_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'demand_helpers.dart';

void main() {
  late FakeDemand demand;
  setUp(() => demand = FakeDemand());

  Finder field(String name) => find.byKey(Key('routeRequest$name'));

  Future<void> send(WidgetTester tester) async {
    await tester.tap(find.text('Send request'));
    await tester.pumpAndSettle();
  }

  testWidgets('sends the places and note, then lists the request', (
    tester,
  ) async {
    await pumpDemand(
      tester,
      demand,
      const RouteRequestScreen(args: RouteRequestArgs(destination: 'Aburi')),
    );
    await tester.enterText(field('From'), ' Tema ');
    await tester.enterText(field('Note'), 'Weekends');
    await send(tester);

    final sent = demand.requests.single;
    expect(sent.originName, 'Tema');
    expect(sent.destinationName, 'Aburi');
    expect(sent.note, 'Weekends');
    expect(find.text("Thank you. We've got your request."), findsOneWidget);
    expect(find.text('Tema → Aburi'), findsOneWidget);
    expect(find.text('Asked'), findsOneWidget);
  });

  testWidgets('needs both places before sending', (tester) async {
    await pumpDemand(tester, demand, const RouteRequestScreen());
    await tester.enterText(field('From'), 'Tema');
    await send(tester);
    expect(demand.requests, isEmpty);
    expect(find.text('Enter the name of the place.'), findsOneWidget);
  });

  testWidgets('the same place twice: says so and keeps what was typed', (
    tester,
  ) async {
    demand.failure = const ConflictFailure(code: 'SAME_PLACE', message: '');
    await pumpDemand(
      tester,
      demand,
      const RouteRequestScreen(
        args: RouteRequestArgs(origin: 'Tema', destination: 'Tema'),
      ),
    );
    await send(tester);
    expect(find.text('Choose two different places.'), findsOneWidget);
    expect(find.text('Tema'), findsNWidgets(2));
  });

  testWidgets('shows what became of earlier requests', (tester) async {
    demand.asked = [
      for (final status in RouteRequestStatus.values)
        routeRequest(to: status.name, status: status),
    ];
    await pumpDemand(
      tester,
      demand,
      const RouteRequestScreen(),
      size: const Size(390, 1600),
    );
    for (final label in ['Asked', 'Planned', 'Running now', 'Not for now']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('earlier requests that fail to load can be tried again', (
    tester,
  ) async {
    demand
      ..loadFailure = const NetworkFailure()
      ..asked = [routeRequest()];
    await pumpDemand(
      tester,
      demand,
      const RouteRequestScreen(),
      size: const Size(390, 1600),
    );
    expect(find.text("We couldn't load your requests."), findsOneWidget);
    demand.loadFailure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Tema → Aburi'), findsOneWidget);
  });
}
