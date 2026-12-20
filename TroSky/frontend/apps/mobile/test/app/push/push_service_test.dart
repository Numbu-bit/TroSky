import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/push/push_messaging.dart';
import 'package:mobile/app/push/push_service.dart';
import 'package:trosky_api/trosky_api.dart';

class _FakeMessaging implements PushMessaging {
  bool allow = true;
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
  Future<bool> requestPermission() async => allow;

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

  test('a refused prompt registers nothing', () async {
    messaging.allow = false;
    await push.signedIn();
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
    messaging.allow = false;
    await push.signedIn();
    await push.signedIn();
    messaging.opened.add('/wallet');
    await pumpEventQueue();
    expect(opened, ['/wallet']);
  });

  test('builds without settings have no push', () {
    expect(PushConfig.fromDefines().enabled, isFalse);
  });
}
