// The safety outbox replays what an app kill or a lost connection left
// behind (audit P0, 20 Dec 2026): it used to keep entries forever and
// never send them.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import '../trips/_fake_secure_storage.dart';

final _now = DateTime.utc(2026, 12, 21, 9);

class _Safety implements SafetyRepository {
  final sent = <String>[];
  AppFailure? failure;

  /// Runs during each send, before it answers (e.g. a sign-out).
  Future<void> Function()? whileSending;

  Future<Result<T>> _answer<T>(String what, T value) async {
    sent.add(what);
    await whileSending?.call();
    final f = failure;
    return f == null ? Ok(value) : Err(f);
  }

  SosAlertResponse get _alert => SosAlertResponse(
    id: 's',
    triggeredBy: 'u',
    status: SosAlertStatus.active,
    createdAt: _now,
  );

  @override
  Future<Result<SosAlertResponse>> triggerTripSos(
    String tripId,
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async => _answer('sos-trip:$tripId:$idempotencyKey', _alert);

  @override
  Future<Result<SosAlertResponse>> triggerSos(
    TriggerSosRequest request, {
    required String idempotencyKey,
  }) async => _answer('sos:$idempotencyKey', _alert);

  @override
  Future<Result<SosAlertResponse>> markSosSafe(String alertId) async =>
      _answer('safe:$alertId', _alert);

  @override
  Future<Result<IncidentResponse>> reportIncident(
    String tripId,
    ReportIncidentRequest request, {
    required String idempotencyKey,
  }) async => _answer(
    'incident:$tripId',
    IncidentResponse(
      id: 'i',
      tripId: tripId,
      reportedBy: 'u',
      incidentType: request.incidentType,
      severity: IncidentSeverity.medium,
      description: request.description,
      status: IncidentStatus.reported,
      createdAt: _now,
    ),
  );

  /// What the photo upload answers; the reports themselves go through.
  AppFailure? photoFailure;

  @override
  Future<Result<IncidentResponse>> uploadIncidentPhoto(
    String incidentId, {
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    sent.add('photo:$incidentId:$filename:${bytes.length}');
    if (photoFailure case final failure?) return Err(failure);
    return Ok(
      IncidentResponse(
        id: incidentId,
        tripId: 't',
        reportedBy: 'u',
        incidentType: IncidentType.accident,
        severity: IncidentSeverity.medium,
        description: 'Filed earlier.',
        status: IncidentStatus.reported,
        createdAt: _now,
      ),
    );
  }

  @override
  Future<Result<ComplaintResponse>> fileComplaint(
    FileComplaintRequest request,
  ) async => _answer(
    'complaint:${request.category.name}:${request.subject}',
    ComplaintResponse(
      id: 'c',
      category: request.category,
      status: ComplaintStatus.open,
      createdAt: _now,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Directory dir;
  late SafetyOutbox outbox;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('trosky_outbox_replay_');
    Hive.init(dir.path);
    outbox = SafetyOutbox(secureStorage: FakeSecureStorage());
  });

  tearDown(() async {
    await Hive.close();
    try {
      await dir.delete(recursive: true);
    } on Object {
      // Windows may hold the temp folder briefly.
    }
  });

  /// Queued by an earlier run (killed mid-send): nothing is sending it now.
  Future<void> queued(SafetyOutboxEntry entry) async {
    await outbox.enqueue(entry);
    outbox.release(entry.id);
  }

  SafetyOutboxEntry sos(String id, {Duration age = Duration.zero}) =>
      SafetyOutboxEntry(
        id: id,
        kind: SafetyOutboxKind.sosOffTrip,
        payload: const {'latitude': 5.6, 'longitude': -0.2},
        enqueuedAt: _now.subtract(age),
      );

  ReportIncidentRequest report() => const ReportIncidentRequest(
    incidentType: IncidentType.delay,
    description: 'Waited forty minutes at Madina.',
  );

  test('a queued SOS is sent with its key, then leaves the outbox', () async {
    await queued(sos('key-1', age: const Duration(minutes: 2)));
    final safety = _Safety();
    await outbox.replay(safety, now: _now);
    expect(safety.sent, ['sos:key-1']);
    expect(await outbox.pending(), isEmpty);
  });

  SafetyOutboxEntry safe({Duration age = Duration.zero}) => SafetyOutboxEntry(
    id: 'safe-a1',
    kind: SafetyOutboxKind.sosSafe,
    payload: const {'alert_id': 'a1'},
    enqueuedAt: _now.subtract(age),
  );

  test(
    '"I\'m safe now" is sent even hours later, and kept while offline',
    () async {
      await queued(safe(age: const Duration(hours: 5)));
      final safety = _Safety()..failure = const NetworkFailure();
      await outbox.replay(safety, now: _now);
      expect(await outbox.pending(), hasLength(1));
      safety.failure = null;
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['safe:a1', 'safe:a1']);
      expect(await outbox.pending(), isEmpty);
    },
  );

  test('a delivered SOS is announced with the server\'s answer', () async {
    final delivered = <({String id, Object value})>[];
    final sub = outbox.delivered.listen(delivered.add);
    addTearDown(sub.cancel);
    await queued(sos('key-1'));
    await outbox.replay(_Safety(), now: _now);
    expect(delivered.single.id, 'key-1');
    expect(delivered.single.value, isA<SosAlertResponse>());
  });

  test('Retry during a replay of the same SOS takes its answer instead of '
      'sending a second alert', () async {
    await queued(sos('key-1'));
    Future<Result<Object>>? joined;
    final safety = _Safety();
    safety.whileSending = () async {
      await null;
      joined = outbox.claim('key-1');
    };
    await outbox.replay(safety, now: _now);
    expect((await joined!).valueOrNull, isA<SosAlertResponse>());
    expect(safety.sent, hasLength(1));
  });

  test('an SOS older than 10 minutes is dropped, not sent', () async {
    await queued(sos('old', age: const Duration(minutes: 11)));
    final safety = _Safety();
    await outbox.replay(safety, now: _now);
    expect(safety.sent, isEmpty);
    expect(await outbox.pending(), isEmpty);
  });

  test('no connection: it stays for next time', () async {
    await queued(sos('key-1'));
    final safety = _Safety()..failure = const NetworkFailure();
    await outbox.replay(safety, now: _now);
    expect(safety.sent, hasLength(1));
    expect((await outbox.pending()).map((e) => e.id), ['key-1']);
  });

  test('refused for good (trip over): dropped, not retried forever', () async {
    await queued(
      SafetyOutboxEntry(
        id: 'r1',
        kind: SafetyOutboxKind.incident,
        tripId: 'trip-9',
        payload: report().toJson(),
        enqueuedAt: _now,
      ),
    );
    final safety = _Safety()
      ..failure = const ConflictFailure(
        code: 'TRIP_NOT_ACTIVE',
        message: 'Trip is over.',
      );
    await outbox.replay(safety, now: _now);
    expect(safety.sent, ['incident:trip-9']);
    expect(await outbox.pending(), isEmpty);
  });

  group('a report with a photo (decision 66)', () {
    Future<void> queuedWithPhoto() => queued(
      SafetyOutboxEntry(
        id: 'r1',
        kind: SafetyOutboxKind.incident,
        tripId: 'trip-9',
        payload: report().toJson(),
        enqueuedAt: _now,
        photo: UploadPhoto(
          bytes: Uint8List.fromList([1, 2, 3]),
          filename: 'incident.jpg',
          contentType: 'image/jpeg',
        ),
      ),
    );

    test('files the report, then sends its photo', () async {
      await queuedWithPhoto();
      final safety = _Safety();
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['incident:trip-9', 'photo:i:incident.jpg:3']);
      expect(await outbox.pending(), isEmpty);
    });

    test('no connection for the photo: only the photo is kept, so the report '
        "isn't filed twice", () async {
      await queuedWithPhoto();
      final safety = _Safety()..photoFailure = const NetworkFailure();
      await outbox.replay(safety, now: _now);
      expect((await outbox.pending()).map((e) => e.kind), [
        SafetyOutboxKind.incidentPhoto,
      ]);

      safety
        ..sent.clear()
        ..photoFailure = null;
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['photo:i:incident.jpg:3']);
      expect(await outbox.pending(), isEmpty);
    });

    test('a refused photo is dropped, the report stays filed', () async {
      await queuedWithPhoto();
      final safety = _Safety()
        ..photoFailure = const ValidationFailure(
          code: 'FILE_VALIDATION_ERROR',
          message: 'Too big.',
        );
      await outbox.replay(safety, now: _now);
      expect(await outbox.pending(), isEmpty);
    });
  });

  test(
    "an old Profile report queued without a trip goes to complaints",
    () async {
      await queued(
        SafetyOutboxEntry(
          id: 'r2',
          kind: SafetyOutboxKind.incident,
          tripId: '',
          payload: report().toJson(),
          enqueuedAt: _now,
        ),
      );
      final safety = _Safety();
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['complaint:other:Delay']);
    },
  );

  test('two replays at once send each entry once', () async {
    await queued(sos('key-1'));
    final safety = _Safety();
    await Future.wait([
      outbox.replay(safety, now: _now),
      outbox.replay(safety, now: _now),
    ]);
    expect(safety.sent, ['sos:key-1']);
  });

  group('SOS and reports (decision 66 review)', () {
    SafetyOutboxEntry incident(String id, {bool photo = false}) =>
        SafetyOutboxEntry(
          id: id,
          kind: photo
              ? SafetyOutboxKind.incidentPhoto
              : SafetyOutboxKind.incident,
          tripId: 'trip-$id',
          payload: photo ? {'incident_id': id} : report().toJson(),
          enqueuedAt: _now.subtract(const Duration(minutes: 5)),
          photo: photo
              ? UploadPhoto(
                  bytes: Uint8List.fromList([1]),
                  filename: 'p.jpg',
                  contentType: 'image/jpeg',
                )
              : null,
        );

    test("an SOS doesn't wait behind an older report", () async {
      await queued(incident('r'));
      await queued(sos('key-1'));
      final safety = _Safety();
      final stuck = Completer<void>();
      safety.whileSending = () async {
        if (safety.sent.last.startsWith('incident')) await stuck.future;
      };
      final replay = outbox.replay(safety, now: _now);
      while ((await outbox.pending()).any((e) => e.id == 'key-1')) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      expect(safety.sent, contains('sos:key-1'));
      stuck.complete();
      await replay;
    });

    test('photos go after reports, however old', () async {
      await queued(incident('p', photo: true));
      await queued(incident('r'));
      final safety = _Safety();
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['incident:trip-r', 'photo:p:p.jpg:1']);
    });

    test('an SOS sent from the screen while a replay runs is not sent again '
        'from the list the replay read', () async {
      await queued(sos('key-1', age: const Duration(minutes: 2)));
      await queued(sos('key-2'));
      final safety = _Safety();
      safety.whileSending = () async {
        safety.whileSending = null;
        // The screen's Retry of key-2, start to finish.
        await outbox.enqueue(sos('key-2'));
        await outbox.ack('key-2');
      };
      await outbox.replay(safety, now: _now);
      expect(safety.sent, ['sos:key-1']);
    });

    test('a replay says what it is sending and what got through', () async {
      await queued(sos('key-1'));
      final safety = _Safety();
      Object? under;
      safety.whileSending = () async {
        await null;
        under = outbox.sending('key-1');
      };
      final delivered = <Object>[];
      final sub = outbox.delivered.listen(delivered.add);
      await outbox.replay(safety, now: _now);
      expect(under, isNotNull);
      expect(outbox.sending('key-1'), isNull);
      expect(delivered, hasLength(1));
      await sub.cancel();
    });

    test('a failing report is tried less often by the timer; opening the app '
        'tries at once', () async {
      await queued(incident('r'));
      final safety = _Safety()..failure = const NetworkFailure();
      Future<int> at(int seconds, {bool timed = true}) async {
        safety.sent.clear();
        await outbox.replay(
          safety,
          now: _now.add(Duration(seconds: seconds)),
          timed: timed,
        );
        return safety.sent.length;
      }

      expect(await at(0), 1);
      expect(await at(20), 0);
      expect(await at(30), 1);
      expect(await at(60), 0);
      expect(await at(61, timed: false), 1);
    });

    test('an SOS is tried every time', () async {
      await queued(sos('key-1'));
      final safety = _Safety()..failure = const NetworkFailure();
      for (var i = 0; i < 3; i++) {
        await outbox.replay(safety, now: _now, timed: true);
      }
      expect(safety.sent, hasLength(3));
    });

    test("the server's Retry-After holds even when the app opens", () async {
      await queued(incident('r'));
      final safety = _Safety()
        ..failure = const RateLimitedFailure(
          code: 'RATE_LIMITED',
          message: '',
          retryAfter: Duration(minutes: 3),
        );
      await outbox.replay(safety, now: _now);
      await outbox.replay(safety, now: _now.add(const Duration(minutes: 2)));
      expect(safety.sent, hasLength(1));
      await outbox.replay(safety, now: _now.add(const Duration(minutes: 3)));
      expect(safety.sent, hasLength(2));
    });

    test("one person's entries are never sent as the next person's", () async {
      String? account = 'ama';
      final owned = SafetyOutbox(
        secureStorage: FakeSecureStorage(),
        account: () => account,
      );
      await owned.enqueue(sos('key-1'));
      owned.release('key-1');
      final safety = _Safety();
      // The session was over when the app started: nobody is signed in.
      account = null;
      await owned.replay(safety, now: _now);
      expect(await owned.pending(), hasLength(1));
      account = 'kofi';
      await owned.replay(safety, now: _now);
      expect(safety.sent, isEmpty);
      expect(await owned.pending(), isEmpty);
    });
  });

  test('sign-out empties it', () async {
    await queued(sos('key-1'));
    await outbox.clear();
    expect(await outbox.pending(), isEmpty);
  });

  test('a replay skips what a screen is still sending', () async {
    await outbox.enqueue(sos('key-1'));
    final safety = _Safety();
    await outbox.replay(safety, now: _now);
    expect(safety.sent, isEmpty);
    // The screen's send failed: from now on the replay sends it.
    outbox.release('key-1');
    await outbox.replay(safety, now: _now);
    expect(safety.sent, ['sos:key-1']);
  });

  test('a sign-out during a replay stops it before the next send', () async {
    await queued(sos('key-1', age: const Duration(minutes: 2)));
    await queued(sos('key-2', age: const Duration(minutes: 1)));
    final safety = _Safety();
    safety.whileSending = () async {
      safety.whileSending = null;
      await outbox.clear();
    };
    await outbox.replay(safety, now: _now);
    expect(safety.sent, ['sos:key-1']);
    expect(await outbox.pending(), isEmpty);
  });
}
