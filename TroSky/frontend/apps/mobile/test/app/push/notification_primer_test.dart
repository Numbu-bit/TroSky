import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/push/notification_primer.dart';
import 'package:mobile/app/push/push_messaging.dart';
import 'package:mobile/app/push/push_service.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _Messaging implements PushMessaging {
  bool granted = false;
  bool allow = true;
  int prompts = 0;

  @override
  Future<void> start() async {}
  @override
  Future<bool> requestPermission() async {
    prompts++;
    return granted = allow;
  }

  @override
  Future<bool> permitted() async => granted;
  @override
  Future<String?> token() async => 'token-1';
  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
  @override
  Stream<String?> get openedLinks => const Stream.empty();
  @override
  Future<String?> launchLink() async => null;
  @override
  Stream<void> get foregroundMessages => const Stream.empty();
  @override
  Future<void> deleteToken() async {}
}

class _Ids implements PushDeviceIdStore {
  @override
  Future<String> deviceId() async => 'install-1';
}

class _Store implements NotificationPrimerStore {
  bool shown = false;
  @override
  Future<bool> seen() async => shown;
  @override
  Future<void> markSeen() async => shown = true;
}

class _Telemetry implements TelemetryService {
  final events = <TelemetryEvent>[];
  @override
  void emit(TelemetryEvent event) => events.add(event);
}

void main() {
  late _Messaging messaging;
  late MockDeviceRepository devices;
  late _Store store;
  late _Telemetry telemetry;

  setUp(() {
    messaging = _Messaging();
    devices = MockDeviceRepository();
    store = _Store();
    telemetry = _Telemetry();
  });

  Future<void> open(WidgetTester tester, {bool push = true}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          pushServiceProvider.overrideWithValue(
            push
                ? PushService(
                    messaging: messaging,
                    devices: () => devices,
                    ids: _Ids(),
                    onOpen: (_) {},
                    onForeground: () {},
                  )
                : null,
          ),
          notificationPrimerStoreProvider.overrideWithValue(store),
          telemetryProvider.overrideWithValue(telemetry),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: TroskyTheme.light(),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en')],
          home: Consumer(
            builder: (context, ref, _) => Scaffold(
              body: Center(
                child: TextButton(
                  onPressed: () =>
                      unawaited(maybeShowNotificationPrimer(context, ref)),
                  child: const Text('book'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('book'));
    await tester.pumpAndSettle();
  }

  List<String> names() => [for (final e in telemetry.events) e.name];

  testWidgets('explains first; "Turn on" then shows the system prompt and '
      'registers', (tester) async {
    await open(tester);
    expect(find.text('Know when your driver answers'), findsOneWidget);
    expect(messaging.prompts, 0);
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();
    expect(messaging.prompts, 1);
    expect(devices.tokens, {'install-1': 'token-1'});
    expect(names(), ['push_primer_shown', 'push_primer_answered']);
    expect(telemetry.events.last.params, {'choice': 'allow', 'granted': true});
  });

  testWidgets('"Not now" never shows the system prompt', (tester) async {
    await open(tester);
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();
    expect(messaging.prompts, 0);
    expect(devices.tokens, isEmpty);
    expect(telemetry.events.last.params, {'choice': 'later', 'granted': false});
  });

  testWidgets('only once per install', (tester) async {
    store.shown = true;
    await open(tester);
    expect(find.byKey(const Key('notificationPrimer')), findsNothing);
    expect(telemetry.events, isEmpty);
  });

  testWidgets('not when notifications are already on', (tester) async {
    messaging.granted = true;
    await open(tester);
    expect(find.byKey(const Key('notificationPrimer')), findsNothing);
    expect(store.shown, isTrue);
  });

  testWidgets('not in builds without push', (tester) async {
    await open(tester, push: false);
    expect(find.byKey(const Key('notificationPrimer')), findsNothing);
    expect(store.shown, isFalse);
  });

  testWidgets('fits at 1.3x text on 360 x 640', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await open(tester);
    tester.view.physicalSize = const Size(360, 640);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  // Derived sheet (decision 55): saved to design/P-07/derived/.
  testWidgets('notification primer, 390 x 844', (tester) async {
    await open(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/notification_primer_390.png'),
    );
  }, tags: ['golden']);
}
