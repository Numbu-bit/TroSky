import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/push/push_messaging.dart';
import 'package:mobile/app/push/push_service.dart';
import 'package:mobile/app/routes.dart';
import 'package:mobile/passenger/notifications/application/notification_router.dart';
import 'package:trosky_api/trosky_api.dart';

class _FakeMessaging implements PushMessaging {
  bool allow = true;
  bool granted = true;
  int prompts = 0;
  String? current = 'token-1';
  String? launch;
  int starts = 0;
  int deletes = 0;
  final refreshes = StreamController<String>.broadcast();
  final opened = StreamController<String?>.broadcast();
  final foreground = StreamController<void>.broadcast();

  @override
  Future<void> start() async => starts++;

  @override
  Future<bool> requestPermission() async {
    prompts++;
    return granted = allow;
  }

  @override
  Future<bool> permitted() async => granted;

  @override
  Future<String?> token() async => current;

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;

  @override
  Stream<String?> get openedLinks => opened.stream;

  @override
  Future<String?> launchLink() async => launch;

  @override
  Stream<void> get foregroundMessages => foreground.stream;

  @override
  Future<void> deleteToken() async {
    deletes++;
    current = null;
  }
}

class _FixedId implements PushDeviceIdStore {
  @override
  Future<String> deviceId() async => 'install-1';
}

void main() {
  late _FakeMessaging messaging;
  late MockDeviceRepository devices;
  late List<String?> opened;
  late int foregrounds;
  late PushService push;

  setUp(() {
    messaging = _FakeMessaging();
    devices = MockDeviceRepository();
    opened = [];
    foregrounds = 0;
    push = PushService(
      messaging: messaging,
      devices: () => devices,
      ids: _FixedId(),
      onOpen: opened.add,
      onForeground: () => foregrounds++,
    );
  });

  tearDown(() => push.dispose());

  test('signing in registers the token for this install', () async {
    await push.signedIn();
    expect(devices.tokens, {'install-1': 'token-1'});
    expect(push.registered, isTrue);
  });

  test('signing in never shows the system prompt (audit 01 #11)', () async {
    messaging.granted = false;
    await push.signedIn();
    expect(messaging.prompts, 0);
    expect(devices.tokens, isEmpty);
    expect(push.registered, isFalse);
  });

  test('askPermission prompts, then registers when allowed', () async {
    messaging.granted = false;
    await push.signedIn();
    expect(await push.askPermission(), isTrue);
    expect(messaging.prompts, 1);
    expect(devices.tokens, {'install-1': 'token-1'});
  });

  test('a refused prompt registers nothing', () async {
    messaging
      ..granted = false
      ..allow = false;
    expect(await push.askPermission(), isFalse);
    expect(devices.tokens, isEmpty);
    expect(push.registered, isFalse);
  });

  test('a rotated token is sent again', () async {
    await push.signedIn();
    messaging.refreshes.add('token-2');
    await pumpEventQueue();
    expect(devices.tokens['install-1'], 'token-2');
  });

  test('signing out removes the token from the account, then here', () async {
    await push.signedIn();
    await push.signingOut();
    expect(devices.tokens, {'install-1': null});
    expect(messaging.deletes, 1);
    expect(push.registered, isFalse);
  });

  test(
    'a session ended by the backend only throws the local token away',
    () async {
      await push.signedIn();
      await push.sessionEnded();
      expect(devices.tokens, {'install-1': 'token-1'});
      expect(messaging.deletes, 1);
    },
  );

  test('a session ended before this run registered throws the token away '
      'too', () async {
    await push.sessionEnded();
    expect(messaging.deletes, 1);
    expect(devices.tokens, isEmpty);
  });

  test('taps and foreground pushes reach the app', () async {
    messaging.launch = '/bookings/b1';
    await push.signedIn();
    messaging.opened.add('/wallet');
    messaging.foreground.add(null);
    await pumpEventQueue();
    expect(opened, ['/bookings/b1', '/wallet']);
    expect(foregrounds, 1);
  });

  test('signing in twice starts Firebase and listens once', () async {
    messaging.granted = false;
    await push.signedIn();
    await push.signedIn();
    messaging.opened.add('/wallet');
    await pumpEventQueue();
    expect(opened, ['/wallet']);
  });

  test('builds without settings have no push', () {
    expect(PushConfig.fromDefines().enabled, isFalse);
  });

  group('where a tapped push goes (pushDestination)', () {
    const trip = '/driver/trips/3f2b8c1e-6d4a-4e8f-9a7b-2c1d0e9f8a7b';
    NotificationRoute? driverAt(
      String? current,
      String? link, {
      bool notificationsOn = true,
    }) => pushDestination(
      link,
      driver: true,
      notificationsOn: notificationsOn,
      openRoutes: {?current},
    );

    test('a trip opens driver Home from the tabs', () {
      final route = driverAt(AppRoute.driverEarnings.name, trip)!;
      expect(route.routeName, AppRoute.driverHome.name);
      expect(route.useGo, isTrue);
    });

    test('a trip or /profile never closes a trip, its QR or the requests', () {
      for (final busy in [
        AppRoute.driverTrip,
        AppRoute.driverBoardingQr,
        AppRoute.driverIncident,
        AppRoute.driverRequests,
        AppRoute.driverDocumentUpload,
        AppRoute.driverWithdraw,
      ]) {
        expect(driverAt(busy.name, trip), isNull, reason: busy.name);
        expect(driverAt(busy.name, '/profile'), isNull, reason: busy.name);
      }
    });

    test('a pushed screen (Documents, the inbox) opens over a busy one', () {
      final docs = driverAt(AppRoute.driverTrip.name, '/driver/documents')!;
      expect(docs.routeName, AppRoute.driverDocuments.name);
      expect(docs.useGo, isFalse);
      final inbox = driverAt(AppRoute.driverTrip.name, '/bookings/x')!;
      expect(inbox.routeName, AppRoute.notifications.name);
    });

    test('a trip still holds under Documents or the inbox', () {
      for (final top in [AppRoute.driverDocuments, AppRoute.notifications]) {
        expect(
          pushDestination(
            trip,
            driver: true,
            notificationsOn: true,
            openRoutes: {
              AppRoute.driverHome.name,
              AppRoute.driverTrip.name,
              top.name,
            },
          ),
          isNull,
          reason: top.name,
        );
      }
    });

    test('without the inbox: Home, unless the driver is busy', () {
      expect(
        driverAt(
          AppRoute.driverHome.name,
          null,
          notificationsOn: false,
        )!.routeName,
        AppRoute.driverHome.name,
      );
      expect(
        driverAt(AppRoute.driverTrip.name, null, notificationsOn: false),
        isNull,
      );
    });

    test('a passenger is never held back by a driver screen', () {
      expect(
        pushDestination(
          null,
          driver: false,
          notificationsOn: true,
          openRoutes: {AppRoute.driverTrip.name},
        )!.routeName,
        AppRoute.notifications.name,
      );
      expect(
        pushDestination(null, driver: false, notificationsOn: false),
        isNull,
      );
    });
  });
}
