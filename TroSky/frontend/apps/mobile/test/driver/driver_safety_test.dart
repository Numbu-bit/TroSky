// The driver's SOS and the incident report's photo (decision 66).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/application/safety_retry.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/incident_report_screen.dart';
import 'package:mobile/driver/presentation/widgets/driver_sos_button.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/home/presentation/widgets/home_header.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';
import 'package:mobile/passenger/safety/application/safety_providers.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';
import 'package:mobile/passenger/safety/presentation/sos_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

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
  AppFailure? sosFailure;
  Future<void>? holdReport;
  Future<void>? holdPhoto;
  int alerts = 0;

  final alert = SosAlertResponse(
    id: 's',
    triggeredBy: 'driver',
    status: SosAlertStatus.active,
    createdAt: DateTime.utc(2026, 12, 22),
  );

  @override
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async {
    if (sosFailure case final failure?) return Err(failure);
    alerts++;
    return Ok(alert);
  }

  final reports = <ReportIncidentRequest>[];
  final photos = <String>[];

  @override
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  }) async {
    await holdReport;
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
    await holdPhoto;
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

const String _longName = 'Nana Kwabena Osei-Tutu Agyeman-Prempeh';

MemorySafetyOutbox outboxOf(WidgetTester tester) =>
    ProviderScope.containerOf(
          tester.element(find.byType(TroskyMobileApp)),
        ).read(safetyOutboxProvider)
        as MemorySafetyOutbox;

/// Opens the SOS screen from Home and holds the button until it fires.
Future<void> holdSos(WidgetTester tester) async {
  await tester.tap(find.byType(DriverSosButton));
  await settle(tester);
  final hold = await tester.startGesture(
    tester.getCenter(
      find.descendant(of: find.byType(SosScreen), matching: find.text('SOS')),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 3100));
  await hold.up();
  // No location service answers in tests: the alert goes without it.
  await tester.pump(const Duration(seconds: 5));
  await settle(tester);
}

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
      expect(find.text("I'm being threatened"), findsOneWidget);
      expect(find.text('Driver danger'), findsNothing);
    });

    testWidgets('held for three seconds: sent, with what happens next in the '
        "driver's words", (tester) async {
      final safety = FakeDriverSafety();
      await openDriverHome(
        tester,
        overrides: [sosOn, safetyRepositoryProvider.overrideWithValue(safety)],
      );
      await holdSos(tester);
      expect(safety.alerts, 1);
      final l10n = AppLocalizations.of(tester.element(find.byType(SosScreen)));
      expect(find.text(l10n.sosDriverSentTitle), findsOneWidget);
      expect(find.text(l10n.sosDriverSentBody), findsOneWidget);
    });

    testWidgets('failed, then sent by itself: the screen says so and offers no '
        'Retry', (tester) async {
      final safety = FakeDriverSafety()..sosFailure = const NetworkFailure();
      await openDriverHome(
        tester,
        overrides: [sosOn, safetyRepositoryProvider.overrideWithValue(safety)],
      );
      await holdSos(tester);
      final l10n = AppLocalizations.of(tester.element(find.byType(SosScreen)));
      expect(find.text(l10n.sosRetry), findsOneWidget);

      final outbox = outboxOf(tester);
      outbox.deliver(outbox.entries.keys.single, safety.alert);
      await settle(tester);
      expect(find.text(l10n.sosDriverSentTitle), findsOneWidget);
      expect(find.text(l10n.sosRetry), findsNothing);
    });

    testWidgets('Retry while it is being sent by itself waits for that answer '
        'instead of raising a second alert', (tester) async {
      final safety = FakeDriverSafety()..sosFailure = const NetworkFailure();
      await openDriverHome(
        tester,
        overrides: [sosOn, safetyRepositoryProvider.overrideWithValue(safety)],
      );
      await holdSos(tester);
      safety
        ..sosFailure = null
        ..alerts = 0;
      final outbox = outboxOf(tester);
      final sending = Completer<Result<Object>>();
      outbox.underWay = sending.future;
      final l10n = AppLocalizations.of(tester.element(find.byType(SosScreen)));
      await tester.tap(find.text(l10n.sosRetry));
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(safety.alerts, 0);
      sending.complete(Ok(safety.alert));
      await settle(tester);
      expect(find.text(l10n.sosDriverSentTitle), findsOneWidget);
      expect(safety.alerts, 0);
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

    testWidgets('on Home the panel never covers it, even dragged fully up', (
      tester,
    ) async {
      await openDriverHome(tester, overrides: [sosOn]);
      await tester.drag(find.byType(TroskySheetHandle), const Offset(0, -700));
      await tester.pumpAndSettle();
      // The map's own buttons are behind the panel now.
      expect(find.text('Go Online').hitTestable(), findsNothing);
      await tester.tap(find.byType(DriverSosButton));
      await settle(tester);
      expect(find.byType(SosScreen), findsOneWidget);
    });

    for (final locale in ['en', 'fr']) {
      testWidgets("Home's header fits it with the bell and a long name at "
          '360 px and 1.3x text, $locale', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        addTearDown(() => Intl.defaultLocale = null);
        await openDriverHome(
          tester,
          overrides: [
            sosOn,
            notificationsEnabledProvider.overrideWithValue(true),
            driverProfileProvider.overrideWith(
              (ref) async => (await ref.read(driverRepositoryProvider).getMe())
                  .map((p) => p.copyWith(fullName: _longName)),
            ),
          ],
        );
        await ProviderScope.containerOf(
          tester.element(find.byType(TroskyMobileApp)),
        ).read(languageProvider.notifier).choose(Locale(locale));
        await settle(tester);
        expect(tester.takeException(), isNull);
        final sos = tester.getRect(find.byType(DriverSosButton));
        final bell = tester.getRect(find.byType(NotificationBell));
        final name = tester.getRect(find.text(_longName));
        expect(sos.shortestSide, greaterThanOrEqualTo(48));
        expect(name.width, greaterThan(48));
        expect(name.right, lessThanOrEqualTo(sos.left));
        expect(sos.right, lessThan(bell.left));
        expect(bell.right, lessThanOrEqualTo(360));
      });
    }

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

    testWidgets('without a connection: waits on the phone after the report is '
        'in', (tester) async {
      safety.photoFailure = const NetworkFailure();
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(find.byType(IncidentReportScreen), findsNothing);
      expect(
        find.textContaining('Report sent. The photo is saved'),
        findsWidgets,
      );
      expect(
        outboxOf(tester).entries.values.single.kind,
        SafetyOutboxKind.incidentPhoto,
      );
    });

    testWidgets('left while the report is being filed: the photo is kept', (
      tester,
    ) async {
      final hold = Completer<void>();
      safety.holdReport = hold.future;
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      final outbox = outboxOf(tester);
      Navigator.of(tester.element(find.byType(IncidentReportScreen))).pop();
      await settle(tester);
      hold.complete();
      await settle(tester);
      expect(safety.photos, isEmpty);
      final left = outbox.entries.values.single;
      expect(left.kind, SafetyOutboxKind.incidentPhoto);
      expect(left.payload, {'incident_id': 'incident-1'});
      expect(left.photo, isNotNull);
    });

    testWidgets('the photo cannot be removed or changed while the report is '
        'being sent', (tester) async {
      final hold = Completer<void>();
      safety.holdReport = hold.future;
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      final slot = find.byKey(const Key('driverIncidentPhoto'));
      final buttons = find.descendant(
        of: slot,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(buttons, findsWidgets);
      for (final button in buttons.evaluate().toList()) {
        await tester.tap(find.byWidget(button.widget), warnIfMissed: false);
        await tester.pump();
      }
      hold.complete();
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(safety.photos, ['incident-1:incident.png']);
      expect(find.byType(IncidentReportScreen), findsNothing);
      expect(outboxOf(tester).entries, isEmpty);
    });

    testWidgets('left while the report is being kept: still sent', (
      tester,
    ) async {
      final hold = Completer<void>();
      await openDriverHome(tester, overrides: overrides);
      outboxOf(tester).slow = hold.future;
      await openFilledReport(tester);
      final outbox = outboxOf(tester);
      Navigator.of(tester.element(find.byType(IncidentReportScreen))).pop();
      await settle(tester);
      expect(safety.reports, isEmpty);
      hold.complete();
      await settle(tester);
      expect(tester.takeException(), isNull);
      expect(safety.reports, hasLength(1));
      expect(outbox.entries.values.single.kind, SafetyOutboxKind.incidentPhoto);
    });

    testWidgets('left while the photo is being sent: kept until it is in', (
      tester,
    ) async {
      final hold = Completer<void>();
      safety.holdPhoto = hold.future;
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      final outbox = outboxOf(tester);
      Navigator.of(tester.element(find.byType(IncidentReportScreen))).pop();
      await settle(tester);
      expect(outbox.entries, hasLength(1));
      hold.complete();
      await settle(tester);
      expect(safety.photos, hasLength(1));
      expect(outbox.entries, isEmpty);
    });

    testWidgets("refused: says so, and sends another one without filing the "
        'report again', (tester) async {
      safety.photoFailure = const ValidationFailure(
        code: 'FILE_VALIDATION_ERROR',
        message: 'Not a photo.',
      );
      await openDriverHome(tester, overrides: overrides);
      await openFilledReport(tester);
      expect(find.text('Choose another photo'), findsOneWidget);
      expect(find.text('Submit Report'), findsNothing);
      expect(outboxOf(tester).entries, isEmpty);

      safety.photoFailure = null;
      await tester.tap(find.text('Choose another photo'));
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
      expect(find.textContaining("couldn't send it yet"), findsWidgets);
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
