import 'package:fleet_web/overview/fleet_map.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'helpers.dart';

class _Live extends MockFleetRepository {
  _Live(super.backend, {required super.tokens, required this.change});

  final List<LiveTripResponse> Function(List<LiveTripResponse> trips) change;

  @override
  Future<Result<List<LiveTripResponse>>> liveTrips(String fleetId) async =>
      switch (await super.liveTrips(fleetId)) {
        Ok(:final value) => Ok(change(value)),
        final failed => failed,
      };
}

Future<void> _pump(
  WidgetTester tester,
  List<LiveTripResponse> Function(List<LiveTripResponse> trips) change,
) => pumpFleetApp(
  tester,
  signInAs: MockBackend.fleetOwnerPhone,
  overrides: [
    fleetRepositoryProvider.overrideWith(
      (ref) => _Live(
        ref.watch(mockBackendProvider),
        tokens: () => ref.read(tokenManagerProvider),
        change: change,
      ),
    ),
  ],
);

void main() {
  testWidgets('every vehicle is on the map, in view, with what it says', (
    tester,
  ) async {
    await _pump(tester, (t) => t);
    final map = tester.getRect(find.byType(FleetMap));
    for (final plate in ['GR 4821-22', 'GN 7781-22']) {
      final pin = find.descendant(
        of: find.byType(FleetMap),
        matching: find.text(plate),
      );
      expect(map.contains(tester.getCenter(pin)), isTrue, reason: plate);
    }
    expect(
      find.bySemanticsLabel('GN 7781-22, No signal, last seen Today, 09:51'),
      findsOneWidget,
    );
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(find.textContaining('sent a position'), findsNothing);
  });

  testWidgets('moving the map offers Show all, which brings them back', (
    tester,
  ) async {
    await _pump(tester, (t) => t);
    MapCamera camera() =>
        MapCamera.of(tester.element(find.byType(MarkerLayer)));
    final before = camera().zoom;
    expect(find.text('Show all'), findsNothing);
    await tapText(tester, '+');
    expect(camera().zoom, closeTo(before + 1, 0.001));
    await tapText(tester, 'Show all');
    expect(camera().zoom, closeTo(before, 0.001));
    expect(find.text('Show all'), findsNothing);
    await tester.drag(find.byType(FlutterMap), const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(find.text('Show all'), findsOneWidget);
  });

  testWidgets('a vehicle with no position is only in the list', (tester) async {
    await _pump(
      tester,
      (t) => [t.first, t.last.copyWith(latitude: null, longitude: null)],
    );
    expect(find.text('GN 7781-22'), findsOneWidget);
    expect(find.text('GR 4821-22'), findsNWidgets(2));
    expect(
      find.text('1 of 2 vehicles sent a position. The rest are in the list.'),
      findsOneWidget,
    );
  });

  testWidgets('no positions, or nobody on the road: no map', (tester) async {
    await _pump(
      tester,
      (t) => [for (final x in t) x.copyWith(latitude: null, longitude: null)],
    );
    expect(find.byType(FleetMap), findsNothing);
    expect(find.text('GR 4821-22'), findsOneWidget);
  });

  testWidgets('phone width at 1.3x text fits', (tester) async {
    await pumpFleetApp(
      tester,
      signInAs: MockBackend.fleetOwnerPhone,
      size: phone,
      textScale: 1.3,
    );
    await tester.scrollUntilVisible(
      find.byType(FleetMap),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
