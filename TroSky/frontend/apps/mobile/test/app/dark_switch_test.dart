import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/appearance.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/routes.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../driver/driver_screens_test.dart' show openDriverHome, settle;
import '../passenger/booking/payment_helpers.dart';
import '../passenger/trips/trips_helpers.dart';
import 'dark_helpers.dart';

/// The dark look on real screens (decisions 85 and 87).
void main() {
  Color? colorOf(WidgetTester tester, String text) =>
      tester.widget<Text>(find.text(text).first).style?.color;

  testWidgets('Payment follows a switch while it shows', (tester) async {
    await reserve(tester);
    expect(colorOf(tester, 'Madina'), TroskyColors.textPrimary);
    final light = colorOf(tester, 'Madina');
    await goDark(tester);
    expect(TroskyColors.isDark, isTrue);
    expect(colorOf(tester, 'Madina'), TroskyColors.white);
    expect(light, isNot(TroskyColors.white));
  });

  void go(WidgetTester tester, AppRoute route) =>
      (tester.widget<MaterialApp>(find.byType(MaterialApp)).routerConfig!
              as GoRouter)
          .go(route.path);

  // The rows are built as they scroll in: Language comes right after
  // Appearance.
  Future<void> expectRow(WidgetTester tester, {required bool shown}) async {
    await tester.scrollUntilVisible(
      find.text('Language'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Appearance'), shown ? findsOneWidget : findsNothing);
  }

  for (final on in [true, false]) {
    final overrides = [
      accountEnabledProvider.overrideWithValue(true),
      if (!on) darkModeEnabledProvider.overrideWithValue(false),
    ];

    testWidgets('Appearance ${on ? 'on' : 'off'}: passenger Profile', (
      tester,
    ) async {
      await openTrips(tester, overrides: overrides);
      go(tester, AppRoute.profile);
      await tester.pumpAndSettle();
      await expectRow(tester, shown: on);
    });

    testWidgets('Appearance ${on ? 'on' : 'off'}: driver Profile', (
      tester,
    ) async {
      await openDriverHome(tester, overrides: overrides);
      go(tester, AppRoute.driverProfile);
      await settle(tester);
      await expectRow(tester, shown: on);
    });
  }
}
