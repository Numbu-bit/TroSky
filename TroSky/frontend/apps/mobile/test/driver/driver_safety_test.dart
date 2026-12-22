// The driver's SOS and the incident report's photo (decision 66).

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/safety_retry.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/incident_report_screen.dart';
import 'package:mobile/driver/presentation/widgets/driver_sos_button.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';
import 'package:mobile/passenger/safety/application/safety_providers.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';
import 'package:mobile/passenger/safety/presentation/sos_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../helpers/fakes.dart';
import 'driver_money_requests_test.dart' show push, reveal;
import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;

// A real 1x1 PNG, so the preview decodes.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

class FakeIncidentPicker implements PhotoPicker {
  @override
  Future<PhotoPick> pick({
    required bool camera,
    required String stem,
    bool front = false,
  }) async => PhotoPick(photo: uploadPhotoFrom(_png, stem));
}

/// Records what reaches operations; each part can fail.
class FakeDriverSafety implements SafetyRepository {
  AppFailure? reportFailure;
  AppFailure? photoFailure;
  final reports = <ReportIncidentRequest>[];
  final photos = <String>[];

  @override
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  }) async {
    if (reportFailure case final failure?) return Err(failure);
    reports.add(request);
    return Ok(_incident(tripId, request.incidentType));
  }

  @override
  Future<Result<IncidentResponse>> uploadIncidentPhoto(
    String incidentId, {
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    if (photoFailure case final failure?) return Err(failure);
    photos.add('$incidentId:$filename');
    return Ok(_incident('t', IncidentType.breakdown));
  }

  IncidentResponse _incident(String tripId, IncidentType type) =>
      IncidentResponse(
        id: 'incident-1',
        tripId: tripId,
        reportedBy: 'driver',
        incidentType: type,
        severity: IncidentSeverity.medium,
        description: 'Front tyre burst near Circle.',
        status: IncidentStatus.reported,
        createdAt: DateTime.utc(2026, 12, 22),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MemorySafetyOutbox outboxOf(WidgetTester tester) =>
    ProviderScope.containerOf(
          tester.element(find.byType(TroskyMobileApp)),
        ).read(safetyOutboxProvider)
        as MemorySafetyOutbox;

/// Opens the incident report on the driver's trip, filled in with a photo.
Future<void> openFilledReport(WidgetTester tester) async {
  await goOnline(tester);
  await tester.tap(find.text('Open'));
  await settle(tester);
  final tripId = tester
      .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
      .tripId;
  await push(
    tester,
    IncidentReportScreen(tripId: tripId),
    over: ActiveTripScreen,
  );
  await tester.tap(find.text('Breakdown'));
  await reveal(tester, find.byType(TextField), IncidentReportScreen);
  tester.widget<TextField>(find.byType(TextField)).controller!.text =
      'Front tyre burst near Circle, passengers safe.';
  await reveal(tester, find.text('Choose from gallery'), IncidentReportScreen);
  await tester.ensureVisible(find.text('Choose from gallery'));
  await tester.pump();
  await tester.tap(find.text('Choose from gallery'));
  await settle(tester);
  await submitReport(tester);
}

Future<void> submitReport(WidgetTester tester) async {
  await reveal(tester, find.text('Submit Report'), IncidentReportScreen);
  await tester.ensureVisible(find.text('Submit Report'));
  await tester.pump();
  await tester.tap(find.text('Submit Report'));
  await settle(tester);
}

void main() {
  final sosOn = sosEnabledProvider.overrideWithValue(true);

  group('SOS', () {
    testWidgets('hidden in builds without the flag', (tester) async {
      await openDriverHome(
        tester,
        overrides: [sosEnabledProvider.overrideWithValue(false)],
      );
      expect(find.text('SOS'), findsNothing);
    });

    testWidgets('on Home, off a trip: opens the hold-to-send screen in the '
        "driver's words", (tester) async {
      await openDriverHome(tester, overrides: [sosOn]);
      await tester.tap(find.byType(DriverSosButton));
      await settle(tester);
      final screen = tester.widget<SosScreen>(find.byType(SosScreen));
      expect(screen.args.driver, isTrue);
      expect(screen.args.tripId, isNull);
      expect(find.text('My driver'), findsNothing);
    });

    testWidgets('during a trip: Home and the trip both name the trip', (
      tester,
    ) async {
      await openDriverHome(tester, overrides: [sosOn]);
      await goOnline(tester);
      await tester.ensureVisible(find.text('QR Boarding Active'));
      await tester.pump();
      await tester.tap(find.text('QR Boarding Active'));
      await settle(tester);
      await tester.tap(find.textContaining('Start trip'));
      await settle(tester);

      final home = tester.widget<DriverSosButton>(find.byType(DriverSosButton));
      expect(home.tripId, isNotNull);

      await tester.ensureVisible(find.text('Open'));
      await tester.pump();
      await tester.tap(find.text('Open'));
      await settle(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(ActiveTripScreen),
          matching: find.byType(DriverSosButton),
        ),
      );
      await settle(tester);
      expect(
        tester.widget<SosScreen>(find.byType(SosScreen)).args.tripId,
        home.tripId,
      );
    });

    testWidgets('fits a 360 px phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await openDriverHome(tester, overrides: [sosOn]);
      await goOnline(tester);
      await tester.ensureVisible(find.text('Open'));
      await tester.pump();
      await tester.tap(find.text('Open'));
      await settle(tester);
      expect(find.byType(ActiveTripScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      final size = tester.getSize(
        find.descendant(
          of: find.byType(ActiveTripScreen),
          matching: find.byType(DriverSosButton),
        ),
      );
      expect(size.height, greaterThanOrEqualTo(48));
    });
  });

  group('incident photo', () {
    late FakeDriverSafety safety;
    late List<Object> overrides;

    setUp(() {
      safety = FakeDriverSafety();
      overrides = [
        photoPickerProvider.overrideWithValue(FakeIncidentPicker()),
        safetyRepositoryProvider.overrideWithValue(safety),
      ];
    });

    testWidgets('goes after the report', (tester) async {
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(safety.reports, hasLength(1));
      expect(safety.photos, ['incident-1:incident.png']);
      expect(outboxOf(tester).entries, isEmpty);
      expect(find.byType(IncidentReportScreen), findsNothing);
    });

    testWidgets("that fails: says the report is in, and sends only the photo "
        'again', (tester) async {
      safety.photoFailure = const NetworkFailure();
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(find.text('Send photo again'), findsOneWidget);
      expect(find.text('Submit Report'), findsNothing);

      safety.photoFailure = null;
      await tester.tap(find.text('Send photo again'));
      await settle(tester);
      expect(safety.reports, hasLength(1));
      expect(safety.photos, hasLength(1));
      expect(find.byType(IncidentReportScreen), findsNothing);
    });

    testWidgets('without a connection: report and photo wait on the phone, '
        'and are tried again by themselves', (tester) async {
      safety.reportFailure = const NetworkFailure();
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(find.byType(IncidentReportScreen), findsNothing);
      expect(find.textContaining('No connection.'), findsWidgets);
      final outbox = outboxOf(tester);
      final entry = outbox.entries.values.single;
      expect(entry.kind, SafetyOutboxKind.incident);
      expect(entry.photo, isNotNull);

      final before = outbox.replays;
      await tester.pump(safetyRetryEvery);
      expect(outbox.replays, before + 1);
    });

    testWidgets('refused: the form stays with what was written', (
      tester,
    ) async {
      safety.reportFailure = const ConflictFailure(
        code: 'TRIP_NOT_ACTIVE',
        message: 'Trip is over.',
      );
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(find.byType(IncidentReportScreen), findsOneWidget);
      expect(outboxOf(tester).entries, isEmpty);
    });
  });
}
