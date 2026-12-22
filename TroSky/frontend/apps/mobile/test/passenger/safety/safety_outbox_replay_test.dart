// The safety outbox replays what an app kill or a lost connection left
// behind (audit P0, 20 Dec 2026): it used to keep entries forever and
// never send them.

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
      status: 'open',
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
