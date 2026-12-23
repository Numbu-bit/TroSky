@Tags(['golden'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/driver_providers.dart';
import 'package:mobile/driver/application/weekly_goal.dart';
import 'package:mobile/driver/presentation/active_trip_screen.dart';
import 'package:mobile/driver/presentation/driver_home_screen.dart';
import 'package:mobile/driver/presentation/incident_report_screen.dart';
import 'package:mobile/driver/presentation/widgets/driver_sos_button.dart';
import 'package:mobile/driver/presentation/widgets/rate_passenger_sheet.dart';
import 'package:mobile/driver/presentation/widgets/manifest_cash.dart';
import 'package:mobile/driver/presentation/withdraw_screen.dart';
import 'package:mobile/passenger/account/application/photo_picker.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import 'driver_money_requests_test.dart' show push;
import 'driver_papers_test.dart' show expiredInsurance, sendBackPhoto;
import 'driver_safety_test.dart'
    show holdSos, FakeDriverSafety, FakeIncidentPicker, openFilledReport;
import 'driver_screens_test.dart' show goOnline, openDriverHome, settle;
import 'trip_actions_test.dart' show flaky, flakyTrips;

/// The driver screens at the design frame, 390 x 844, in mock mode. The
/// derived ones (D-01 sign-up, D-02 documents, D-03 approval, the Trips tab)
/// are copied to `design/<ID>/derived/` for the owner to approve.
void _goldenTest(
  String description,
  String name,
  Future<void> Function(WidgetTester tester) body, {
  Future<void> Function(WidgetTester tester)? after,
}) {
  testWidgets(description, (tester) async {
    debugDisableShadows = false;
    try {
      await body(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(TroskyMobileApp),
        matchesGoldenFile('goldens/$name.png'),
      );
      await after?.call(tester);
    } finally {
      debugDisableShadows = true;
    }
  });
}

const Size _frame = Size(390, 844);

/// A fixed Wednesday morning in Accra, so dates and times don't drift.
final DateTime _now = DateTime(2026, 12, 16, 7, 45);

Future<void> _home(WidgetTester tester) =>
    openDriverHome(tester, size: _frame, now: _now);

Future<void> _online(WidgetTester tester) async {
  await _home(tester);
  await goOnline(tester);
}

Future<void> _trip(WidgetTester tester) async {
  await _online(tester);
  await tester.tap(find.text('Open'));
  await settle(tester);
}

Future<void> _withdraw(WidgetTester tester) async {
  await push(tester, const WithdrawScreen());
  // The payout logos decode in real time, off the test clock.
  await tester.runAsync(() async {
    final context = tester.element(find.byType(WithdrawScreen));
    for (final asset in [
      TroskyPaymentBrandLogo.mtnMomoAsset,
      TroskyPaymentBrandLogo.telecelAsset,
    ]) {
      await precacheImage(
        AssetImage(asset, package: TroskyPaymentBrandLogo.package),
        context,
      );
    }
  });
  await tester.pump();
}

Future<void> _go(WidgetTester tester, String location) async {
  final router =
      tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
          as GoRouter;
  router.go(location);
  await settle(tester);
}

void main() {
  _goldenTest('D1: Home, offline', 'driver_home_offline_390', _home);

  _goldenTest(
    'D1: Home, online with the boarding card',
    'driver_home_online_390',
    _online,
  );

  _goldenTest(
    'D1: Home, trip under way: Go Offline locked',
    'driver_home_locked_390',
    (tester) async {
      await _online(tester);
      await tester.tap(find.text('QR Boarding Active'));
      await settle(tester);
      await tester.tap(find.textContaining('Start trip'));
      await settle(tester);
    },
  );

  _goldenTest(
    'D6: the boarding QR',
    'driver_boarding_qr_390',
    (tester) async {
      await _online(tester);
      await tester.tap(find.text('QR Boarding Active'));
      await settle(tester);
    },
    // The code's refresh timer stops when the screen closes.
    after: (tester) async {
      await tester.tap(find.byTooltip('Back'));
      await settle(tester);
    },
  );

  _goldenTest('D3: the trip before it starts', 'driver_trip_390', (
    tester,
  ) async {
    await _online(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
  });

  _goldenTest(
    'D3: actions waiting for a connection (decision 65)',
    'driver_trip_waiting_390',
    (tester) async {
      await openDriverHome(
        tester,
        size: _frame,
        now: _now,
        overrides: [flakyTrips()],
      );
      await goOnline(tester);
      await tester.tap(find.text('Open'));
      await settle(tester);
      flaky.failure = const NetworkFailure();
      await tester.tap(find.text('Start Trip'));
      await settle(tester);
    },
  );

  _goldenTest(
    'D3: "Not here" asks first (decision 97)',
    'driver_not_here_390',
    (tester) async {
      await _online(tester);
      await tester.tap(find.text('Open'));
      await settle(tester);
      await tester.tap(find.text('Start Trip'));
      await settle(tester);
      await tester.ensureVisible(find.text('Not here').first);
      await tester.tap(find.text('Not here').first);
      await settle(tester);
    },
  );

  _goldenTest(
    'D3: rating a passenger (decision 97)',
    'driver_rate_passenger_390',
    (tester) async {
      await _online(tester);
      unawaited(
        showRatePassengerSheet(
          tester.element(find.byType(DriverHomeScreen)),
          tripId: 't1',
          passenger: const ManifestEntryResponse(
            ticketId: 'ticket-1',
            bookingPassengerId: 'p1',
            bookingReference: 'TS-8KQ2',
            seatId: 'seat-3',
            seatLabel: '3',
            passengerFullName: 'Ama Mensah',
            phoneNumber: '',
            pickupStopName: 'Madina',
            dropoffStopName: 'Circle',
            boarded: true,
          ),
        ),
      );
      await settle(tester);
      await tester.tap(find.byTooltip('4 stars'));
      await settle(tester);
    },
  );

  _goldenTest('D4: Earnings', 'driver_earnings_390', (tester) async {
    await _home(tester);
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
  });

  _goldenTest('Derived: Trips tab', 'driver_trips_390', (tester) async {
    await _home(tester);
    await tester.tap(find.text('Trips'));
    await settle(tester);
  });

  for (final tab in ['Upcoming', 'Past']) {
    _goldenTest(
      'Derived: Trips tab, $tab (decision 67)',
      'driver_trips_${tab.toLowerCase()}_390',
      (tester) async {
        await _home(tester);
        await tester.tap(find.text('Trips'));
        await settle(tester);
        await tester.tap(find.text(tab));
        await settle(tester);
      },
    );
  }

  _goldenTest(
    'D4: Earnings for a month (decision 67)',
    'driver_earnings_month_390',
    (tester) async {
      await _home(tester);
      await tester.tap(find.text('Earnings').last);
      await settle(tester);
      await tester.tap(find.text('Month'));
      await settle(tester);
    },
  );

  _goldenTest('D-10: Profile tab (Figma D5)', 'driver_profile_390', (
    tester,
  ) async {
    await _home(tester);
    await tester.tap(find.text('Profile'));
    await settle(tester);
  });

  // Decision 54: the passenger settings on the driver side, with the
  // Account, Notifications and Report flags on (staging and demo builds).
  final flagsOn = <Object>[
    accountEnabledProvider.overrideWithValue(true),
    notificationsEnabledProvider.overrideWithValue(true),
    reportEnabledProvider.overrideWithValue(true),
  ];

  _goldenTest(
    'Derived: Home with the notifications bell',
    'driver_home_bell_390',
    (tester) async {
      await openDriverHome(tester, size: _frame, now: _now, overrides: flagsOn);
    },
  );

  _goldenTest(
    'Derived: Profile, Account, Preferences and Support',
    'driver_profile_settings_390',
    (tester) async {
      await openDriverHome(tester, size: _frame, now: _now, overrides: flagsOn);
      await tester.tap(find.text('Profile'));
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Sign out'), 300);
      await settle(tester);
    },
  );

  _goldenTest('D-01: sign-up, empty', 'driver_onboarding_390', (tester) async {
    await _home(tester);
    await _go(tester, '/driver/onboarding');
  });

  _goldenTest('D-01: sign-up, missing fields', 'driver_onboarding_errors_390', (
    tester,
  ) async {
    await _home(tester);
    await _go(tester, '/driver/onboarding');
    await tester.tap(find.text('Send for approval'));
    await settle(tester);
  });

  _goldenTest('D-03: waiting for approval', 'driver_awaiting_390', (
    tester,
  ) async {
    final w = await openDriverHome(tester, size: _frame, now: _now);
    w.backend.setDriverStatus(MockBackend.driverPhone, ApprovalStatus.pending);
    await _go(tester, '/driver/awaiting-approval');
  });

  _goldenTest(
    'D-03: not approved, a document sent back (decision 68)',
    'driver_rejected_390',
    (tester) async {
      final w = await openDriverHome(tester, size: _frame, now: _now);
      sendBackPhoto(w);
      w.backend.setDriverStatus(
        MockBackend.driverPhone,
        ApprovalStatus.rejected,
      );
      await _go(tester, '/driver/awaiting-approval');
    },
  );

  _goldenTest(
    'D1: Home reminds of expired insurance (decision 68)',
    'driver_home_insurance_390',
    (tester) async {
      final w = await openDriverHome(tester, size: _frame, now: _now);
      w.backend.insurance = expiredInsurance;
      ProviderScope.containerOf(
        tester.element(find.byType(TroskyMobileApp)),
      ).invalidate(driverInsuranceProvider);
      await settle(tester);
    },
  );

  _goldenTest(
    'D-02: documents, what each paper needs',
    'driver_documents_390',
    (tester) async {
      await _home(tester);
      await _go(tester, '/driver/documents');
    },
  );

  _goldenTest(
    'D-02: uploading the licence, front and back with the date',
    'driver_document_upload_390',
    (tester) async {
      await _home(tester);
      await _go(tester, '/driver/documents/licence');
    },
  );

  _goldenTest('D2: incoming booking request', 'driver_requests_390', (
    tester,
  ) async {
    await _online(tester);
    await tester.tap(find.text('New booking request'));
    await settle(tester);
  });

  _goldenTest('D7: payment receipts', 'driver_receipts_390', (tester) async {
    await _trip(tester);
    await tester.ensureVisible(find.text('Payment Receipts'));
    await settle(tester);
    await tester.tap(find.text('Payment Receipts'));
    await settle(tester);
  });

  _goldenTest('D8: report incident', 'driver_incident_390', (tester) async {
    await _trip(tester);
    final tripId = tester
        .widget<ActiveTripScreen>(find.byType(ActiveTripScreen))
        .tripId;
    await push(
      tester,
      IncidentReportScreen(tripId: tripId),
      over: ActiveTripScreen,
    );
  });

  _goldenTest(
    'D8: the report is in, its photo is not (decision 66)',
    'driver_incident_photo_left_390',
    (tester) async {
      await openDriverHome(
        tester,
        size: _frame,
        now: _now,
        overrides: [
          photoPickerProvider.overrideWithValue(FakeIncidentPicker()),
          safetyRepositoryProvider.overrideWithValue(
            FakeDriverSafety()
              ..photoFailure = const ValidationFailure(
                code: 'FILE_VALIDATION_ERROR',
                message: '',
              ),
          ),
        ],
      );
      await openFilledReport(tester);
    },
  );

  _goldenTest('SOS: hold to send (decision 66)', 'driver_sos_hold_390', (
    tester,
  ) async {
    await openDriverHome(
      tester,
      size: _frame,
      now: _now,
      overrides: [sosEnabledProvider.overrideWithValue(true)],
    );
    await tester.tap(find.byType(DriverSosButton));
    await settle(tester);
  });

  for (final (name, failure) in [
    ('sent', null),
    ('failed', const NetworkFailure()),
  ]) {
    _goldenTest('SOS: $name (decision 66)', 'driver_sos_${name}_390', (
      tester,
    ) async {
      await openDriverHome(
        tester,
        size: _frame,
        now: _now,
        overrides: [
          sosEnabledProvider.overrideWithValue(true),
          safetyRepositoryProvider.overrideWithValue(
            FakeDriverSafety()..sosFailure = failure,
          ),
        ],
      );
      await holdSos(tester);
    });
  }

  _goldenTest(
    'D1: Home with SOS in the header (decision 90)',
    'driver_home_sos_390',
    (tester) => openDriverHome(
      tester,
      size: _frame,
      now: _now,
      overrides: [sosEnabledProvider.overrideWithValue(true)],
    ),
  );

  _goldenTest('D3: the trip with SOS (decision 66)', 'driver_trip_sos_390', (
    tester,
  ) async {
    await openDriverHome(
      tester,
      size: _frame,
      now: _now,
      overrides: [sosEnabledProvider.overrideWithValue(true)],
    );
    await goOnline(tester);
    await tester.tap(find.text('Open'));
    await settle(tester);
  });

  _goldenTest(
    'D4: Earnings with a weekly goal (decision 69)',
    'driver_earnings_goal_390',
    (tester) async {
      await _home(tester);
      await ProviderScope.containerOf(
        tester.element(find.byType(TroskyMobileApp)),
      ).read(weeklyGoalProvider.notifier).set(50000);
      await tester.tap(find.text('Earnings').last);
      await settle(tester);
    },
  );

  for (final (state, answers) in [
    ('due', <String>[]),
    ('received', ['Received']),
    ('not_paid', ['Not paid', 'Not paid']),
  ]) {
    _goldenTest(
      'D3: cash on the passenger list, $state (decision 99)',
      'driver_trip_cash_${state}_390',
      (tester) async {
        await _trip(tester);
        await tester.tap(find.text('Start Trip'));
        await settle(tester);
        for (final answer in answers) {
          await tester.ensureVisible(find.text(answer).last);
          await tester.pump();
          await tester.tap(find.text(answer).last);
          await settle(tester);
        }
        await tester.ensureVisible(find.byType(ManifestCash).first);
        await settle(tester);
      },
    );
  }

  _goldenTest('D9: withdraw', 'driver_withdraw_390', (tester) async {
    await _home(tester);
    await _withdraw(tester);
  });

  _goldenTest(
    'D9: owing TroSky from cash trips (decision 99)',
    'driver_withdraw_owed_390',
    (tester) async {
      final w = await openDriverHome(tester, size: _frame, now: _now);
      w.backend.setWalletBalance(MockBackend.driverPhone, -12.5);
      await _withdraw(tester);
    },
  );
}
