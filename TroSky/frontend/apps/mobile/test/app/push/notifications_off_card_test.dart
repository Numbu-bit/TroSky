// The way back to notifications after "Not now" (decision 64).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/push/notifications_off_card.dart';
import 'package:mobile/app/push/push_messaging.dart';
import 'package:mobile/app/push/push_service.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/home/application/home_providers.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../helpers/fakes.dart';

class _Messaging implements PushMessaging {
  bool granted = false;
  bool allow = false;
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

class _Location extends FakeLocationService {
  int opened = 0;
  @override
  Future<void> openAppSettings() async => opened++;
}

class _Telemetry implements TelemetryService {
  final events = <String>[];
  @override
  void emit(TelemetryEvent event) {
    if (event.sanitised != null) events.add(event.name);
  }
}

void main() {
  late _Messaging messaging;
  late MockDeviceRepository devices;
  late _Location location;
  late _Telemetry telemetry;

  setUp(() {
    messaging = _Messaging();
    devices = MockDeviceRepository();
    location = _Location();
    telemetry = _Telemetry();
  });

  Future<void> open(
    WidgetTester tester, {
    bool push = true,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
          locationServiceProvider.overrideWithValue(location),
          telemetryProvider.overrideWithValue(telemetry),
        ],
        child: MaterialApp(
          theme: TroskyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(children: const [NotificationsOffCard()]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final title = find.text('This phone is blocking our notifications');

  testWidgets('not shown when allowed, or in a build without push', (
    tester,
  ) async {
    messaging.granted = true;
    await open(tester);
    expect(title, findsNothing);
    await tester.pumpWidget(const SizedBox());
    messaging.granted = false;
    await open(tester, push: false);
    expect(title, findsNothing);
  });

  testWidgets('allowed in the system prompt: registers, and is gone', (
    tester,
  ) async {
    messaging.allow = true;
    await open(tester);
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();
    expect(messaging.prompts, 1);
    expect(devices.tokens, {'install-1': 'token-1'});
    expect(title, findsNothing);
    expect(location.opened, 0);
  });

  testWidgets("refused: opens the phone's settings, and notices the change "
      'on the way back', (tester) async {
    await open(tester, textScale: 1.3);
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();
    expect(location.opened, 0);
    await tester.tap(find.text('Open phone settings'));
    await tester.pumpAndSettle();
    expect(messaging.prompts, 1);
    expect(location.opened, 1);
    expect(telemetry.events, [
      'notifications_off_answered',
      'notifications_settings_opened',
    ]);

    messaging.granted = true;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    expect(devices.tokens, {'install-1': 'token-1'});
  });
}
