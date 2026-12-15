// Crash reports carry nothing personal (lib/app/crash_reporting.dart).

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/crash_reporting.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

void main() {
  group('configureCrashReporting', () {
    test('turns off everything that could identify someone', () {
      final options = SentryFlutterOptions();

      configureCrashReporting(
        options,
        dsn: 'https://key@example.ingest.sentry.io/1',
        environment: 'staging',
      );

      expect(options.dsn, 'https://key@example.ingest.sentry.io/1');
      expect(options.environment, 'staging');
      expect(options.sendDefaultPii, isFalse);
      expect(options.enableAutoSessionTracking, isFalse);
      expect(options.attachScreenshot, isFalse);
      expect(options.attachViewHierarchy, isFalse);
      expect(options.enableUserInteractionBreadcrumbs, isFalse);
      expect(options.enableUserInteractionTracing, isFalse);
      expect(options.enableAutoPerformanceTracing, isFalse);
      expect(options.captureFailedRequests, isFalse);
      expect(options.enablePrintBreadcrumbs, isFalse);
      // Native crashes would skip scrubEvent.
      expect(options.enableNativeCrashHandling, isFalse);
      expect(options.anrEnabled, isFalse);
      expect(options.enableAppHangTracking, isFalse);
      expect(options.enableWatchdogTerminationTracking, isFalse);
      expect(options.replay.sessionSampleRate, 0);
      expect(options.replay.onErrorSampleRate, 0);
      expect(options.beforeSend, isNotNull);
      expect(options.beforeBreadcrumb, isNotNull);
    });
  });

  group('scrubEvent', () {
    SentryEvent event() => SentryEvent(
      user: SentryUser(id: 'u-1', email: 'ama@example.com'),
      request: SentryRequest(url: 'https://api.example.com/me?token=abc'),
      serverName: "Ama's phone",
      exceptions: [
        SentryException(
          type: 'StateError',
          value:
              'No booking for 0241234567 (ama@example.com) at 5.6037, -0.1870',
        ),
      ],
      message: SentryMessage('Sent to +233241234567'),
      breadcrumbs: [
        Breadcrumb(
          category: 'navigation',
          message: 'Opened by ama@example.com',
        ),
        Breadcrumb.http(
          url: Uri.parse('https://api.example.com/me'),
          method: 'GET',
        ),
        Breadcrumb(category: 'ui.click', message: 'Pay'),
      ],
      tags: {'note': 'from 0241234567'},
      contexts:
          Contexts(
              // What the native scope adds: a name and per-install IDs.
              device: SentryDevice.fromJson({
                'name': "Ama's Galaxy A16",
                'id': 'install-1234',
                'device_unique_identifier': 'install-5678',
                'boot_time': '2026-12-15T06:12:09.123Z',
                'model': 'SM-A165F',
              }),
              app: SentryApp(deviceAppHash: 'hash-1234', name: 'TroSky'),
            )
            ..['flutter_error_details'] = {
              'information': 'The widget showing "Ama Mensah, seat 4" failed',
            },
    );

    test('removes who the user is and their device name', () {
      final scrubbed = scrubEvent(event(), Hint())!;

      expect(scrubbed.user, isNull);
      expect(scrubbed.request, isNull);
      expect(scrubbed.serverName, isNull);
      expect(scrubbed.contexts.device?.name, isNull);
    });

    test('drops the IDs that would link one phone\'s crashes', () {
      final scrubbed = scrubEvent(event(), Hint())!;
      final device = scrubbed.contexts.device!.toJson();

      expect(device.containsKey('id'), isFalse);
      expect(device.containsKey('device_unique_identifier'), isFalse);
      expect(device.containsKey('boot_time'), isFalse);
      expect(device['model'], 'SM-A165F');
      expect(scrubbed.contexts.app!.deviceAppHash, isNull);
      expect(scrubbed.contexts.app!.name, 'TroSky');
    });

    test('redacts tags and plugin error data, and drops attachments', () {
      final hint = Hint()
        ..attachments.add(SentryAttachment.fromIntList([1], 'screen.png'))
        ..screenshot = SentryAttachment.fromIntList([1], 'shot.png')
        ..viewHierarchy = SentryAttachment.fromIntList([1], 'tree.json');
      final withPlugin = event()
        ..exceptions!.single.mechanism = (Mechanism(type: 'flutter')
          ..data = {
            'message': 'tel:0241234567',
            'nested': {
              'to': ['ama@example.com'],
            },
          });

      final scrubbed = scrubEvent(withPlugin, hint)!;
      final data = scrubbed.exceptions!.single.mechanism!.data;

      expect(scrubbed.tags!['note'], isNot(contains('0241234567')));
      expect(data['message'], isNot(contains('0241234567')));
      expect('${data['nested']}', isNot(contains('ama@example.com')));
      expect(hint.attachments, isEmpty);
      expect(hint.screenshot, isNull);
      expect(hint.viewHierarchy, isNull);
    });

    test("drops Flutter's description of the widget that failed", () {
      final scrubbed = scrubEvent(event(), Hint())!;

      expect(scrubbed.contexts.containsKey('flutter_error_details'), isFalse);
    });

    test('blanks phone numbers, emails and coordinates in the error', () {
      final scrubbed = scrubEvent(event(), Hint())!;
      final value = scrubbed.exceptions!.single.value!;

      expect(value, isNot(contains('0241234567')));
      expect(value, isNot(contains('ama@example.com')));
      expect(value, isNot(contains('5.6037')));
      expect(value, startsWith('No booking for'));
      expect(scrubbed.exceptions!.single.type, 'StateError');
      expect(scrubbed.message!.formatted, isNot(contains('241234567')));
    });

    test('keeps only redacted, non-network breadcrumbs', () {
      final crumbs = scrubEvent(event(), Hint())!.breadcrumbs!;

      expect(crumbs, hasLength(1));
      expect(crumbs.single.category, 'navigation');
      expect(crumbs.single.message, isNot(contains('ama@example.com')));
    });
  });

  group('redactCrashText', () {
    test('blanks URL query strings', () {
      final text = redactCrashText(
        'GET https://api.example.com/stops/nearby?latitude=5.6037&'
        'longitude=-0.1870 failed',
      );

      expect(
        text,
        'GET https://api.example.com/stops/nearby?<query-redacted> '
        'failed',
      );
    });

    test('blanks sensitive values in a path without a host', () {
      final text = redactCrashText(
        '/stops/nearby?latitude=5.6037&longitude=-0.1870&code=ABC123',
      );

      expect(text, isNot(contains('5.6037')));
      expect(text, isNot(contains('-0.1870')));
      expect(text, isNot(contains('ABC123')));
    });

    test('blanks values written as a Dart map or JSON', () {
      final text = redactCrashText(
        '{latitude: 5.6037, longitude: -0.1870} {"phone": "024 123 4567", '
        '"token": "abc.def", "otp": 123456}',
      );

      for (final secret in [
        '5.6037',
        '-0.1870',
        '024 123 4567',
        '123 4567',
        'abc.def',
        '123456',
      ]) {
        expect(text, isNot(contains(secret)));
      }
      expect(text, contains('latitude: <redacted>'));
    });

    test("blanks secrets in a data class's toString()", () {
      final text = redactCrashText(
        'ResetPasswordRequest(phone: 0241234567, code: 482913, '
        'newPassword: hunter2-Secret) '
        'RefreshRequest(refreshToken: k3Y_abc-DEF) pushToken: fcm:xyz',
      );

      for (final secret in [
        '0241234567',
        '482913',
        'hunter2-Secret',
        'k3Y_abc-DEF',
        'fcm:xyz',
      ]) {
        expect(text, isNot(contains(secret)));
      }
      expect(text, contains('newPassword: <redacted>'));
      expect(text, contains('code: <redacted>'));
    });

    test('keeps status codes readable', () {
      expect(
        redactCrashText('status code: 404, statusCode=500'),
        'status code: 404, statusCode=500',
      );
    });

    test('blanks phone numbers written with spaces or dashes', () {
      for (final phone in [
        '024 123 4567',
        '024-123-4567',
        '+233 24 123 4567',
        '233 24 123 4567',
      ]) {
        expect(redactCrashText('call $phone now'), 'call <phone-redacted> now');
      }
    });

    test('leaves ordinary text alone', () {
      expect(redactCrashText('Seat 4 on trip 12'), 'Seat 4 on trip 12');
    });
  });

  group('scrubBreadcrumb', () {
    test('redacts text in its data, also inside maps and lists', () {
      final crumb = scrubBreadcrumb(
        Breadcrumb(
          category: 'app',
          data: {
            'note': 'call 0241234567',
            'n': 3,
            'args': {
              'emails': ['ama@example.com'],
            },
          },
        ),
        Hint(),
      )!;

      expect(crumb.data!['note'], isNot(contains('0241234567')));
      expect(crumb.data!['n'], 3);
      expect('${crumb.data!['args']}', isNot(contains('ama@example.com')));
    });

    test('drops HTTP and tap breadcrumbs', () {
      expect(scrubBreadcrumb(Breadcrumb(type: 'http'), Hint()), isNull);
      expect(scrubBreadcrumb(Breadcrumb(category: 'ui.tap'), Hint()), isNull);
      expect(scrubBreadcrumb(null, Hint()), isNull);
    });
  });

  test('without a DSN the app runs and nothing is sent', () async {
    var ran = false;

    await runWithCrashReporting(dsn: '', appRunner: () => ran = true);

    expect(ran, isTrue);
    expect(Sentry.isEnabled, isFalse);
  });
}
