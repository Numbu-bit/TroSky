import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/account/application/identity_providers.dart';
import 'package:mobile/passenger/account/presentation/change_phone_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

const _byEmail = PhoneChangeStartedResponse(
  channel: PhoneChangeChannel.email,
  otpSentTo: 'kwame@gmail.com',
);
const _bySms = PhoneChangeStartedResponse(
  channel: PhoneChangeChannel.sms,
  otpSentTo: '+233201234567',
);

class _FakePhoneChange implements PhoneChangeRepository {
  Result<PhoneChangeStartedResponse> started = const Ok(_bySms);
  Result<UserResponse> confirmed = Ok(_user('+233201234567'));
  final starts = <ChangePhoneRequest>[];
  final confirms = <ChangePhoneConfirmRequest>[];

  @override
  Future<Result<PhoneChangeStartedResponse>> start(
    ChangePhoneRequest request,
  ) async {
    starts.add(request);
    return started;
  }

  @override
  Future<Result<UserResponse>> confirm(
    ChangePhoneConfirmRequest request,
  ) async {
    confirms.add(request);
    return confirmed;
  }
}

UserResponse _user(String number) => UserResponse(
  id: 'user-1',
  phoneNumber: number,
  email: 'kwame@gmail.com',
  isActive: true,
  phoneVerified: true,
  emailVerified: true,
  roles: const ['passenger'],
  createdAt: DateTime.utc(2026),
);

class _Session extends SessionController {
  UserResponse? updated;

  @override
  Future<SessionState> build() async =>
      SessionAuthenticated(_user('+233244000101'));

  @override
  Future<void> applyUpdatedUser(UserResponse user) async => updated = user;
}

void main() {
  late _FakePhoneChange repository;
  late _Session session;

  setUp(() {
    repository = _FakePhoneChange();
    session = _Session();
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: AppRoute.changePhone.path,
      routes: [
        GoRoute(
          path: AppRoute.changePhone.path,
          name: AppRoute.changePhone.name,
          builder: (_, _) => const ChangePhoneScreen(),
        ),
        GoRoute(
          path: AppRoute.changePhoneVerify.path,
          name: AppRoute.changePhoneVerify.name,
          builder: (_, state) => ChangePhoneVerifyScreen(
            args: state.extra! as ChangePhoneVerifyArgs,
          ),
        ),
        GoRoute(
          path: AppRoute.personalInfo.path,
          name: AppRoute.personalInfo.name,
          builder: (_, _) => const Scaffold(body: Text('personal info')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          phoneChangeRepositoryProvider.overrideWithValue(repository),
          sessionControllerProvider.overrideWith(() => session),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submit(
    WidgetTester tester, {
    String number = '020 123 4567',
  }) async {
    await tester.enterText(find.byKey(const Key('changePhoneNumber')), number);
    await tester.enterText(find.byType(TextField).last, 'MyPass77');
    await tester.pump();
    await tester.tap(find.text('Send verification code'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester) async {
    await tester.enterText(find.byKey(const Key('changePhoneCode')), '123456');
    await tester.pump();
    await tester.tap(find.widgetWithText(TroskyButton, 'Confirm new number'));
    await tester.pumpAndSettle();
  }

  testWidgets('new number, code, and back with the account updated', (
    tester,
  ) async {
    await open(tester);
    await submit(tester);
    expect(repository.starts.single.newPhoneNumber, '+233201234567');
    expect(repository.starts.single.currentPassword, 'MyPass77');
    expect(find.text('Confirm your new number'), findsOneWidget);

    await confirm(tester);
    expect(repository.confirms.single.newPhoneNumber, '+233201234567');
    expect(repository.confirms.single.code, '123456');
    expect(session.updated!.phoneNumber, '+233201234567');
    expect(find.text('personal info'), findsOneWidget);
    expect(find.textContaining('Phone number changed.'), findsOneWidget);
  });

  testWidgets('a code sent by email names the address, masked', (tester) async {
    repository.started = const Ok(_byEmail);
    await open(tester);
    await submit(tester);
    expect(find.textContaining('k***@gmail.com'), findsOneWidget);
    expect(find.textContaining('kwame@gmail.com'), findsNothing);
  });

  testWidgets('a bad number or their own is stopped before sending', (
    tester,
  ) async {
    await open(tester);
    await submit(tester, number: '12');
    expect(find.text('Enter a valid Ghana phone number.'), findsOneWidget);
    await submit(tester, number: '0244000101');
    expect(find.text('That is already your number.'), findsOneWidget);
    expect(repository.starts, isEmpty);
  });

  for (final (code, message) in [
    ('INVALID_CREDENTIALS', "That password doesn't match our records."),
    (
      'PHONE_ALREADY_REGISTERED',
      'This number is already linked to another TroSky account.',
    ),
    (
      'EMAIL_REQUIRED',
      'Add an email address to your account first. The code is sent there.',
    ),
  ]) {
    testWidgets('$code is explained and nothing moves on', (tester) async {
      repository.started = Err(ConflictFailure(code: code, message: ''));
      await open(tester);
      await submit(tester);
      expect(find.text(message), findsOneWidget);
      expect(find.byType(ChangePhoneScreen), findsOneWidget);
    });
  }

  testWidgets('an expired code keeps them on the code step', (tester) async {
    repository.confirmed = const Err(
      ConflictFailure(code: 'OTP_EXPIRED', message: ''),
    );
    await open(tester);
    await submit(tester);
    await confirm(tester);
    expect(find.byType(ChangePhoneVerifyScreen), findsOneWidget);
    expect(find.textContaining('expired'), findsOneWidget);
    expect(session.updated, isNull);
  });

  testWidgets('another code can be asked for after a minute', (tester) async {
    await open(tester);
    await submit(tester);
    await tester.tap(find.textContaining('Resend in'), warnIfMissed: false);
    await tester.pump();
    expect(repository.starts, hasLength(1));
    // The countdown ticks once per second.
    for (var second = 0; second < 61; second++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(repository.starts, hasLength(2));
  });

  test('the password is never printed', () {
    const args = ChangePhoneVerifyArgs(
      request: ChangePhoneRequest(
        newPhoneNumber: '+233201234567',
        currentPassword: 'MyPass77',
      ),
      started: _bySms,
    );
    expect('$args', isNot(contains('MyPass77')));
    expect('$args', isNot(contains('201234567')));
  });
}
