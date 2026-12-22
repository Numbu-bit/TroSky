import 'package:fleet_web/common/csv.dart';
import 'package:fleet_web/common/failure_copy.dart';
import 'package:fleet_web/common/fleet_widgets.dart';
import 'package:fleet_web/common/list_filter.dart';
import 'package:fleet_web/l10n/app_localizations.dart';
import 'package:fleet_web/l10n/app_localizations_en.dart';
import 'package:fleet_web/vehicles/document_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'helpers.dart';

const _owner = MockBackend.fleetOwnerPhone;

/// The mock, with writes that can be made to fail.
class _Fleets extends MockFleetRepository {
  _Fleets(super.backend, {required super.tokens});

  AppFailure? failure;
  final List<VehicleUpdateRequest> vehicleEdits = [];

  @override
  Future<Result<VehicleResponse>> updateVehicle(
    String vehicleId,
    VehicleUpdateRequest request,
  ) async {
    vehicleEdits.add(request);
    if (failure case final f?) return Err(f);
    return super.updateVehicle(vehicleId, request);
  }

  @override
  Future<Result<FleetResponse>> updateFleet(
    String fleetId,
    FleetUpdateRequest request,
  ) async {
    if (failure case final f?) return Err(f);
    return super.updateFleet(fleetId, request);
  }

  @override
  Future<Result<SeatLayoutResponse>> setSeatLayout(
    String vehicleId,
    SeatLayoutRequest request,
  ) async {
    if (failure case final f?) return Err(f);
    return super.setSeatLayout(vehicleId, request);
  }
}

void main() {
  late _Fleets fleets;
  Override repo() => fleetRepositoryProvider.overrideWith(
    (ref) => fleets = _Fleets(
      ref.watch(mockBackendProvider),
      tokens: () => ref.read(tokenManagerProvider),
    ),
  );

  Future<void> openVehicle(WidgetTester tester) async {
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
  }

  Future<void> editVehicle(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Edit GR 4821-22'));
    await tester.pumpAndSettle();
  }

  group('editing a vehicle (F-05)', () {
    testWidgets('saves only what changed', (tester) async {
      final app = await pumpFleetApp(
        tester,
        signInAs: _owner,
        overrides: [repo()],
      );
      await openVehicle(tester);
      await editVehicle(tester);
      await tester.enterText(dialogField.at(0), '15');
      await tester.enterText(dialogField.at(2), 'Commuter');
      await tapText(tester, 'Save');
      expect(find.byType(Dialog), findsNothing);
      expect(
        fleets.vehicleEdits.single,
        const VehicleUpdateRequest(capacity: 15, model: 'Commuter'),
      );
      expect(find.textContaining('Commuter'), findsWidgets);
      expect(app.telemetry.names, contains('fleet_vehicle_edited'));
    });

    testWidgets('nothing changed: closes without a call', (tester) async {
      await pumpFleetApp(tester, signInAs: _owner, overrides: [repo()]);
      await openVehicle(tester);
      await editVehicle(tester);
      await tapText(tester, 'Save');
      expect(find.byType(Dialog), findsNothing);
      expect(fleets.vehicleEdits, isEmpty);
    });

    testWidgets('fewer passengers than seats, an emptied value and a bad '
        'year are refused before any call', (tester) async {
      await pumpFleetApp(tester, signInAs: _owner, overrides: [repo()]);
      await openVehicle(tester);
      await editVehicle(tester);
      await tester.enterText(dialogField.at(0), '10');
      await tapText(tester, 'Save');
      expect(find.textContaining('layout has 14 seats'), findsOneWidget);
      await tester.enterText(dialogField.at(0), '14');
      await tester.enterText(dialogField.at(1), '');
      await tapText(tester, 'Save');
      expect(find.textContaining('not left empty'), findsOneWidget);
      await tester.enterText(dialogField.at(3), '1900');
      await tapText(tester, 'Save');
      expect(find.textContaining('not left empty'), findsNothing);
      expect(fleets.vehicleEdits, isEmpty);
    });

    testWidgets('a failed save stays open and says why', (tester) async {
      final app = await pumpFleetApp(
        tester,
        signInAs: _owner,
        overrides: [repo()],
      );
      await openVehicle(tester);
      await editVehicle(tester);
      fleets.failure = const NetworkFailure();
      await tester.enterText(dialogField.at(0), '15');
      await tapText(tester, 'Save');
      expect(find.textContaining("Can't reach TroSky"), findsOneWidget);
      expect(app.telemetry.names, contains('fleet_vehicle_edit_failed'));
    });
  });

  testWidgets('a fleet is renamed from its overview', (tester) async {
    final app = await pumpFleetApp(
      tester,
      signInAs: _owner,
      overrides: [repo()],
    );
    await tapText(tester, 'Edit fleet');
    await tester.enterText(dialogField.first, 'A');
    await tapText(tester, 'Save');
    expect(find.byType(Dialog), findsOneWidget);
    fleets.failure = const NetworkFailure();
    await tester.enterText(dialogField.first, 'Asante Express');
    await tapText(tester, 'Save');
    expect(find.textContaining("Can't reach TroSky"), findsOneWidget);
    fleets.failure = null;
    await tapText(tester, 'Save');
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Asante Express'), findsWidgets);
    expect(
      app.telemetry.names,
      containsAllInOrder(['fleet_edit_failed', 'fleet_edited']),
    );
  });

  testWidgets('a layout the server cannot replace says why', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, overrides: [repo()]);
    await openVehicle(tester);
    await tapText(tester, 'Edit');
    expect(find.textContaining('may refuse a new layout'), findsOneWidget);
    fleets.failure = const ServerFailure(
      code: 'INTERNAL_ERROR',
      message: 'x',
      statusCode: 500,
    );
    await tapText(tester, 'Save');
    expect(find.textContaining('keeps the layout it has'), findsOneWidget);
  });

  group('search and export', () {
    late List<({String name, String csv})> saved;
    var works = true;
    Override saver() => csvSaverProvider.overrideWithValue((name, csv) {
      saved.add((name: name, csv: csv));
      return works;
    });
    setUp(() {
      saved = [];
      works = true;
    });

    testWidgets('vehicles: search, no match, clear, and the export follows', (
      tester,
    ) async {
      final app = await pumpFleetApp(
        tester,
        signInAs: _owner,
        overrides: [saver()],
      );
      await openPage(tester, 'Vehicles');
      await tester.enterText(find.byType(TextField), 'gr4821');
      await tester.pumpAndSettle();
      expect(find.text('GR 4821-22'), findsOneWidget);
      expect(find.text('GW 3390-21'), findsNothing);
      await tapText(tester, 'Export CSV');
      expect(saved.single.name, 'trosky-vehicles-2026-12-15.csv');
      expect(saved.single.csv.trim().split('\r\n'), hasLength(2));
      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('Nothing matches'), findsOneWidget);
      expect(find.text('Export CSV'), findsNothing);
      await tapText(tester, 'Clear search');
      expect(find.text('GW 3390-21'), findsOneWidget);
      expect(
        app.telemetry.names.where((n) => n == 'fleet_list_filtered'),
        hasLength(1),
      );
    });

    testWidgets('vehicles: by status', (tester) async {
      await pumpFleetApp(tester, signInAs: _owner);
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'All statuses');
      await tapText(tester, 'Under review');
      expect(find.text('GR 4821-22'), findsNothing);
      expect(
        find.textContaining(RegExp(r'^G[A-Z] \d{4}-\d\d$')),
        findsOneWidget,
      );
    });

    testWidgets('drivers: a local number finds the stored one', (tester) async {
      await pumpFleetApp(tester, signInAs: _owner, overrides: [saver()]);
      await openPage(tester, 'Drivers');
      await tester.enterText(find.byType(TextField), '020 123');
      await tester.pumpAndSettle();
      expect(find.text('Kofi Boateng'), findsOneWidget);
      await tapText(tester, 'Export CSV');
      expect(saved.single.csv, contains("Kofi Boateng,'+233201234567"));
    });

    testWidgets('earnings: exported; a refused download says so', (
      tester,
    ) async {
      works = false;
      await pumpFleetApp(tester, signInAs: _owner, overrides: [saver()]);
      await openPage(tester, 'Earnings');
      await tapText(tester, 'Export CSV');
      expect(saved.single.csv, contains('86420.50'));
      expect(
        find.text("The file couldn't be saved. Try again."),
        findsOneWidget,
      );
    });

    testWidgets('phone width at 1.3x text fits', (tester) async {
      await pumpFleetApp(tester, signInAs: _owner, size: phone, textScale: 1.3);
      for (final page in ['Vehicles', 'Drivers']) {
        await tester.tap(find.text(page).last);
        await tester.pumpAndSettle();
        expect(find.text('All statuses'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  testWidgets('a long table shows 50 rows, then more', (tester) async {
    tester.view.physicalSize = const Size(1000, 8000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FleetTable(
              columns: const ['A'],
              rows: [
                for (var i = 0; i < 60; i++) [Text('row $i')],
              ],
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('row '), findsNWidgets(50));
    await tester.tap(find.text('Show more (10 left)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('row '), findsNWidgets(60));
    expect(find.textContaining('Show more'), findsNothing);
  });

  testWidgets('a screen reader can press the menu and an alert', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpFleetApp(tester, signInAs: _owner);
    void press(Pattern label) =>
        tester.semantics.tap(find.semantics.byLabel(label).first);
    press('Alerts');
    await tester.pumpAndSettle();
    press(RegExp(r'GR|GW|GE|GT'));
    await tester.pumpAndSettle();
    expect(find.text('Details'), findsOneWidget);
    semantics.dispose();
  });

  test('CSV: quoting, and no formulas', () {
    expect(
      toCsv([
        ['a,b', 'say "hi"', '=1+1', '-2', '@x', 'plain'],
        [' =1', '\n=1', 'a;b'],
      ]),
      '\uFEFF"a,b","say ""hi""",\'=1+1,\'-2,\'@x,plain\r\n'
      '\' =1,"\'\n=1","a;b"\r\n',
    );
  });

  test('matchesQuery', () {
    expect(matchesQuery('', ['x']), isTrue);
    expect(matchesQuery('hiace toyota', ['Toyota', 'Hiace']), isTrue);
    expect(matchesQuery('024 123', ['+233241234567']), isTrue);
    expect(matchesQuery('ford', ['Toyota', null]), isFalse);
  });

  test('an upload over the server limit reads as too large', () {
    expect(PickedDocument.maxBytes, lessThan(5 * 1024 * 1024));
    expect(
      failureCopy(
        AppLocalizationsEn(),
        const ServerFailure(
          code: 'PAYLOAD_TOO_LARGE',
          message: 'x',
          statusCode: 413,
        ),
      ),
      'The file must be 5 MB or smaller.',
    );
  });
}
