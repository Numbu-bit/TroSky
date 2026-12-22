@Tags(['golden'])
library;

import 'package:fleet_web/app/fleet_app.dart';
import 'package:fleet_web/app/idle_sign_out.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

import 'helpers.dart';

/// The fleet web app's screens (decision 35), derived from the admin
/// design: 1280 x 800, and a phone-width window. Copied to
/// `design/F-xx/derived/` for the owner to approve.
void _golden(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    debugDisableShadows = false;
    try {
      await body(tester);
      // Images decode outside the test's clock: without this the first test
      // to show the logo draws an empty box.
      final images = find.byType(Image);
      await tester.runAsync(() async {
        for (final element in images.evaluate().toList()) {
          await precacheImage((element.widget as Image).image, element);
        }
      });
      await tester.pump(const Duration(milliseconds: 100));
      await expectLater(
        find.byType(FleetApp),
        matchesGoldenFile('goldens/$name.png'),
      );
    } finally {
      debugDisableShadows = true;
    }
  });
}

const _owner = MockBackend.fleetOwnerPhone;

void main() {
  _golden('f01_sign_in', (tester) async {
    await pumpFleetApp(tester);
  });

  _golden('f01_sign_in_error', (tester) async {
    await pumpFleetApp(tester);
    await tester.enterText(find.byType(TextField).first, '0271234567');
    await tester.enterText(find.byType(TextField).last, 'wrong');
    await tapText(tester, 'Sign in');
  });

  _golden('f01_code', (tester) async {
    await pumpFleetApp(tester);
    await tapText(tester, 'Sign in with a code');
    await tester.enterText(find.byType(TextField).first, '0271234567');
    await tapText(tester, 'Send code');
  });

  _golden('f01_new_password', (tester) async {
    await pumpFleetApp(tester);
    await tapText(tester, 'Forgot password?');
    await tester.enterText(find.byType(TextField).first, '0271234567');
    await tapText(tester, 'Send code');
  });

  _golden('f01_idle_warning', (tester) async {
    var now = fixedNow;
    await pumpFleetApp(tester, signInAs: _owner, clock: () => now);
    now = now.add(IdleSignOut.limit - IdleSignOut.warnBefore);
    await tester.pump(IdleSignOut.checkEvery);
    await tester.pumpAndSettle();
  });

  _golden('f02_company', (tester) async {
    await pumpFleetApp(tester, signInAs: MockBackend.passengerPhone);
  });

  _golden('f03_first_fleet', (tester) async {
    await pumpFleetApp(tester, signInAs: MockBackend.passengerPhone);
    await tester.enterText(find.byType(TextField).first, 'Mensah Shuttles');
    await tapText(tester, 'Continue');
  });

  _golden('f03_new_fleet', (tester) async {
    await pumpFleetApp(tester, signInAs: MockBackend.passengerPhone);
    await tester.enterText(find.byType(TextField).first, 'Mensah Shuttles');
    await tapText(tester, 'Continue');
    await tapText(tester, 'New fleet');
  });

  _golden('f04_overview', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
  });

  _golden('f04_overview_phone', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: phone);
  });

  _golden('f05_vehicles', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
  });

  _golden('f05_add_vehicle', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'Add vehicle');
  });

  _golden('f06_vehicle', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
  });

  _golden('f06_upload', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
    await tapText(tester, 'Upload');
  });

  _golden('f07_seat_layout', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: const Size(1280, 1100));
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
    await tapText(tester, 'Edit');
  });

  _golden('f08_drivers', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Drivers');
  });

  _golden('f08_assign', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Drivers');
    await tapText(tester, 'Assign driver');
    await tester.enterText(find.byType(TextField).first, '0201234567');
    await tapText(tester, 'Find driver');
  });

  _golden('f10_earnings', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Earnings');
  });

  _golden('f10_earnings_phone', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: phone);
    await tester.tap(find.text('Earnings').last);
    await tester.pumpAndSettle();
  });

  _golden('f11_alerts', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Alerts');
  });

  _golden('f11_alerts_phone', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: phone);
    await tester.tap(find.text('Alerts').last);
    await tester.pumpAndSettle();
  });

  _golden('f12_account', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await tapText(tester, 'Asante Transport Ltd');
  });

  _golden('f12_security', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: const Size(1280, 1200));
    await tapText(tester, 'Asante Transport Ltd');
  });

  _golden('f12_change_password', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: const Size(1280, 1200));
    await tapText(tester, 'Asante Transport Ltd');
    await tapText(tester, 'Change password');
  });

  _golden('f12_account_phone', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner, size: phone);
    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
  });

  _golden('f03_edit_fleet', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await tapText(tester, 'Edit fleet');
  });

  _golden('f05_edit_vehicle', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
    await tapText(tester, 'GR 4821-22');
    await tester.tap(find.bySemanticsLabel('Edit GR 4821-22'));
    await tester.pumpAndSettle();
  });

  _golden('f05_search_none', (tester) async {
    await pumpFleetApp(tester, signInAs: _owner);
    await openPage(tester, 'Vehicles');
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
  });
}
