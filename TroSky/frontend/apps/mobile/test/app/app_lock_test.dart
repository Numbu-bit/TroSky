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

  /// When set, the next check can't be shown at all.
  bool unavailable = false;

  /// Held open until completed, to test a prompt that sends the app away.
  Completer<bool>? hold;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<AppLockAuthResult> authenticate(String reason) async {
    reasons.add(reason);
    if (unavailable) return AppLockAuthResult.unavailable;
    final ok = switch (hold) {
      final h? => await h.future,
      null => answers.isEmpty ? false : answers.removeAt(0),
    };
    return ok ? AppLockAuthResult.matched : AppLockAuthResult.cancelled;
  }
}

/// Answers "supported?" only when [answer] completes.
class _SlowSupport implements AppLockAuthenticator {
  _SlowSupport(this.answer);
  final Future<bool> answer;
  @override
  Future<bool> isSupported() => answer;
  @override
  Future<AppLockAuthResult> authenticate(String reason) async =>
      AppLockAuthResult.cancelled;
}

const _matched = AppLockAuthResult.matched;
const _cancelled = AppLockAuthResult.cancelled;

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
        appLockEnabledProvider.overrideWithValue(true),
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
      expect(await lock.enable('on'), _cancelled);
      expect(c.read(appLockProvider), AppLockState.disabled);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(appLockPrefKey(_userId)), isNull);

      auth.answers.add(true);
      expect(await lock.enable('on'), _matched);
      expect(c.read(appLockProvider), AppLockState.unlocked);
      expect(prefs.getBool(appLockPrefKey(_userId)), isTrue);
      expect(auth.reasons, ['on', 'on']);
    });

    test('turning it off needs the check too', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.addAll([true, false]);
      await lock.unlock('unlock');
      expect(await lock.disable('off'), _cancelled);
      expect(c.read(appLockProvider), AppLockState.unlocked);
      auth.answers.add(true);
      expect(await lock.disable('off'), _matched);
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
      now = now.add(const Duration(seconds: 10));
      expect(lock.noteResumed(), isFalse);
      auth.hold!.complete(false);
      expect(await turningOff, _cancelled);
      expect(c.read(appLockProvider), AppLockState.unlocked);
    });

    test(
      'a switch prompt left up 30 s or more, then cancelled, locks',
      () async {
        final c = await restored(on: true);
        final lock = c.read(appLockProvider.notifier);
        auth.answers.add(true);
        await lock.unlock('u');

        auth.hold = Completer<bool>();
        final turningOff = lock.disable('off');
        lock.noteBackgrounded();
        now = now.add(const Duration(minutes: 2));
        // Still prompting: nothing locks under the prompt.
        expect(lock.noteResumed(), isFalse);
        expect(c.read(appLockProvider), AppLockState.unlocked);
        auth.hold!.complete(false);
        expect(await turningOff, _cancelled);
        expect(c.read(appLockProvider), AppLockState.locked);
      },
    );

    test('a switch prompt that matches after a long wait stays open', () async {
      final c = await restored(on: true);
      final lock = c.read(appLockProvider.notifier);
      auth.answers.add(true);
      await lock.unlock('u');

      auth.hold = Completer<bool>();
      final turningOff = lock.disable('off');
      lock.noteBackgrounded();
      now = now.add(const Duration(minutes: 2));
      expect(lock.noteResumed(), isFalse);
      auth.hold!.complete(true);
      expect(await turningOff, _matched);
      expect(c.read(appLockProvider), AppLockState.disabled);
    });

    test(
      'a switch prompt that ends while hidden: the resume decides',
      () async {
        final c = await restored(on: true);
        final lock = c.read(appLockProvider.notifier);
        auth.answers.add(true);
        await lock.unlock('u');

        auth.hold = Completer<bool>();
        final turningOff = lock.disable('off');
        lock.noteBackgrounded();
        now = now.add(const Duration(seconds: 5));
        // The prompt fails without the app coming back (a lockout, say).
        auth.hold!.complete(false);
        expect(await turningOff, _cancelled);
        expect(c.read(appLockProvider), AppLockState.unlocked);
        now = now.add(const Duration(minutes: 2));
        expect(lock.noteResumed(), isTrue);
        expect(c.read(appLockProvider), AppLockState.locked);
      },
    );

    test('the kill switch keeps it off whatever was saved', () async {
      SharedPreferences.setMockInitialValues({appLockPrefKey(_userId): true});
      final c = ProviderContainer(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _Session(SessionAuthenticated(_user)),
          ),
          appLockAuthenticatorProvider.overrideWithValue(auth),
          appLockEnabledProvider.overrideWithValue(false),
        ],
      );
      addTearDown(c.dispose);
      c.listen(appLockProvider, (_, _) {});
      await c.read(sessionControllerProvider.future);
      await settle();
      expect(c.read(appLockProvider), AppLockState.disabled);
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
          appLockEnabledProvider.overrideWithValue(true),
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
            builder: (_, child) => AppLockGate(
              sos: sos,
              sosScreen: (context) => Scaffold(
                body: Column(
                  children: [
                    const Text('SOS screen'),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Close SOS'),
                    ),
                  ],
                ),
              ),
              child: child!,
            ),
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

    testWidgets('locked: screen readers hear only the lock, never the app '
        'behind it', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpGate(tester, on: true);
      expect(find.bySemanticsLabel('TroSky is locked'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Your ticket', skipOffstage: false),
        findsNothing,
      );
      semantics.dispose();
    });

    testWidgets('SOS opens over the lock; closing it covers again', (
      tester,
    ) async {
      await pumpGate(tester, on: true);
      await tester.tap(find.byKey(const Key('appLockSos')));
      // Mid-transition, the app underneath is never painted.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Your ticket'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('SOS screen'), findsOneWidget);
      expect(find.text('Your ticket'), findsNothing);
      // SOS stays out of the app's own navigation.
      expect(
        router.routerDelegate.currentConfiguration.last.matchedLocation,
        '/',
      );
      expect(
        telemetry.events.map((e) => e.name),
        contains('app_lock_sos_tapped'),
      );

      await tester.tap(find.text('Close SOS'));
      await tester.pumpAndSettle();
      expect(find.text('SOS screen'), findsNothing);
      expect(find.byKey(const Key('appLockScreen')), findsOneWidget);
      expect(find.text('Your ticket'), findsNothing);
    });

    testWidgets('Android back closes SOS over the lock, never the app', (
      tester,
    ) async {
      await pumpGate(tester, on: true);
      router.push('/');
      await tester.pumpAndSettle();
      final depth = router.routerDelegate.currentConfiguration.matches.length;

      // Only the lock: back changes nothing underneath.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(router.routerDelegate.currentConfiguration.matches.length, depth);
      expect(find.byKey(const Key('appLockScreen')), findsOneWidget);

      // SOS open: back closes it and shows the lock again.
      await tester.tap(find.byKey(const Key('appLockSos')));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('SOS screen'), findsNothing);
      expect(find.byKey(const Key('appLockScreen')), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.matches.length, depth);
    });

    testWidgets('a second Unlock tap while asking is not a failure', (
      tester,
    ) async {
      await pumpGate(tester, on: true);
      telemetry.events.clear();
      auth.hold = Completer<bool>();
      await tester.tap(find.byKey(const Key('appLockUnlock')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('appLockUnlock')));
      await tester.pump();
      auth.hold!.complete(true);
      await tester.pumpAndSettle();
      expect(telemetry.events.map((e) => e.name), ['app_lock_unlocked']);
      expect(find.text('Your ticket'), findsOneWidget);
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
    late _Telemetry telemetry;
    setUp(() => telemetry = _Telemetry());

    Future<ProviderContainer> pumpTile(
      WidgetTester tester, {
      bool on = false,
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
          appLockEnabledProvider.overrideWithValue(true),
          telemetryProvider.overrideWithValue(telemetry),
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
      expect(telemetry.events.single.name, 'app_lock_toggled');
    });

    testWidgets('tapping the words toggles too, not only the switch', (
      tester,
    ) async {
      await pumpTile(tester);
      auth.answers.add(true);
      await tester.tap(find.text('App lock'));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isTrue);
    });

    testWidgets('cancelled: stays off, says nothing', (tester) async {
      await pumpTile(tester);
      auth.answers.add(false);
      await tester.tap(find.byKey(const Key('appLockSwitch')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isFalse);
      expect(find.byType(SnackBar), findsNothing);
      expect(telemetry.events.single.name, 'app_lock_toggle_cancelled');
    });

    testWidgets("the phone can't ask: says so", (tester) async {
      await pumpTile(tester);
      auth.unavailable = true;
      await tester.tap(find.byKey(const Key('appLockSwitch')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isFalse);
      expect(
        find.text("Couldn't ask for your fingerprint, face or PIN. Try again."),
        findsOneWidget,
      );
      expect(telemetry.events.single.name, 'app_lock_toggle_unavailable');
    });

    testWidgets('turns off after the check', (tester) async {
      final c = await pumpTile(tester, on: true);
      // A restored session starts locked; unlock first, as the gate would.
      auth.answers.addAll([true, true]);
      await tester.runAsync(() => c.read(appLockProvider.notifier).unlock('u'));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isTrue);
      await tester.tap(find.byKey(const Key('appLockSwitch')));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
      expect(theSwitch(tester).value, isFalse);
      expect(c.read(appLockProvider), AppLockState.disabled);
      expect(find.text('App lock is off'), findsOneWidget);
    });

    testWidgets('greyed out while checking the phone', (tester) async {
      final gate = Completer<bool>();
      final slow = _SlowSupport(gate.future);
      SharedPreferences.setMockInitialValues({});
      final c = ProviderContainer(
        overrides: [
          sessionControllerProvider.overrideWith(
            () => _Session(SessionAuthenticated(_user)),
          ),
          appLockAuthenticatorProvider.overrideWithValue(slow),
          appLockEnabledProvider.overrideWithValue(true),
          telemetryProvider.overrideWithValue(telemetry),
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
      await tester.pump();
      expect(theSwitch(tester).onChanged, isNull);
      gate.complete(true);
      await tester.pumpAndSettle();
      expect(theSwitch(tester).onChanged, isNotNull);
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
