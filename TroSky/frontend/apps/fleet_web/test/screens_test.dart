import 'dart:async';
import 'dart:typed_data';

import 'package:fleet_web/vehicles/document_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'helpers.dart';

/// Fails every call that lists the owner's fleets.
class _FailingFleets extends MockFleetRepository {
  _FailingFleets(super.backend, {required super.tokens});

  bool fail = true;

  @override
  Future<Result<List<FleetResponse>>> listFleets() async => fail
      ? const Err(NetworkFailure(code: 'NETWORK_ERROR', message: 'offline'))
      : super.listFleets();
}

void main() {
  const owner = MockBackend.fleetOwnerPhone;

  group('F-01 sign in', () {
    testWidgets('a wrong password says so, and never which part', (
      tester,
    ) async {
      final app = await pumpFleetApp(tester);
      expect(find.text('Fleet Console'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '0271234567');
      await tester.enterText(find.byType(TextField).last, 'wrong-password');
      await tapText(tester, 'Sign in');
      expect(
        find.text("That phone number or email and password don't match."),
        findsOneWidget,
      );
      expect(app.telemetry.names, contains('fleet_sign_in_failed'));
    });

    testWidgets('empty fields are caught before any call', (tester) async {
      final app = await pumpFleetApp(tester);
      await tapText(tester, 'Sign in');
      expect(
        find.text('Enter your phone number or email, and your password.'),
        findsOneWidget,
      );
      expect(app.telemetry.names, isNot(contains('fleet_sign_in_submitted')));
    });

    testWidgets('the fleet owner lands on the overview', (tester) async {
      await pumpFleetApp(tester);
      await tester.enterText(find.byType(TextField).first, '027 123 4567');
      await tester.enterText(
        find.byType(TextField).last,
        MockBackend.seedPassword,
      );
      await tapText(tester, 'Sign in');
      expect(find.text('Overview'), findsWidgets);
      expect(find.text('₵86,420.50'), findsOneWidget);
    });
  });

  group('F-02 company', () {
    testWidgets('a passenger names their business and gets the console', (
      tester,
    ) async {
      final app = await pumpFleetApp(
        tester,
        signInAs: MockBackend.passengerPhone,
      );
      expect(find.text('Set up your company'), findsOneWidget);
      await tapText(tester, 'Continue');
      expect(
        find.text('Enter your business name (2 to 200 characters).'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField).first, 'Mensah Shuttles');
      await tapText(tester, 'Continue');
      // No fleet yet: the first one to create.
      expect(find.text('Welcome to TroSky Fleet'), findsOneWidget);
      expect(app.telemetry.names, contains('fleet_company_created'));

      await tapText(tester, 'New fleet');
      await tester.enterText(find.byType(TextField).first, 'Kumasi Express');
      await tapText(tester, 'Create fleet');
      expect(find.text('Kumasi Express'), findsWidgets);
      expect(find.text('On the road now'), findsOneWidget);
      expect(find.text('No trips on the road'), findsOneWidget);
    });
  });

  group('F-04 and F-09 overview', () {
    testWidgets('the totals and the trips on the road', (tester) async {
      final app = await pumpFleetApp(tester, signInAs: owner);
      expect(find.text('1,196'), findsOneWidget);
      expect(find.text('Trips completed of 1,248'), findsOneWidget);
      expect(find.text('4.7'), findsOneWidget);
      // In the list and on the map.
      expect(find.text('GR 4821-22'), findsNWidgets(2));
      expect(find.text('On the road'), findsOneWidget);
      expect(find.text('No signal'), findsOneWidget);
      expect(app.telemetry.names, contains('fleet_overview_opened'));
    });

    testWidgets('a failed load shows Try again, which loads again', (
      tester,
    ) async {
      late _FailingFleets fleets;
      await pumpFleetApp(
        tester,
        signInAs: owner,
        overrides: [
          fleetRepositoryProvider.overrideWith((ref) {
            return fleets = _FailingFleets(
              ref.watch(mockBackendProvider),
              tokens: () => ref.read(tokenManagerProvider),
            );
          }),
        ],
      );
      expect(
        find.text("Can't reach TroSky. Check your connection and try again."),
        findsOneWidget,
      );
      fleets.fail = false;
      await tapText(tester, 'Try again');
      expect(find.text('₵86,420.50'), findsOneWidget);
    });

    testWidgets('a phone-width window uses the tab bar, at 1.3x text', (
      tester,
    ) async {
      await pumpFleetApp(tester, signInAs: owner, size: phone, textScale: 1.3);
      expect(tester.takeException(), isNull);
      // The tab bar is the last "Vehicles" (the first is a total's label).
      await tester.tap(find.text('Vehicles').last);
      await tester.pumpAndSettle();
      expect(find.text('4 vehicles · 3 approved'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('F-05 to F-07 vehicles', () {
    testWidgets('a taken registration number is refused', (tester) async {
      await pumpFleetApp(tester, signInAs: owner);
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'Add vehicle');
      final fields = dialogField;
      await tester.enterText(fields.at(0), 'gr 4821-22');
      await tester.enterText(fields.at(1), '14');
      await tapText(tester, 'Add vehicle');
      expect(
        find.text(
          'A vehicle with this registration number is already on TroSky.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a new vehicle opens, waiting for its check', (tester) async {
      final app = await pumpFleetApp(tester, signInAs: owner);
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'Add vehicle');
      final fields = dialogField;
      await tester.enterText(fields.at(0), 'gt 2207-24');
      await tester.enterText(fields.at(1), '14');
      await tapText(tester, 'Add vehicle');
      expect(find.text('GT 2207-24'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('No documents yet'), findsOneWidget);
      expect(find.text('No seat layout yet'), findsOneWidget);
      expect(
        app.telemetry.events.last.sanitised,
        isNot(contains('registration')),
      );
    });

    testWidgets('a document is checked before it is read, then uploaded', (
      tester,
    ) async {
      final picker = FakePicker();
      await pumpFleetApp(
        tester,
        signInAs: owner,
        overrides: [documentPickerProvider.overrideWithValue(picker)],
      );
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'GR 4821-22');
      expect(find.text('Insurance'), findsOneWidget);
      await tapText(tester, 'Upload');

      var read = false;
      picker.next = PickedDocument(
        filename: 'reg.exe',
        contentType: 'application/x-msdownload',
        size: 10,
        read: () async {
          read = true;
          return Uint8List(10);
        },
      );
      await tapText(tester, 'Choose file');
      expect(find.text('Upload a PDF, JPG or PNG.'), findsOneWidget);

      picker.next = PickedDocument(
        filename: 'big.pdf',
        contentType: 'application/pdf',
        size: PickedDocument.maxBytes + 1,
        read: () async {
          read = true;
          return Uint8List(0);
        },
      );
      await tapText(tester, 'Choose file');
      expect(find.text('The file must be 5 MB or smaller.'), findsOneWidget);
      expect(read, isFalse);

      picker.next = PickedDocument(
        filename: 'reg.pdf',
        contentType: 'application/pdf',
        size: 3,
        read: () async => Uint8List.fromList([1, 2, 3]),
      );
      await tapText(tester, 'Choose file');
      expect(find.text('reg.pdf (1 KB)'), findsOneWidget);

      // Another choice, a big photo being made smaller: the file before it
      // is gone, so Upload can't send that one.
      picker.preparing = Completer();
      await tester.tap(find.text('Choose file'));
      await tester.pump();
      expect(find.text('Getting your photo ready…'), findsOneWidget);
      expect(find.text('reg.pdf (1 KB)'), findsNothing);
      picker.preparing!.complete();
      await tester.pumpAndSettle();
      expect(find.text('reg.pdf (1 KB)'), findsOneWidget);
      await tapText(tester, 'Upload');
      expect(find.text('Vehicle registration'), findsOneWidget);
    });

    testWidgets('the seat layout: more seats than the vehicle is refused', (
      tester,
    ) async {
      await pumpFleetApp(tester, signInAs: owner);
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'GR 4821-22');
      expect(find.text('14 seats in 5 rows of 3 · Hiace 14'), findsOneWidget);
      await tapText(tester, 'Edit');
      expect(find.text('14 of 14 seats'), findsOneWidget);
      // The driver's place becomes a seat: 15.
      await tester.tap(find.bySemanticsLabel('Row 1, place 1: no seat'));
      await tester.pumpAndSettle();
      expect(find.text('15 of 14 seats'), findsOneWidget);
      await tapText(tester, 'Save');
      expect(
        find.textContaining('more seats than the vehicle carries'),
        findsOneWidget,
      );
      // Taking one out again saves.
      await tapText(tester, 'No seat');
      await tester.tap(find.bySemanticsLabel(RegExp(r'^Seat 15, ')));
      await tester.pumpAndSettle();
      await tapText(tester, 'Save');
      expect(find.text('14 seats in 5 rows of 3 · Hiace 14'), findsOneWidget);
    });
  });

  group('F-08 drivers', () {
    testWidgets('find by phone shows the masked number; assign; remove', (
      tester,
    ) async {
      final app = await pumpFleetApp(tester, signInAs: owner);
      await openPage(tester, 'Vehicles');
      await tapText(tester, 'GW 3390-21');
      expect(find.text('No drivers on this vehicle'), findsOneWidget);
      await tapText(tester, 'Assign driver');
      await tester.enterText(dialogField.first, '0201234567');
      await tapText(tester, 'Find driver');
      expect(find.text('+23320•••4567'), findsOneWidget);
      expect(find.text('+233201234567'), findsNothing);
      await tapText(tester, 'Assign driver');
      expect(find.text('Kofi Boateng'), findsOneWidget);

      await tapText(tester, 'Remove');
      expect(find.text('Remove driver?'), findsOneWidget);
      await tapText(tester, 'Remove');
      expect(find.text('No drivers on this vehicle'), findsOneWidget);
      expect(
        app.telemetry.names,
        containsAllInOrder([
          'fleet_driver_lookup',
          'fleet_driver_assigned',
          'fleet_driver_unassigned',
        ]),
      );
    });

    testWidgets('a number with no driver says so', (tester) async {
      await pumpFleetApp(tester, signInAs: owner);
      await openPage(tester, 'Drivers');
      expect(find.text('Kofi Boateng'), findsOneWidget);
      await tapText(tester, 'Assign driver');
      await tester.enterText(dialogField.first, '0241234567');
      await tapText(tester, 'Find driver');
      expect(
        find.text('No approved TroSky driver uses this number.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('signing out goes back to sign in', (tester) async {
    final app = await pumpFleetApp(tester, signInAs: owner);
    await tapText(tester, 'Sign out');
    expect(find.text('Fleet Console'), findsOneWidget);
    expect(
      app.container.read(sessionControllerProvider).value,
      isA<SessionUnauthenticated>(),
    );
  });
}
