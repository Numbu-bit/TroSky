import 'dart:async';

import 'package:fleet_web/app/routes.dart';
import 'package:fleet_web/common/fleet_widgets.dart';
import 'package:fleet_web/overview/fleet_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'helpers.dart';

const _offline = Err<Never>(
  NetworkFailure(code: 'NETWORK_ERROR', message: 'offline'),
);
const _offlineCopy = "Can't reach TroSky. Check your connection and try again.";

/// The mock, with calls that fail while their name is in [failing], and
/// the totals held back while [hold] is open.
class _Flaky extends MockFleetRepository {
  _Flaky(super.backend, {required super.tokens});

  final Set<String> failing = {};

  @override
  Future<Result<List<LiveTripResponse>>> liveTrips(String fleetId) async =>
      failing.contains('live') ? _offline : super.liveTrips(fleetId);
  Completer<void>? hold;
  bool loseCreateAnswer = false;

  @override
  Future<Result<FleetResponse>> createFleet(FleetCreateRequest request) async {
    final made = await super.createFleet(request);
    return loseCreateAnswer ? _offline : made;
  }

  @override
  Future<Result<FleetSummaryResponse>> fleetAnalytics(String fleetId) async {
    await hold?.future;
    return failing.contains('analytics')
        ? _offline
        : super.fleetAnalytics(fleetId);
  }

  @override
  Future<Result<List<VehicleResponse>>> listVehicles(String fleetId) async =>
      failing.contains('vehicles') ? _offline : super.listVehicles(fleetId);

  @override
  Future<Result<List<FleetDriverResponse>>> fleetDrivers(
    String fleetId,
  ) async =>
      failing.contains('drivers') ? _offline : super.fleetDrivers(fleetId);

  @override
  Future<Result<List<VehicleDocumentResponse>>> listVehicleDocuments(
    String vehicleId,
  ) async => failing.contains('documents')
      ? _offline
      : super.listVehicleDocuments(vehicleId);

  @override
  Future<Result<SeatLayoutResponse>> getSeatLayout(String vehicleId) async =>
      failing.contains('seats') ? _offline : super.getSeatLayout(vehicleId);
}

/// The app's repository, once the app has built it.
late _Flaky _repo;

Future<({_Flaky Function() repo, FakeTelemetry telemetry})> _pump(
  WidgetTester tester, {
  String signInAs = MockBackend.fleetOwnerPhone,
  Set<String> failing = const {},
  Completer<void>? hold,
}) async {
  final app = await pumpFleetApp(
    tester,
    signInAs: signInAs,
    overrides: [
      fleetRepositoryProvider.overrideWith((ref) {
        return _repo =
            _Flaky(
                ref.watch(mockBackendProvider),
                tokens: () => ref.read(tokenManagerProvider),
              )
              ..failing.addAll(failing)
              ..hold = hold;
      }),
    ],
  );
  return (repo: () => _repo, telemetry: app.telemetry);
}

/// A new owner with one empty fleet.
Future<void> _emptyFleet(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField).first, 'Mensah Shuttles');
  await tapText(tester, 'Continue');
  await tapText(tester, 'New fleet');
  await tester.enterText(find.byType(TextField).first, 'Kumasi Express');
  await tapText(tester, 'Create fleet');
}

/// Skeletons pulse for as long as they show, so pumpAndSettle would never
/// return while the data is held back; with reduce motion they are still.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('loading: the overview shows skeletons, never a bare spinner', (
    tester,
  ) async {
    _reduceMotion(tester);
    final hold = Completer<void>();
    await _pump(tester, hold: hold);
    expect(find.byType(FleetLoadingRows), findsWidgets);
    expect(find.text('₵86,420.50'), findsNothing);
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('₵86,420.50'), findsOneWidget);
  });

  testWidgets('empty: a new fleet has no vehicles and no drivers', (
    tester,
  ) async {
    await _pump(tester, signInAs: MockBackend.passengerPhone);
    await _emptyFleet(tester);
    await openPage(tester, 'Vehicles');
    expect(find.text('No vehicles yet'), findsOneWidget);
    await openPage(tester, 'Drivers');
    expect(find.text('No drivers yet'), findsOneWidget);
    expect(
      find.text('Add a vehicle first, then assign drivers to it.'),
      findsOneWidget,
    );
  });

  testWidgets('a live refresh that fails keeps the map and list, and says so', (
    tester,
  ) async {
    final app = await _pump(tester);
    expect(find.byType(FleetMap), findsOneWidget);
    final plates = find.textContaining(RegExp(r'^G[RWET] ')).evaluate().length;
    app.repo().failing.add('live');
    await tapText(tester, 'Refresh');
    expect(
      find.text("Couldn't refresh. This may be out of date."),
      findsOneWidget,
    );
    expect(tester.widget<FleetMap>(find.byType(FleetMap)).outOfDate, isTrue);
    expect(
      find.textContaining(RegExp(r'^G[RWET] ')).evaluate(),
      hasLength(plates),
    );
    expect(find.byType(FleetLoadingRows), findsNothing);

    app.repo().failing.clear();
    await tapText(tester, 'Refresh');
    expect(find.textContaining('out of date'), findsNothing);
  });

  testWidgets('error: the vehicle list offline, then Try again', (
    tester,
  ) async {
    final app = await _pump(tester, failing: {'vehicles'});
    await openPage(tester, 'Vehicles');
    expect(find.text(_offlineCopy), findsOneWidget);
    app.repo().failing.clear();
    await tapText(tester, 'Try again');
    expect(find.text('GR 4821-22'), findsOneWidget);
    expect(app.telemetry.names, contains('fleet_retry'));
  });

  testWidgets('error: the driver list offline, then Try again', (tester) async {
    final app = await _pump(tester, failing: {'drivers'});
    await openPage(tester, 'Drivers');
    expect(find.text(_offlineCopy), findsOneWidget);
    app.repo().failing.clear();
    await tapText(tester, 'Try again');
    expect(find.text('Kofi Boateng'), findsOneWidget);
  });

  testWidgets('error: documents and seats fail on their own cards', (
    tester,
  ) async {
    final app = await _pump(tester, failing: {'documents', 'seats'});
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
    // The rest of the page still shows.
    expect(find.text('Toyota'), findsOneWidget);
    expect(find.text(_offlineCopy), findsNWidgets(2));
    app.repo().failing.clear();
    await tapText(tester, 'Try again');
    await tapText(tester, 'Try again');
    expect(find.text('Insurance'), findsOneWidget);
    expect(find.text('14 seats in 5 rows of 3 · Hiace 14'), findsOneWidget);
  });

  testWidgets('a vehicle that is not the owner\'s: not found, no retry', (
    tester,
  ) async {
    await _pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(FleetPageTitle).first),
    );
    container
        .read(routerProvider)
        .go('/vehicles/00000000-0000-4000-8000-000000000000');
    await tester.pumpAndSettle();
    expect(
      find.text("We couldn't find that. It may have been removed."),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('a lost answer to New fleet does not make a second fleet', (
    tester,
  ) async {
    final app = await _pump(tester, signInAs: MockBackend.passengerPhone);
    await tester.enterText(find.byType(TextField).first, 'Mensah Shuttles');
    await tapText(tester, 'Continue');
    app.repo().loseCreateAnswer = true;
    await tapText(tester, 'New fleet');
    await tester.enterText(find.byType(TextField).first, 'Kumasi Express');
    await tapText(tester, 'Create fleet');
    // Made once, found again, and opened: no error to press again on.
    expect(find.text('On the road now'), findsOneWidget);
    expect(app.telemetry.names, contains('fleet_created'));
    final fleets = await app.repo().listFleets();
    expect(fleets.valueOrNull, hasLength(1));
  });

  group('owner pages (V4, V6, V7)', () {
    Map<String, Object?> retried(FakeTelemetry t) =>
        t.events.lastWhere((e) => e.name == 'fleet_retry').params;

    testWidgets('loading: Earnings shows skeletons until the totals come', (
      tester,
    ) async {
      _reduceMotion(tester);
      final hold = Completer<void>();
      await _pump(tester, hold: hold);
      await openPage(tester, 'Earnings');
      expect(find.byType(FleetLoadingRows), findsWidgets);
      expect(find.text('Total passenger fares'), findsNothing);
      hold.complete();
      await tester.pumpAndSettle();
      expect(find.text('Total passenger fares'), findsOneWidget);
    });

    testWidgets('error: Earnings offline, then Try again', (tester) async {
      final app = await _pump(tester, failing: {'analytics'});
      await openPage(tester, 'Earnings');
      expect(find.text(_offlineCopy), findsOneWidget);
      app.repo().failing.clear();
      await tapText(tester, 'Try again');
      expect(find.text('Total passenger fares'), findsOneWidget);
      expect(retried(app.telemetry), {'screen': 'earnings'});
    });

    testWidgets('error: no vehicle papers load, then Try again', (
      tester,
    ) async {
      final app = await _pump(tester, failing: {'documents'});
      await openPage(tester, 'Alerts');
      expect(find.text(_offlineCopy), findsOneWidget);
      app.repo().failing.clear();
      await tapText(tester, 'Try again');
      expect(find.text('4 urgent items need attention'), findsOneWidget);
      expect(retried(app.telemetry), {'screen': 'alerts'});
    });

    testWidgets('empty: a new fleet has nothing to report or earn', (
      tester,
    ) async {
      await _pump(tester, signInAs: MockBackend.passengerPhone);
      await _emptyFleet(tester);
      await openPage(tester, 'Alerts');
      expect(find.text('All papers are in order'), findsOneWidget);
      expect(find.text('Nothing urgent'), findsOneWidget);
      await openPage(tester, 'Earnings');
      expect(find.text('₵0.00'), findsNWidgets(2));
      expect(find.text('0 trips completed'), findsOneWidget);
    });

    testWidgets('error: Account totals offline, then Try again', (
      tester,
    ) async {
      final app = await _pump(tester, failing: {'analytics'});
      await tapText(tester, 'Asante Transport Ltd');
      expect(find.text('Fleet summary'), findsOneWidget);
      expect(find.text(_offlineCopy), findsWidgets);
      app.repo().failing.clear();
      await tapText(tester, 'Try again');
      expect(find.text('₵86,420.50'), findsOneWidget);
      expect(retried(app.telemetry), {'screen': 'account_totals'});
      expect(
        app.telemetry.events
            .singleWhere((e) => e.name == 'fleet_account_opened')
            .params,
        {'from': 'sidebar'},
      );
    });
  });
}
