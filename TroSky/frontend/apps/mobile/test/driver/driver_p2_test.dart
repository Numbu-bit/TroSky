// Withdrawals ask who is holding the phone, and the weekly goal
// (decision 69).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:mobile/app/app_language.dart';
import 'package:mobile/app/app_lock.dart';
import 'package:mobile/app/trosky_mobile_app.dart';
import 'package:mobile/driver/application/weekly_goal.dart';
import 'package:mobile/driver/presentation/earnings_screen.dart';
import 'package:mobile/driver/presentation/withdraw_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart' show TroskyOtpInput;

import 'driver_money_requests_test.dart' show push, reveal;
import 'driver_screens_test.dart' show openDriverHome, settle;

class _Authenticator implements AppLockAuthenticator {
  _Authenticator(this.answer, {this.supported = true});

  AppLockAuthResult answer;
  final bool supported;
  final reasons = <String>[];

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<AppLockAuthResult> authenticate(String reason) async {
    reasons.add(reason);
    return answer;
  }
}

/// Asks to withdraw ₵100 of ₵250, up to and including the confirmation.
Future<void> _withdraw(
  WidgetTester tester,
  _Authenticator phone, {
  void Function(MockBackend backend)? prepare,
  String? number,
}) async {
  final w = await openDriverHome(
    tester,
    overrides: [appLockAuthenticatorProvider.overrideWithValue(phone)],
  );
  prepare?.call(w.backend);
  w.backend.setWalletBalance(MockBackend.driverPhone, 250);
  await push(tester, const WithdrawScreen());
  await reveal(tester, find.text('₵100'), WithdrawScreen);
  await tester.tap(find.text('₵100'));
  await settle(tester);
  if (number != null) {
    await reveal(tester, find.byType(TextField).last, WithdrawScreen);
    await tester.enterText(find.byType(TextField).last, number);
    await tester.pump();
  }
  await _ask(tester);
}

Future<void> _ask(WidgetTester tester) async {
  await reveal(tester, find.text('Withdraw ₵100.00'), WithdrawScreen);
  await tester.ensureVisible(find.text('Withdraw ₵100.00'));
  await tester.pump();
  await tester.tap(find.text('Withdraw ₵100.00'));
  await settle(tester);
  await tester.tap(find.text('Withdraw').last);
  await settle(tester);
}

final _sent = find.text(
  'Withdrawal requested. You will be paid once it is approved.',
);

void main() {
  group('withdraw', () {
    testWidgets('the fingerprint, face or PIN is asked for, with the '
        'amount', (tester) async {
      final phone = _Authenticator(AppLockAuthResult.matched);
      await _withdraw(tester, phone);
      expect(phone.reasons, ["Confirm it's you to withdraw ₵100.00"]);
      expect(_sent, findsOneWidget);
    });

    testWidgets('cancelled: nothing is sent, and the driver can try again', (
      tester,
    ) async {
      final phone = _Authenticator(AppLockAuthResult.cancelled);
      await _withdraw(tester, phone);
      expect(_sent, findsNothing);
      expect(find.text('Pending review'), findsNothing);

      phone.answer = AppLockAuthResult.matched;
      await _ask(tester);
      expect(_sent, findsOneWidget);
    });

    testWidgets("the phone can't ask: nothing is sent, and it says so", (
      tester,
    ) async {
      await _withdraw(tester, _Authenticator(AppLockAuthResult.unavailable));
      expect(_sent, findsNothing);
      expect(find.textContaining("Couldn't ask for your"), findsOneWidget);
    });

    testWidgets('a phone without a screen lock still pays out', (tester) async {
      final phone = _Authenticator(
        AppLockAuthResult.unavailable,
        supported: false,
      );
      await _withdraw(tester, phone);
      expect(phone.reasons, isEmpty);
      expect(_sent, findsOneWidget);
    });

    testWidgets('a new number is confirmed with a code first (decision 95)', (
      tester,
    ) async {
      await _withdraw(
        tester,
        _Authenticator(AppLockAuthResult.matched),
        prepare: (backend) => backend.payoutNumberMustBeConfirmed = true,
        number: '0241112223',
      );
      expect(find.text('Confirm this number'), findsOneWidget);
      expect(find.textContaining('texted to 0241112223'), findsOneWidget);
      expect(_sent, findsNothing);

      final code = find.descendant(
        of: find.byType(TroskyOtpInput),
        matching: find.byType(TextField),
      );
      await tester.enterText(code, '000000');
      await settle(tester);
      expect(find.text('Confirm this number'), findsOneWidget);
      expect(_sent, findsNothing);

      await tester.enterText(code, MockBackend.otpCode);
      await settle(tester);
      expect(find.text('Confirm this number'), findsNothing);
      expect(_sent, findsOneWidget);
    });

    testWidgets("the day's limit does not say a code was sent", (tester) async {
      await _withdraw(
        tester,
        _Authenticator(AppLockAuthResult.matched),
        prepare: (backend) => backend
          ..payoutNumberMustBeConfirmed = true
          ..payoutCodesUsedUp = true,
        number: '0241112223',
      );
      expect(find.text('Confirm this number'), findsOneWidget);
      expect(find.textContaining('texted to'), findsNothing);
      expect(find.textContaining('Resend code in'), findsNothing);
    });

    testWidgets('closing the code sheet sends nothing', (tester) async {
      await _withdraw(
        tester,
        _Authenticator(AppLockAuthResult.matched),
        prepare: (backend) => backend.payoutNumberMustBeConfirmed = true,
        number: '0241112223',
      );
      Navigator.of(tester.element(find.text('Confirm this number'))).pop();
      await settle(tester);
      expect(_sent, findsNothing);
      expect(find.text('Withdraw ₵100.00'), findsOneWidget);
    });

    testWidgets('pay on hold is shown, with why', (tester) async {
      final w = await openDriverHome(tester);
      w.backend
        ..holdEarnings(MockBackend.driverPhone, '8.50')
        ..holdEarnings(MockBackend.driverPhone, '4.00', passengers: 2);
      await push(tester, const WithdrawScreen());
      expect(find.text('₵12.50 on hold'), findsOneWidget);
      expect(
        find.textContaining("The tickets of 3 passengers weren't scanned."),
        findsOneWidget,
      );
    });
  });

  testWidgets('pay held because another driver has the cash says so', (
    tester,
  ) async {
    final w = await openDriverHome(tester);
    w.backend.holdEarnings(
      MockBackend.driverPhone,
      '6.40',
      passengers: 0,
      cashWithOtherDriver: true,
    );
    await push(tester, const WithdrawScreen());
    expect(find.text('₵6.40 on hold'), findsOneWidget);
    expect(find.textContaining('Another driver took the cash'), findsOneWidget);
    expect(find.textContaining('0 passengers'), findsNothing);
  });

  test('a goal is an amount above zero', () {
    expect(parseGoal('500'), 50000);
    expect(parseGoal('1,200.50'), 120050);
    expect(parseGoal('0'), isNull);
    expect(parseGoal(''), isNull);
    expect(parseGoal('12.345'), isNull);
  });

  testWidgets('French: "10,50" typed as a goal is ₵10.50 (decision 88)', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    addTearDown(() => Intl.defaultLocale = null);
    await openDriverHome(tester, now: DateTime(2026, 12, 16, 10));
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
    await reveal(tester, find.text('Set a goal'), EarningsScreen);
    await tester.ensureVisible(find.text('Set a goal'));
    await tester.pump();
    await tester.tap(find.text('Set a goal'));
    await settle(tester);
    await ProviderScope.containerOf(
      tester.element(find.byType(EarningsScreen)),
    ).read(languageProvider.notifier).choose(const Locale('fr'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), '10,50');
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '10.50');
  });

  testWidgets('weekly goal: set, kept for this account, removed; hidden for '
      'other weeks', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await openDriverHome(tester, now: DateTime(2026, 12, 16, 10));
    await tester.tap(find.text('Earnings').last);
    await settle(tester);
    await reveal(tester, find.text('Set a goal'), EarningsScreen);
    await tester.ensureVisible(find.text('Set a goal'));
    await tester.pump();
    await tester.tap(find.text('Set a goal'));
    await settle(tester);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Enter an amount above zero.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '500');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('₵196.80 of ₵500.00'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((k) => k.startsWith('driver.weekly_goal.')),
      hasLength(1),
    );

    // Read back from the phone.
    ProviderScope.containerOf(
      tester.element(find.byType(TroskyMobileApp)),
    ).invalidate(weeklyGoalProvider);
    await settle(tester);
    expect(find.text('₵196.80 of ₵500.00'), findsOneWidget);

    await tester.tap(find.text('Change'));
    await settle(tester);
    await tester.tap(find.text('Remove goal'));
    await settle(tester);
    expect(find.text('Set a goal'), findsOneWidget);

    await tester.drag(find.text('Weekly goal'), const Offset(0, 1500));
    await settle(tester);
    await tester.tap(find.byTooltip('Earlier'));
    await settle(tester);
    expect(find.text('Weekly goal'), findsNothing);
  });
}
