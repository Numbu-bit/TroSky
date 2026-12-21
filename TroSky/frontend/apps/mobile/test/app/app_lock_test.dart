import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile/app/app_lock.dart';
import 'package:mobile/app/app_lock_gate.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

const _userId = '2f6b1c0e-7d3a-4b8e-9c1a-5e2f7a9b3c41';

final _user = UserResponse(
  id: _userId,
  phoneNumber: '+233241234567',
  isActive: true,
  phoneVerified: true,
  emailVerified: false,
  roles: const ['passenger'],
  createdAt: DateTime.utc(2026, 7),
);

/// A session the test moves by hand.
class _Session extends SessionController {
  _Session(this.initial);

  final SessionState initial;

  @override
  Future<SessionState> build() async => initial;

  void set(SessionState next) => state = AsyncData(next);

  @override
  Future<void> signOut() async => set(const SessionUnauthenticated());
}

class _Auth implements AppLockAuthenticator {
  bool supported = true;
  final List<bool> answers = [];
  final List<String> reasons = [];

  /// Held open until completed, to test a prompt that sends the app away.
  Completer<bool>? hold;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<bool> authenticate(String reason) async {
    reasons.add(reason);
    if (hold case final h?) return h.future;
    return answers.isEmpty ? false : answers.removeAt(0);
  }
}

class _Telemetry implements TelemetryService {
  final List<TelemetryEvent> events = [];
  @override
  void emit(TelemetryEvent event) => events.add(event);
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _Auth auth;
  late DateTime now;

  setUp(() {
    auth = _Auth();
    now = DateTime.utc(2026, 12, 21, 9);
  });

  ProviderContainer container(SessionState initial) {
    final c = ProviderContainer(
      overrides: [
        sessionControllerProvider.overrideWith(() => _Session(initial)),
        appLockAuthenticatorProvider.overrideWithValue(auth),
        appLockClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle() => Future<void>.delayed(Duration.zero);

  Future<ProviderContainer> restored({required bool on}) async {
    SharedPreferences.setMockInitialValues({
      if (on) appLockPrefKey(_userId): true,
    });
    final c = container(SessionAuthenticated(_user));
    c.listen(appLockProvider, (_, _) {});
    await c.read(sessionControllerProvider.future);
    await settle();
    await settle();
    return c;
  }

  group('AppLockController', () {
    test('nobody signed in: off', () async {
      SharedPreferences.setMockInitialValues({});
      final c = container(const SessionUnauthenticated());
      c.listen(appLockProvider, (_, _) {});
      await c.read(sessionControllerProvider.future);
      await settle();
      expect(c.read(appLockProvider), AppLockState.disabled);
    });

    test('a restored session with the lock on starts locked', () async {
      final c = await restored(on: true);
      expect(c.read(appLockProvider), AppLockState.locked);
    });

    test('a restored session with the lock off stays open', () async {
      final c = await restored(on: false);
      expect(c.read(appLockProvider), AppLockState.disabled);
    });

    test('a sign-in the person just did does not lock', () async {
      SharedPreferences.setMockInitialValues({appLockPrefKey(_userId): true});
      final c = container(const SessionUnauthenticated());
      c.listen(appLockProvider, (_, _) {});
      await c.read(sessionControllerProvider.future);
      await settle();
      (c.read(sessionControllerProvider.notifier) as _Session).set(
        SessionAuthenticated(_user),
      );
      expect(c.read(appLockProvider), AppLockState.checking);
      await settle();
      await settle();
      expect(c.read(appLockProvider), AppLockState.unlocked);
    });

    test('turning it on needs the check; cancelling changes nothing', () async {
      final c = await restored(on: false);
      final lock = c.read(appLockProvider.notifier);

      auth.answers.add(false);
      expect(await lock.enable('on'), isFalse);
      expect(c.read(appLockProvider), AppLockState.disabled);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(appLockPrefKey(_userId)), isNull);

      auth.answers.add(true);
      expect(await lock.enable('on'), isTrue);
      expect(c.read(appLockProvider), AppLockState.unlocked);
      expect(prefs.getBool(appLockPrefKey(_userId)), isTrue);
      expect(auth.reasons, ['on', 'on']);
    });

    test('turning it off needs the check too', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.addAll([true, false]);
      await lock.unlock('unlock');
      expect(await lock.disable('off'), isFalse);
      expect(c.read(appLockProvider), AppLockState.unlocked);
      auth.answers.add(true);
      expect(await lock.disable('off'), isTrue);
      expect(c.read(appLockProvider), AppLockState.disabled);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(appLockPrefKey(_userId)), isFalse);
    });

    test('unlock: a failed check stays locked, a match opens', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.add(false);
      expect(await lock.unlock('u'), isFalse);
      expect(c.read(appLockProvider), AppLockState.locked);
      auth.answers.add(true);
      expect(await lock.unlock('u'), isTrue);
      expect(c.read(appLockProvider), AppLockState.unlocked);
    });

    test('back within 30 s stays open; after 30 s locks', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.add(true);
      await lock.unlock('u');

      lock.noteBackgrounded();
      now = now.add(const Duration(seconds: 29));
      expect(lock.noteResumed(), isFalse);
      expect(c.read(appLockProvider), AppLockState.unlocked);

      lock.noteBackgrounded();
      now = now.add(appLockGrace);
      expect(lock.noteResumed(), isTrue);
      expect(c.read(appLockProvider), AppLockState.locked);
    });

    test('the prompt sending the app away does not count', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.add(true);
      await lock.unlock('u');

      auth.hold = Completer<bool>();
      final turningOff = lock.disable('off');
      lock.noteBackgrounded();
      now = now.add(const Duration(minutes: 2));
      expect(lock.noteResumed(), isFalse);
      auth.hold!.complete(false);
      expect(await turningOff, isFalse);
      expect(c.read(appLockProvider), AppLockState.unlocked);
    });

    test('signing out turns it off; no unlocked state survives', () async {
      final c = await restored(on: true);
      final session = c.read(sessionControllerProvider.notifier) as _Session;
      session.set(const SessionUnauthenticated());
      expect(c.read(appLockProvider), AppLockState.disabled);
      // Signing back in (password typed) opens without a prompt.
      session.set(SessionAuthenticated(_user));
      await settle();
      await settle();
      expect(c.read(appLockProvider), AppLockState.unlocked);
      expect(auth.reasons, isEmpty);
    });
  });

  group('AppLockGate', () {
    late _Telemetry telemetry;
    late GoRouter router;

    setUp(() {
      telemetry = _Telemetry();
      router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Your ticket')),
          ),
          GoRoute(
            path: AppRoute.sosAlert.path,
            name: AppRoute.sosAlert.name,
            builder: (_, _) => const Scaffold(body: Text('SOS screen')),
          ),
        ],
      );
    });

    Future<ProviderContainer> pumpGate(
      WidgetTester tester, {
      required bool on,
      bool sos = true,
    }) async {
      SharedPreferences.setMockInitialValues({
        if (on) appLockPrefKey(_userId): true,
      });
      final c = ProviderContainer(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _Session(SessionAuthenticated(_user)),
          ),
          appLockAuthenticatorProvider.overrideWithValue(auth),
          appLockClockProvider.overrideWithValue(() => now),
          routerProvider.overrideWithValue(router),
          telemetryProvider.overrideWithValue(telemetry),
        ],
      );
      addTearDown(c.dispose);
      await tester.runAsync(() => c.read(sessionControllerProvider.future));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp.router(
            theme: TroskyTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
            builder: (_, child) => AppLockGate(sos: sos, child: child!),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      return c;
    }

    testWidgets('lock off: the app shows', (tester) async {
      await pumpGate(tester, on: false);
      expect(find.text('Your ticket'), findsOneWidget);
      expect(find.byKey(const Key('appLockScreen')), findsNothing);
    });

    testWidgets('locked: covers the app and asks once on its own', (
      tester,
    ) async {
      await pumpGate(tester, on: true);
      expect(find.byKey(const Key('appLockScreen')), findsOneWidget);
      expect(find.text('Your ticket'), findsNothing);
      expect(find.text('TroSky is locked'), findsOneWidget);
      expect(auth.reasons, ['Unlock TroSky']);
      expect(
        telemetry.events.map((e) => e.name),
        containsAll(['app_lock_shown', 'app_lock_unlock_failed']),
      );

      // Cancelled: it waits for Unlock instead of asking again.
      await tester.pumpAndSettle();
      expect(auth.reasons, hasLength(1));

      auth.answers.add(true);
      await tester.tap(find.byKey(const Key('appLockUnlock')));
      await tester.pumpAndSettle();
      expect(find.text('Your ticket'), findsOneWidget);
      expect(find.byKey(const Key('appLockScreen')), findsNothing);
    });

    testWidgets('SOS opens over the lock; closing it covers again', (
      tester,
    ) async {
      await pumpGate(tester, on: true);
      await tester.tap(find.byKey(const Key('appLockSos')));
      await tester.pumpAndSettle();
      expect(find.text('SOS screen'), findsOneWidget);
      expect(find.byKey(const Key('appLockScreen')), findsNothing);
      expect(
        telemetry.events.map((e) => e.name),
        contains('app_lock_sos_tapped'),
      );

      router.pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('appLockScreen')), findsOneWidget);
      expect(find.text('Your ticket'), findsNothing);
    });

    testWidgets('no SOS in builds without it', (tester) async {
      await pumpGate(tester, on: true, sos: false);
      expect(find.byKey(const Key('appLockSos')), findsNothing);
    });

    testWidgets('Sign out leaves the lock', (tester) async {
      final c = await pumpGate(tester, on: true);
      await tester.tap(find.byKey(const Key('appLockSignOut')));
      await tester.pumpAndSettle();
      expect(c.read(appLockProvider), AppLockState.disabled);
      expect(find.byKey(const Key('appLockScreen')), findsNothing);
    });
  });

  group('AppLockSwitchTile', () {
    Future<ProviderContainer> pumpTile(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _Session(SessionAuthenticated(_user)),
          ),
          appLockAuthenticatorProvider.overrideWithValue(auth),
          telemetryProvider.overrideWithValue(_Telemetry()),
        ],
      );
      addTearDown(c.dispose);
      await tester.runAsync(() => c.read(sessionControllerProvider.future));
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            theme: TroskyTheme.light(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: AppLockSwitchTile()),
          ),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      return c;
    }

    Switch theSwitch(WidgetTester tester) =>
        tester.widget<Switch>(find.byKey(const Key('appLockSwitch')));

    testWidgets('turns on after the check', (tester) async {
      final c = await pumpTile(tester);
      expect(theSwitch(tester).value, isFalse);
      auth.answers.add(true);
      await tester.tap(find.byKey(const Key('appLockSwitch')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isTrue);
      expect(c.read(appLockProvider), AppLockState.unlocked);
      expect(find.text('App lock is on'), findsOneWidget);
      expect(auth.reasons, ["Confirm it's you to turn on app lock"]);
    });

    testWidgets('no screen lock on the phone: greyed out with a reason', (
      tester,
    ) async {
      auth.supported = false;
      await pumpTile(tester);
      expect(theSwitch(tester).onChanged, isNull);
      expect(
        find.text('Set a screen lock on your phone first'),
        findsOneWidget,
      );
    });
  });
}
