import 'package:fleet_web/common/format.dart';
import 'package:fleet_web/fleet/owner_providers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

import 'helpers.dart';

void main() {
  const owner = MockBackend.fleetOwnerPhone;

  group('money in pesewas', () {
    test('parses and prints without a double', () {
      expect(pesewas('86420.5'), 8642050);
      expect(pesewas('0.07'), 7);
      expect(pesewas('12'), 1200);
      expect(pesewas('-3.10'), -310);
      expect(pesewas('1e3'), isNull);
      expect(fromPesewas(8642050), '86420.50');
      expect(fromPesewas(7), '0.07');
      expect(fromPesewas(-310), '-3.10');
    });
  });

  group('V6 alert rules', () {
    final today = DateTime(2026, 12, 15);
    final vehicle = VehicleResponse(
      id: 'v1',
      fleetId: 'f1',
      registrationNumber: 'GR 1-26',
      vehicleType: VehicleType.minibus,
      capacity: 14,
      status: ApprovalStatus.approved,
      createdAt: DateTime.utc(2026),
    );
    VehicleDocumentResponse doc(
      DocumentType type,
      DocumentStatus status, {
      DateTime? expiry,
      DateTime? uploaded,
    }) => VehicleDocumentResponse(
      id: '$type$uploaded',
      documentType: type,
      status: status,
      originalFilename: 'f.pdf',
      mimeType: 'application/pdf',
      fileSizeBytes: 1,
      expiryDate: expiry,
      createdAt: uploaded ?? DateTime.utc(2026, 6),
    );

    test('all papers approved and in date: nothing', () {
      expect(
        vehicleAlerts(vehicle, [
          for (final t in requiredVehicleDocuments)
            doc(t, DocumentStatus.approved, expiry: DateTime(2027, 12)),
        ], today),
        isEmpty,
      );
    });

    test('missing, expired by date, soon and in review; urgent first', () {
      final alerts = vehicleAlerts(vehicle, [
        doc(
          DocumentType.vehicleInsurance,
          DocumentStatus.approved,
          expiry: DateTime(2026, 12, 14),
        ),
        doc(
          DocumentType.roadworthinessCertificate,
          DocumentStatus.approved,
          expiry: DateTime(2027, 2, 13),
        ),
        doc(DocumentType.other, DocumentStatus.underReview),
      ], today);
      expect(alerts.map((a) => a.level), [
        AlertLevel.high,
        AlertLevel.high,
        AlertLevel.medium,
        AlertLevel.low,
      ]);
      expect((alerts.first as MissingDocuments).types, [
        DocumentType.vehicleRegistration,
      ]);
      expect((alerts[1] as DocumentAlert).kind, DocumentAlertKind.expired);
    });

    test('a rejected copy replaced by a newer one raises nothing', () {
      final alerts = vehicleAlerts(vehicle, [
        for (final t in requiredVehicleDocuments)
          doc(t, DocumentStatus.approved, expiry: DateTime(2027, 12)),
        doc(
          DocumentType.vehicleInsurance,
          DocumentStatus.rejected,
          uploaded: DateTime.utc(2026, 1),
        ),
      ], today);
      expect(alerts, isEmpty);
    });
  });

  testWidgets('V4 earnings: the total, per trip, and by fleet', (tester) async {
    final app = await pumpFleetApp(tester, signInAs: owner);
    await openPage(tester, 'Earnings');
    expect(find.text('Fleet earnings'), findsOneWidget);
    // The total and the one fleet's row.
    expect(find.text('₵86,420.50'), findsNWidgets(2));
    // 86,420.50 over 1,196 trips.
    expect(find.text('₵72.25'), findsOneWidget);
    expect(find.text('Madina – Circle Express'), findsWidgets);
    expect(find.text('1,196 trips completed'), findsOneWidget);
    expect(app.telemetry.names, contains('fleet_earnings_opened'));
  });

  testWidgets('V6 alerts: missing papers are urgent; a paper expiring soon '
      'shows its date; a row opens its vehicle', (tester) async {
    final app = await pumpFleetApp(tester, signInAs: owner);
    await openPage(tester, 'Alerts');
    expect(find.text('4 urgent items need attention'), findsOneWidget);
    expect(find.text('GR 4821-22 · Papers missing'), findsOneWidget);
    expect(find.text('Upload: Vehicle registration'), findsOneWidget);
    expect(
      find.text('Expires on 15 Jan 2027. Renew it before then.'),
      findsOneWidget,
    );
    final opened = app.telemetry.events.singleWhere(
      (e) => e.name == 'fleet_alerts_opened',
    );
    expect(opened.params, {'count': 5, 'urgent': 4});

    await tapText(tester, 'Refresh');
    expect(app.telemetry.names, contains('fleet_alerts_refreshed'));
    await tapText(tester, 'GR 4821-22 · Papers missing');
    expect(app.telemetry.events.last.params, {
      'level': 'high',
    }, reason: 'fleet_alert_opened');
    expect(find.text('GR 4821-22'), findsWidgets);
    expect(find.text('Seat layout'), findsWidgets);
  });

  testWidgets('V7 account: the company, the person, and Sign out', (
    tester,
  ) async {
    await pumpFleetApp(tester, signInAs: owner);
    await tapText(tester, 'Asante Transport Ltd');
    expect(find.text('Account'), findsWidgets);
    expect(find.textContaining('Reg. CS123456789'), findsOneWidget);
    expect(find.text('Yaw Asante'), findsOneWidget);
    expect(find.text(owner), findsOneWidget);
    expect(find.text('yaw.asante@example.com'), findsOneWidget);

    await tapText(tester, 'Sign out');
    expect(find.text('Sign in'), findsWidgets);
  });

  testWidgets('the owner pages fit a phone at 1.3x text', (tester) async {
    await pumpFleetApp(tester, signInAs: owner, size: phone, textScale: 1.3);
    for (final page in ['Earnings', 'Alerts']) {
      await tester.tap(find.text(page).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: page);
    }
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    expect(find.text('Yaw Asante'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
