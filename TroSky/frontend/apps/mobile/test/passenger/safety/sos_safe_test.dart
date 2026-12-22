// "I'm safe now" (decision 63): staff keep seeing an open alert until
// POST /sos/{id}/resolved answers, so the screen says "safe" only then.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/telemetry.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/safety/application/safety_providers.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';
import 'package:mobile/passenger/safety/domain/safety_args.dart';
import 'package:mobile/passenger/safety/presentation/emergency_numbers.dart';
import 'package:mobile/passenger/safety/presentation/sos_screen.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

class _Safety implements SafetyRepository {
  AppFailure? sosFailure;
  AppFailure? safeFailure;

  /// Holds the answer to "I'm safe now" until completed.
  Completer<void>? gate;
  int sosCalls = 0;
  final sent = <TriggerSosRequest>[];
  final safe = <String>[];

  SosAlertResponse _alert(SosAlertStatus status) => SosAlertResponse(
    id: 'alert-1',
    triggeredBy: 'u1',
    status: status,
    createdAt: DateTime.utc(2026, 12, 22),
  );

  @override
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async {
    sosCalls++;
    sent.add(request);
    if (sosFailure case final failure?) return Err(failure);
    return Ok(_alert(SosAlertStatus.active));
  }

  @override
  Future<Result<SosAlertResponse>> triggerTripSos(
    String tripId,
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) => triggerSos(request, idempotencyKey: idempotencyKey);

  @override
  Future<Result<SosAlertResponse>> markSosSafe(String alertId) async {
    safe.add(alertId);
    await gate?.future;
    if (safeFailure case final failure?) return Err(failure);
    return Ok(_alert(SosAlertStatus.resolved));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The real outbox's replay over a map instead of the phone's storage.
class _MemoryOutbox extends SafetyOutbox {
  final entries = <String, SafetyOutboxEntry>{};

  /// Holds [enqueue], like slow storage, until completed.
  Completer<void>? slow;

  /// The phone's storage doesn't work.
  bool broken = false;

  @override
  Future<void> enqueue(SafetyOutboxEntry entry) async {
    await slow?.future;
    if (broken) return;
    entries[entry.id] = entry;
  }

  @override
  Future<void> ack(String id) async {
    release(id);
    entries.remove(id);
  }

  @override
  Future<List<SafetyOutboxEntry>> pending({
    bool? sos,
    bool Function(String id)? skip,
  }) async => [
    for (final entry in entries.values)
      if (sos == null || entry.kind.name.startsWith('sos') == sos) entry,
  ];
}

class _Tel implements TelemetryService {
  final events = <String>[];
  @override
  void emit(TelemetryEvent event) => events.add(event.name);
}

void main() {
  late _Safety safety;
  late _MemoryOutbox outbox;
  late _Tel telemetry;
  late List<String> opened;

  setUp(() {
    safety = _Safety();
    outbox = _MemoryOutbox();
    telemetry = _Tel();
    opened = [];
  });

  /// Opens SOS from a page under it, and holds the button.
  Future<void> send(
    WidgetTester tester, {
    SosArgs args = const SosArgs(),
    Size size = const Size(390, 844),
    double textScale = 1,
    SosCoordsProbe? coords,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          safetyRepositoryProvider.overrideWithValue(safety),
          telemetryProvider.overrideWithValue(telemetry),
          safetyOutboxProvider.overrideWithValue(outbox),
          openPhoneAppProvider.overrideWithValue(
            (uri) async => opened.add('$uri'),
          ),
        ],
        child: MaterialApp(
          theme: TroskyTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SosScreen(
                      args: args,
                      coordsProbe: coords ?? () async => (5.6, -0.2),
                    ),
                  ),
                ),
                child: const Text('Under it'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Under it'));
    await tester.pumpAndSettle();
    final hold = await tester.startGesture(tester.getCenter(find.text('SOS')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3, milliseconds: 100));
    await hold.up();
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  Future<void> tapSafe(WidgetTester tester) async {
    await tester.tap(find.text("I'm safe now"));
    await tester.pumpAndSettle();
  }

  for (final driver in [false, true]) {
    testWidgets('staff are told, and only then does it say so '
        '(${driver ? 'driver' : 'passenger'})', (tester) async {
      await send(
        tester,
        args: SosArgs(tripId: 't1', driver: driver),
      );
      safety.gate = Completer<void>();
      await tester.tap(find.text("I'm safe now"));
      await tester.pump();
      expect(safety.safe, ['alert-1']);
      expect(find.text('Telling our team…'), findsOneWidget);
      expect(find.text("You're marked as safe"), findsNothing);
      // Queued before the send, in case the app is killed meanwhile.
      expect(outbox.entries.values.single.kind, SafetyOutboxKind.sosSafe);
      await tester.tap(find.text('Telling our team…'));

      safety.gate!.complete();
      await tester.pumpAndSettle();
      expect(safety.safe, hasLength(1));
      expect(find.text("You're marked as safe"), findsOneWidget);
      expect(outbox.entries, isEmpty);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('Under it'), findsOneWidget);
    });
  }

  testWidgets('offline: says the alert is still open, keeps trying, and '
      'says when staff know', (tester) async {
    await send(tester);
    safety.safeFailure = const NetworkFailure();
    await tapSafe(tester);
    expect(find.textContaining('your alert is still open'), findsOneWidget);
    expect(find.text("You're marked as safe"), findsNothing);
    expect(telemetry.events, contains('sos_safe_failed'));

    await tester.pump(sosRetryEvery);
    await tester.pumpAndSettle();
    expect(safety.safe, hasLength(2));
    expect(find.textContaining('your alert is still open'), findsOneWidget);

    safety.safeFailure = null;
    await tester.pump(sosRetryEvery);
    await tester.pumpAndSettle();
    expect(find.text("You're marked as safe"), findsOneWidget);
    expect(outbox.entries, isEmpty);
    // Nothing is waiting: the retries stop.
    await tester.pump(sosRetryEvery * 3);
    expect(safety.safe, hasLength(3));
  });

  testWidgets('offline, then the screen is closed: still sent later', (
    tester,
  ) async {
    await send(tester);
    safety.safeFailure = const TimeoutFailure();
    await tapSafe(tester);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Under it'), findsOneWidget);
    safety.safeFailure = null;
    await tester.pump(sosRetryEvery);
    await tester.pumpAndSettle();
    expect(safety.safe, ['alert-1', 'alert-1']);
    expect(outbox.entries, isEmpty);
  });

  testWidgets('the server refuses: said, not queued, can be tried again', (
    tester,
  ) async {
    await send(tester);
    safety.safeFailure = const NotFoundFailure(
      code: 'NOT_FOUND',
      message: 'SOS alert not found.',
    );
    await tapSafe(tester);
    expect(find.textContaining("couldn't close your alert"), findsOneWidget);
    expect(outbox.entries, isEmpty);
    safety.safeFailure = null;
    await tester.tap(find.text('Tell them again'));
    await tester.pumpAndSettle();
    expect(find.text("You're marked as safe"), findsOneWidget);
  });

  testWidgets('an SOS that failed and went out later can be marked safe', (
    tester,
  ) async {
    safety.sosFailure = const NetworkFailure();
    await send(tester);
    expect(find.textContaining("We'll keep trying"), findsOneWidget);
    safety.sosFailure = null;
    await tester.pump(sosRetryEvery);
    await tester.pumpAndSettle();
    expect(find.text('Help is on the way'), findsOneWidget);
    expect(safety.sosCalls, 2);
    await tapSafe(tester);
    expect(safety.safe, ['alert-1']);
  });

  testWidgets('leaving while the position is read: the alert still goes out', (
    tester,
  ) async {
    final position = Completer<(double?, double?)>();
    await send(tester, coords: () => position.future, settle: false);
    expect(safety.sosCalls, 0);
    // Already on the phone, in case the app is killed now.
    expect(outbox.entries.values.single.kind, SafetyOutboxKind.sosOffTrip);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Under it'), findsOneWidget);
    position.complete((5.6, -0.2));
    await tester.pumpAndSettle();
    expect(safety.sent.single.latitude, 5.6);
    expect(outbox.entries, isEmpty);
  });

  testWidgets('leaving while the alert is being kept: it still goes out', (
    tester,
  ) async {
    outbox.slow = Completer<void>();
    await send(tester, settle: false);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    outbox.slow!.complete();
    await tester.pumpAndSettle();
    expect(safety.sosCalls, 1);
    expect(outbox.entries, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing kept on the phone: no retries are promised', (
    tester,
  ) async {
    outbox.broken = true;
    safety.sosFailure = const NetworkFailure();
    await send(tester);
    expect(find.textContaining("We'll keep trying"), findsNothing);
    expect(find.text('Send a text instead'), findsOneWidget);
    safety
      ..sosFailure = null
      ..safeFailure = const NetworkFailure();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    await tapSafe(tester);
    expect(find.textContaining("We'll keep trying"), findsNothing);
    expect(find.textContaining("couldn't close your alert"), findsOneWidget);
  });

  testWidgets('after 10 minutes it stops saying it keeps trying', (
    tester,
  ) async {
    safety.sosFailure = const NetworkFailure();
    await send(tester);
    expect(find.textContaining("We'll keep trying"), findsOneWidget);
    await outbox.replay(
      safety,
      now: DateTime.now().toUtc().add(const Duration(minutes: 11)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("We'll keep trying"), findsNothing);
    expect(find.text('Retry'), findsOneWidget);
    expect(safety.sosCalls, 1);
  });

  testWidgets('a text with an older position says when it was', (tester) async {
    var probes = 0;
    safety.sosFailure = const NetworkFailure();
    await send(
      tester,
      coords: () async => probes++ == 0 ? (5.6, -0.2) : (null, null),
    );
    await tester.tap(find.text('Send a text instead'));
    await tester.pumpAndSettle();
    final body = Uri.decodeComponent(Uri.parse(opened.single).query);
    expect(body, matches(RegExp(r'I was here at \d\d:\d\d: https://')));
    expect(body, isNot(contains('I am here')));
  });

  testWidgets('a text reads the position again', (tester) async {
    var probes = 0;
    safety.sosFailure = const NetworkFailure();
    await send(
      tester,
      coords: () async => probes++ == 0 ? (5.6, -0.2) : (5.7, -0.1),
    );
    await tester.tap(find.text('Send a text instead'));
    await tester.pumpAndSettle();
    expect(Uri.decodeComponent(opened.single), contains('I am here'));
    expect(Uri.decodeComponent(opened.single), contains('q=5.7,-0.1'));
  });

  testWidgets('Retry keeps the position of the first try', (tester) async {
    var probes = 0;
    safety.sosFailure = const NetworkFailure();
    await send(
      tester,
      coords: () async => probes++ == 0 ? (5.6, -0.2) : (null, null),
    );
    safety.sosFailure = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(safety.sent.map((r) => r.latitude), [5.6, 5.6]);
  });

  testWidgets('360 x 640 at text scale 1.3, offline', (tester) async {
    await send(tester, size: const Size(360, 640), textScale: 1.3);
    safety.safeFailure = const NetworkFailure();
    await tapSafe(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Close'), findsOneWidget);
  });

  testWidgets('the alert fails: call any service, or text the location', (
    tester,
  ) async {
    safety.sosFailure = const NetworkFailure();
    await send(tester, size: const Size(360, 640), textScale: 1.3);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Send a text instead'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send a text instead'));
    await tester.ensureVisible(find.text('193'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('193'));
    await tester.pumpAndSettle();
    expect(opened.last, 'tel:193');
    final text = Uri.parse(opened.first);
    expect(text.scheme, 'sms');
    expect(
      Uri.decodeComponent(text.query),
      'body=I need help. Please call me now. I am here: '
      'https://maps.google.com/?q=5.6,-0.2',
    );
    expect(opened.first, isNot(contains('+')));
  });

  group('goldens at 390 x 844', () {
    Future<void> golden(String name) => expectLater(
      find.byType(SosScreen),
      matchesGoldenFile('goldens/$name.png'),
    );

    testWidgets('failed', (tester) async {
      safety.sosFailure = const NetworkFailure();
      await send(tester);
      await golden('sos_failed_390');
    }, tags: 'golden');

    testWidgets('sent', (tester) async {
      await send(tester);
      await golden('sos_sent_390');
    }, tags: 'golden');

    testWidgets('safe, not told yet', (tester) async {
      await send(tester);
      safety.safeFailure = const NetworkFailure();
      await tapSafe(tester);
      await golden('sos_safe_queued_390');
    }, tags: 'golden');

    testWidgets('safe', (tester) async {
      await send(tester);
      await tapSafe(tester);
      await golden('sos_safe_told_390');
    }, tags: 'golden');
  });
}
