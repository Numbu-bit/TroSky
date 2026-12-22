import 'package:fleet_web/account/security_providers.dart';
import 'package:fleet_web/app/idle_sign_out.dart';
import 'package:fleet_web/app/routes.dart';
import 'package:fleet_web/common/password_field.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'helpers.dart';

/// Answers a password change with [answer] and keeps what was sent.
class _Users extends MockUserRepository {
  _Users(super.backend, {required super.tokens});

  Result<MessageResponse> answer = const Ok(MessageResponse(message: 'ok'));
  final List<String> keys = [];

  @override
  Future<Result<MessageResponse>> changePassword(
    ChangePasswordRequest request, {
    required String idempotencyKey,
  }) async {
    keys.add(idempotencyKey);
    return answer;
  }
}

/// Refuses a password reset with [failure].
class _RefusedReset extends MockAuthRepository {
  _RefusedReset(super.backend, this.failure, {required super.tokens});

  final AppFailure failure;

  @override
  Future<Result<MessageResponse>> resetPassword(
    ResetPasswordRequest request,
  ) async => Err(failure);
}

/// Refuses to send a code: one was sent less than a minute ago.
class _TooSoon extends MockAuthRepository {
  _TooSoon(super.backend, {required super.tokens});

  @override
  Future<Result<MessageResponse>> resendOtp(ResendOtpRequest request) async =>
      const Err(RateLimitedFailure(code: 'RATE_LIMITED', message: ''));
}

class _Sessions extends MockDeviceSessionRepository {
  bool offline = false;

  @override
  Future<Result<List<DeviceSessionResponse>>> list() async =>
      offline ? const Err(NetworkFailure()) : super.list();
}

Finder _field(int index) => find.byType(TextField).at(index);

void main() {
  const owner = MockBackend.fleetOwnerPhone;

  test('the password rule is the backend\'s', () {
    expect(meetsPasswordRule('Trosky2026'), isTrue);
    for (final weak in ['Short1', 'nocapital1', 'NOSMALL1', 'NoNumbers']) {
      expect(meetsPasswordRule(weak), isFalse, reason: weak);
    }
  });

  test('signed out, only the ways in show; signed in, they are skipped', () {
    const out = AsyncData<SessionState>(SessionUnauthenticated());
    expect(fleetRedirect(out, '/sign-in/code'), isNull);
    expect(fleetRedirect(out, '/forgot-password'), isNull);
    expect(fleetRedirect(out, '/account'), '/sign-in');
  });

  group('F-01 code sign-in', () {
    testWidgets('a wrong code is refused; the right one signs in', (
      tester,
    ) async {
      final app = await pumpFleetApp(tester);
      await tapText(tester, 'Sign in with a code');
      await tapText(tester, 'Send code');
      expect(find.text('Enter your phone number or email.'), findsOneWidget);
      await tester.enterText(_field(0), owner);
      await tapText(tester, 'Send code');
      expect(find.textContaining('a 6-digit code is on its way'), findsOne);

      await tapText(tester, 'Sign in');
      expect(find.text('Enter the 6-digit code.'), findsOneWidget);
      final code = app.container.read(mockBackendProvider).outbox.last.code;
      await tester.enterText(_field(0), code == '000000' ? '111111' : '000000');
      await tapText(tester, 'Sign in');
      expect(find.textContaining('That code is wrong'), findsOneWidget);

      await tester.enterText(_field(0), code);
      await tapText(tester, 'Sign in');
      expect(find.text('On the road now'), findsOneWidget);
    });

    testWidgets('a number without an account reads the same', (tester) async {
      await pumpFleetApp(tester);
      await tapText(tester, 'Sign in with a code');
      await tester.enterText(_field(0), '0209999999');
      await tapText(tester, 'Send code');
      expect(find.textContaining('a 6-digit code is on its way'), findsOne);
      await tester.enterText(_field(0), '123456');
      await tapText(tester, 'Sign in');
      expect(find.textContaining('That code is wrong'), findsOneWidget);
    });
  });

  testWidgets('asked for a code too soon: one sent before can be typed', (
    tester,
  ) async {
    await pumpFleetApp(
      tester,
      overrides: [
        authRepositoryProvider.overrideWith(
          (ref) => _TooSoon(
            ref.watch(mockBackendProvider),
            tokens: () => ref.read(tokenManagerProvider),
          ),
        ),
      ],
    );
    await tapText(tester, 'Sign in with a code');
    await tester.enterText(find.byType(TextField).first, '0271234567');
    await tapText(tester, 'Send code');
    expect(find.text('Send a new code'), findsOneWidget);
    expect(find.textContaining('Wait'), findsOneWidget);
  });

  group('F-01 forgot password', () {
    testWidgets('checks the new password, resets, and goes back to sign in', (
      tester,
    ) async {
      final app = await pumpFleetApp(tester);
      await tapText(tester, 'Forgot password?');
      await tester.enterText(_field(0), owner);
      await tapText(tester, 'Send code');
      await tester.enterText(_field(0), '123456');
      await tester.enterText(_field(1), 'weak');
      await tester.enterText(_field(2), 'weak');
      await tapText(tester, 'Save new password');
      expect(find.textContaining('Use at least 8 characters'), findsOneWidget);
      await tester.enterText(_field(1), 'Trosky2026');
      await tapText(tester, 'Save new password');
      expect(find.text("The two new passwords don't match."), findsOneWidget);
      await tester.enterText(_field(2), 'Trosky2026');
      await tapText(tester, 'Save new password');
      expect(find.text('Your password is changed'), findsOneWidget);
      expect(app.telemetry.names, contains('fleet_reset_completed'));
      await tapText(tester, 'Back to sign in');
      expect(find.text('Fleet Console'), findsOneWidget);
    });

    testWidgets('a refused code says so and keeps the form', (tester) async {
      await pumpFleetApp(
        tester,
        overrides: [
          authRepositoryProvider.overrideWith(
            (ref) => _RefusedReset(
              ref.watch(mockBackendProvider),
              const NotFoundFailure(code: 'OTP_NOT_FOUND', message: ''),
              tokens: () => ref.read(tokenManagerProvider),
            ),
          ),
        ],
      );
      await tapText(tester, 'Forgot password?');
      await tester.enterText(_field(0), owner);
      await tapText(tester, 'Send code');
      await tester.enterText(_field(0), '123456');
      await tester.enterText(_field(1), 'Trosky2026');
      await tester.enterText(_field(2), 'Trosky2026');
      await tapText(tester, 'Save new password');
      expect(find.textContaining('That code is wrong'), findsOneWidget);
    });
  });

  group('F-12 security', () {
    testWidgets('change password: the rule, a wrong current one, then done', (
      tester,
    ) async {
      late _Users users;
      final app = await pumpFleetApp(
        tester,
        signInAs: owner,
        overrides: [
          userRepositoryProvider.overrideWith(
            (ref) => users = _Users(
              ref.watch(mockBackendProvider),
              tokens: () => ref.read(tokenManagerProvider),
            ),
          ),
        ],
      );
      await tapText(tester, 'Asante Transport Ltd');
      await tapText(tester, 'Change password');
      Future<void> fill(String current, String next) async {
        await tester.enterText(_field(0), current);
        await tester.enterText(_field(1), next);
        await tester.enterText(_field(2), next);
        await tapText(tester, 'Save');
      }

      await fill('Trosky2025', 'Trosky2025');
      expect(find.textContaining("that's different"), findsOneWidget);
      expect(users.keys, isEmpty);

      users.answer = const Err(NetworkFailure());
      await fill('Trosky2025', 'Trosky2026');
      expect(find.textContaining('may already have changed'), findsOneWidget);
      users.answer = const Err(
        UnauthorizedFailure(code: 'INVALID_CREDENTIALS', message: ''),
      );
      await tapText(tester, 'Save');
      expect(find.text("That isn't your current password."), findsOneWidget);
      // The same passwords repeat the same request; new ones don't.
      expect(users.keys.toSet(), hasLength(1));
      users.answer = const Ok(MessageResponse(message: 'ok'));
      await fill('Trosky2024', 'Trosky2026');
      expect(users.keys.toSet(), hasLength(2));
      expect(find.textContaining('Password changed.'), findsOneWidget);
      expect(app.telemetry.names, contains('fleet_credential_changed'));
    });

    testWidgets('signs one device out, then the rest; never this browser', (
      tester,
    ) async {
      await pumpFleetApp(tester, signInAs: owner);
      await tapText(tester, 'Asante Transport Ltd');
      await tester.scrollUntilVisible(
        find.text('This browser'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('This browser'), findsOneWidget);
      expect(find.text('iPhone 12'), findsOneWidget);

      Future<void> press(String label) async {
        final button = find.bySemanticsLabel(label);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      await press('Sign out iPhone 12');
      await tapText(tester, 'Cancel');
      expect(find.text('iPhone 12'), findsOneWidget);
      await tapText(tester, 'Sign out other devices');
      await tapText(tester, 'Sign out');
      expect(find.text('2 devices signed out'), findsOneWidget);
      expect(find.text('iPhone 12'), findsNothing);
      expect(find.text('This browser'), findsOneWidget);
      expect(find.text('Sign out other devices'), findsNothing);
    });

    testWidgets('error: devices offline, then Try again', (tester) async {
      final sessions = _Sessions()..offline = true;
      await pumpFleetApp(
        tester,
        signInAs: owner,
        size: phone,
        textScale: 1.3,
        overrides: [
          deviceSessionRepositoryProvider.overrideWithValue(sessions),
        ],
      );
      await tester.tap(find.byTooltip('Account'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Try again'), 200);
      sessions.offline = false;
      await tapText(tester, 'Try again');
      expect(find.text('This browser'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('idle sign-out', () {
    late DateTime now;
    setUp(() => now = fixedNow);

    Future<ProviderContainer> pump(WidgetTester tester) async {
      final app = await pumpFleetApp(tester, signInAs: owner, clock: () => now);
      return app.container;
    }

    Future<void> pass(WidgetTester tester, Duration time) async {
      now = now.add(time);
      await tester.pump(IdleSignOut.checkEvery);
      await tester.pumpAndSettle();
    }

    testWidgets('warns, and staying keeps the session', (tester) async {
      await pump(tester);
      await pass(tester, const Duration(minutes: 27));
      expect(find.text('Are you still there?'), findsNothing);
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('Are you still there?'), findsOneWidget);
      await tapText(tester, 'Stay signed in');
      expect(find.text('Are you still there?'), findsNothing);
      await pass(tester, const Duration(minutes: 27));
      expect(find.text('On the road now'), findsOneWidget);
      expect(find.text('Are you still there?'), findsNothing);
      await pass(tester, const Duration(minutes: 1));
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pumpAndSettle();
      expect(find.text('Are you still there?'), findsNothing);
    });

    testWidgets('the keyboard can not press what the warning covers', (
      tester,
    ) async {
      await pump(tester);
      final button = find.text('Vehicles').first;
      final focus = Focus.of(tester.element(button))..requestFocus();
      await tester.pumpAndSettle();
      expect(focus.hasFocus, isTrue);
      await pass(tester, const Duration(minutes: 28));
      expect(find.text('Are you still there?'), findsOneWidget);
      expect(focus.hasFocus, isFalse);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(find.text('Are you still there?'), findsNothing);
      expect(find.text('On the road now'), findsOneWidget);
    });

    testWidgets('a click or a scroll starts the time again', (tester) async {
      await pump(tester);
      await pass(tester, const Duration(minutes: 27));
      await tapText(tester, 'Vehicles');
      await pass(tester, const Duration(minutes: 27));
      final pointer = TestPointer(1, PointerDeviceKind.mouse)
        ..hover(const Offset(700, 400));
      await tester.sendEventToBinding(pointer.scroll(const Offset(0, 20)));
      await pass(tester, const Duration(minutes: 27));
      expect(find.text('Are you still there?'), findsNothing);
    });

    testWidgets('signs out at the limit, also after the laptop slept, and '
        'the sign-in page says why', (tester) async {
      final container = await pump(tester);
      now = now.add(const Duration(hours: 9));
      // The first click after waking doesn't revive it.
      await tester.tapAt(const Offset(700, 700));
      await tester.pumpAndSettle();
      expect(
        container.read(sessionControllerProvider).value,
        isA<SessionUnauthenticated>(),
      );
      expect(find.text('Are you still there?'), findsNothing);
      expect(
        find.text(
          "You were signed out because this page wasn't used for 30 minutes.",
        ),
        findsOneWidget,
      );
      // Signed out: nothing left to time.
      await pass(tester, const Duration(hours: 1));
      expect(find.text('Are you still there?'), findsNothing);
    });
  });
}
