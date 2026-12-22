// Encrypted Hive outbox for SOS alerts and incident reports.
//
// SOS CORRECTNESS: a user who taps "Hold to send SOS" and loses network
// mid-request (or has the app killed by LOW_MEMORY) must not lose the
// alert. On submit, the intended request is persisted first; the live
// repository call fires after, and on success the entry is cleared. On
// failure or app restart the outbox replays every unsent entry.
//
// Storage key: `safety_outbox_v1` Hive box, AES-encrypted with a key
// stored under `trosky.safety_outbox.hive_key` in flutter_secure_storage.
// Eviction: entries are cleared on successful send; stale entries older
// than 7 days are dropped on next open (SOS loses actionability after
// that long).
//
// Never log request bodies: SOS coords and Report descriptions are
// sensitive. Only ids and timestamps go to breadcrumbs.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/encrypted_box.dart';

/// Which kind of safety action is queued. `incident` also carries
/// `tripId` for the URL; `complaint` is a report away from a trip
/// (`POST /complaints`); `incidentPhoto` is the photo of an incident
/// already filed (`POST /incidents/{id}/photo`); `sosSafe` is "I'm safe
/// now" for an alert that was sent (`POST /sos/{id}/resolved`).
enum SafetyOutboxKind {
  sosTrip,
  sosOffTrip,
  incident,
  complaint,
  incidentPhoto,
  sosSafe,
}

/// One queued request. Opaque to the outbox; the sender rebuilds the
/// right DTO from [payload].
class SafetyOutboxEntry {
  SafetyOutboxEntry({
    required this.id,
    required this.kind,
    required this.payload,
    required this.enqueuedAt,
    this.tripId,
    this.photo,
    this.owner,
  });

  final String id;
  final SafetyOutboxKind kind;
  final String? tripId;
  final Map<String, dynamic> payload;
  final DateTime enqueuedAt;

  /// A photo to attach once the incident is filed.
  final UploadPhoto? photo;

  /// The account that made it; written by [SafetyOutbox.enqueue].
  final String? owner;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'trip_id': tripId,
    'payload': payload,
    'enqueued_at': enqueuedAt.toUtc().toIso8601String(),
    if (photo case final photo?)
      'photo': {
        'bytes': base64Encode(photo.bytes),
        'filename': photo.filename,
        'content_type': photo.contentType,
      },
  };

  factory SafetyOutboxEntry.fromJson(Map<String, dynamic> j) =>
      SafetyOutboxEntry(
        id: j['id'] as String,
        kind: SafetyOutboxKind.values.firstWhere(
          (k) => k.name == j['kind'],
          orElse: () => SafetyOutboxKind.incident,
        ),
        tripId: j['trip_id'] as String?,
        payload: Map<String, dynamic>.from(j['payload'] as Map),
        enqueuedAt: DateTime.parse(j['enqueued_at'] as String),
        owner: j['owner'] as String?,
        photo: switch (j['photo']) {
          {
            'bytes': final String bytes,
            'filename': final String filename,
            'content_type': final String contentType,
          } =>
            UploadPhoto(
              bytes: base64Decode(bytes),
              filename: filename,
              contentType: contentType,
            ),
          _ => null,
        },
      );
}

class SafetyOutbox {
  SafetyOutbox({
    FlutterSecureStorage secureStorage = troskySecureStorage,
    Random? random,
    this.maxAge = const Duration(days: 7),
    this.storageTimeout = const Duration(seconds: 2),
    this.sosMaxAge = const Duration(minutes: 10),
    this.account,
  }) : _secure = secureStorage,
       _random = random ?? Random.secure();

  static const String boxName = 'safety_outbox_v1';
  static const String secureStorageKey = 'trosky.safety_outbox.hive_key';

  final FlutterSecureStorage _secure;
  final Random _random;
  final Duration maxAge;

  /// An SOS older than this is dropped, not sent: a late alert text to
  /// someone's contacts causes alarm when the moment has passed.
  final Duration sosMaxAge;

  /// Who is signed in, or null. Entries are stored with it, and a replay
  /// sends only that account's: a session found to be over at app start
  /// never leads to one person's SOS going out as the next person's.
  final String? Function()? account;

  Future<void>? _replayingSos;
  Future<void>? _replayingReports;

  /// Bumped by [clear]: a replay that began before a sign-out stops
  /// before its next send instead of finishing the old list.
  int _generation = 0;

  /// Entries a screen is sending right now: [enqueue] adds, [ack] and
  /// [release] remove. A replay skips them, so a resume mid-send can't
  /// send the same SOS or complaint a second time.
  final Set<String> _inFlight = {};

  /// Entries sent or dropped since the app started. A replay works from a
  /// list it read earlier, so it checks here before each send.
  final Set<String> _done = {};

  /// Sends a replay has under way, so a screen's Retry joins one instead of
  /// raising a second alert.
  final Map<String, Future<Result<Object>>> _sending = {};

  /// Entries that failed, and when a replay may try them again.
  final Map<String, ({int tries, DateTime until, DateTime? serverUntil})>
  _rests = {};

  final _delivered = StreamController<({String id, Object value})>.broadcast(
    sync: true,
  );

  /// What a replay got through, for the screen still showing it as failed.
  Stream<({String id, Object value})> get delivered => _delivered.stream;

  final _expired = StreamController<String>.broadcast(sync: true);

  /// The SOS alerts dropped for being older than [sosMaxAge], for a screen
  /// that still says they are being tried.
  Stream<String> get expired => _expired.stream;

  /// Whether [id] waits on the phone. False when storage can't tell, so
  /// nobody is promised a retry that won't come.
  Future<bool> keeps(String id) async {
    try {
      final entries = await pending(sos: true).timeout(storageTimeout);
      return entries.any((entry) => entry.id == id);
    } on Object {
      return false;
    }
  }

  /// The replay's send of [id] under way, if any.
  Future<Result<Object>>? sending(String id) => _sending[id];

  /// The most [enqueue] waits on storage before the SOS is sent anyway.
  final Duration storageTimeout;
  Box<String>? _box;
  Future<Box<String>>? _opening;

  /// Opens the box once: callers that arrive while it opens share that
  /// open (two first opens would each make a key).
  Future<Box<String>> _open() {
    final existing = _box;
    if (existing != null && existing.isOpen) return Future.value(existing);
    return _opening ??= _openBox().whenComplete(() => _opening = null);
  }

  Future<Box<String>> _openBox() async {
    final box = await openEncryptedBox(
      name: boxName,
      keyName: secureStorageKey,
      secure: _secure,
      random: _random,
    );
    _box = box;
    await _evictStale(box);
    return box;
  }

  Future<void> _evictStale(Box<String> box, {DateTime? now}) async {
    final cutoff = (now ?? DateTime.now().toUtc()).subtract(maxAge);
    final drop = <String>[];
    for (final key in box.keys.cast<String>()) {
      final raw = box.get(key);
      if (raw == null) continue;
      try {
        final at = DateTime.parse(
          (jsonDecode(raw) as Map<String, dynamic>)['enqueued_at'] as String,
        );
        if (at.isBefore(cutoff)) drop.add(key);
      } on Object {
        drop.add(key);
      }
    }
    for (final k in drop) {
      await box.delete(k);
    }
  }

  /// Persists the entry so SOS survives an app kill mid-send. A storage
  /// failure, or storage slower than [storageTimeout], never blocks the
  /// send: the live repository call still fires and the UI sees its result.
  Future<void> enqueue(SafetyOutboxEntry entry) async {
    // Read now: whoever is signed in after the wait below didn't make it.
    final owner = account?.call();
    _inFlight.add(entry.id);
    _done.remove(entry.id);
    try {
      await () async {
        final box = await _open();
        await box.put(
          entry.id,
          jsonEncode({...entry.toJson(), 'owner': ?owner}),
        );
      }().timeout(storageTimeout);
    } on Object {
      // Outbox is best-effort; never fail the SOS because persistence did.
    }
  }

  /// Keeps replays off [id] while a screen sends it (again), until [ack] or
  /// [release]. When a replay is sending it at this moment, returns that
  /// send: join it instead of sending a second one.
  Future<Result<Object>>? claim(String id) {
    _inFlight.add(id);
    return sending(id);
  }

  /// Drops a sent entry. Like [enqueue], it waits on storage at most
  /// [storageTimeout]: the SOS screen confirms the alert only after this.
  Future<void> ack(String id) async {
    _done.add(id);
    _inFlight.remove(id);
    _rests.remove(id);
    try {
      await () async {
        final box = await _open();
        final photo = (box.get(id)?.length ?? 0) > _photoSized;
        await box.delete(id);
        // Hive only marks it deleted; a photo's bytes go now.
        if (photo) await box.compact();
      }().timeout(storageTimeout);
    } on Object {
      // Nothing to do — the entry is lost forever but the alert was sent.
    }
  }

  /// A screen's send failed but the entry stays queued: the replay may
  /// send it from now on.
  void release(String id) => _inFlight.remove(id);

  static const int _photoSized = 50 * 1024;

  /// The entries, oldest first: only what belongs to an SOS (the alert, or
  /// "I'm safe now") or only the rest when [sos] is given, without decoding
  /// the others (a photo is a megabyte or so).
  Future<List<SafetyOutboxEntry>> pending({
    bool? sos,
    bool Function(String id)? skip,
  }) async {
    final box = await _open();
    final out = <SafetyOutboxEntry>[];
    for (final key in box.keys.cast<String>().toList()) {
      final raw = box.get(key);
      if (raw == null) continue;
      // Written by jsonEncode, so no quoted text in an entry looks like this.
      if (sos != null && raw.contains('"kind":"sos') != sos) continue;
      if (skip?.call(key) ?? false) continue;
      try {
        out.add(
          SafetyOutboxEntry.fromJson(jsonDecode(raw) as Map<String, dynamic>),
        );
      } on Object {
        await box.delete(key);
      }
    }
    out.sort((a, b) => a.enqueuedAt.compareTo(b.enqueuedAt));
    return out;
  }

  /// Replays every pending entry via [repository]: on app start, when the
  /// connection comes back, and every 30 seconds for a driver ([timed]).
  /// Entries that succeed are acknowledged. A dropped connection, a
  /// timeout, a busy or failing server leave the entry for the next replay;
  /// any other refusal (the trip is over, the request is invalid) drops it,
  /// so it can't retry forever. An SOS older than [sosMaxAge] is dropped
  /// unsent; "I'm safe now" is kept for [maxAge], like a report. Calls that
  /// arrive during a replay share it, so nothing is sent twice.
  ///
  /// SOS alerts have a lane of their own, so none waits behind a report or
  /// a photo upload. In the other lane photos go last, and a [timed] replay
  /// leaves an entry that keeps failing alone for longer each time.
  Future<void> replay(
    SafetyRepository repository, {
    DateTime? now,
    bool timed = false,
  }) async {
    DateTime clock() => now ?? DateTime.now().toUtc();
    await Future.wait([
      _replayingSos ??= _replay(
        repository,
        clock,
        sos: true,
        timed: timed,
      ).whenComplete(() => _replayingSos = null),
      _replayingReports ??= _replay(
        repository,
        clock,
        sos: false,
        timed: timed,
      ).whenComplete(() => _replayingReports = null),
    ]);
  }

  Future<void> _replay(
    SafetyRepository repository,
    DateTime Function() clock, {
    required bool sos,
    required bool timed,
  }) async {
    final generation = _generation;
    final account = this.account?.call();
    if (this.account != null && account == null) return; // Nobody signed in.
    final List<SafetyOutboxEntry> queue;
    try {
      queue = await pending(
        sos: sos,
        skip: (id) => !sos && _resting(id, clock(), timed: timed),
      );
    } on Object {
      return; // Storage unavailable: try again next time.
    }
    // Reports before photos; each kind oldest first.
    int rank(SafetyOutboxEntry e) =>
        e.kind == SafetyOutboxKind.incidentPhoto ? 1 : 0;
    queue.sort((a, b) {
      final byKind = rank(a).compareTo(rank(b));
      return byKind != 0 ? byKind : a.enqueuedAt.compareTo(b.enqueuedAt);
    });
    for (var i = 0; i < queue.length; i++) {
      final entry = queue[i];
      if (_generation != generation) return; // Signed out meanwhile.
      // A screen is sending it, or sent it since the list was read.
      if (_inFlight.contains(entry.id) || _done.contains(entry.id)) continue;
      // Someone else's (or nobody's): never sent under this account.
      if (this.account != null && entry.owner != account) {
        await ack(entry.id);
        continue;
      }
      if (sos &&
          entry.kind != SafetyOutboxKind.sosSafe &&
          clock().difference(entry.enqueuedAt) > sosMaxAge) {
        await ack(entry.id);
        _expired.add(entry.id);
        continue;
      }
      final Result<Object> result;
      final sending = _send(entry, repository);
      _sending[entry.id] = sending;
      try {
        result = await sending;
      } on Object {
        await ack(entry.id); // An entry that can't be rebuilt.
        continue;
      } finally {
        unawaited(_sending.remove(entry.id));
      }
      if (_generation != generation) return;
      switch (result) {
        // Filed, but its photo still has to go: keep only the photo, so
        // the incident isn't filed twice.
        case Ok(value: final IncidentResponse incident)
            when entry.kind == SafetyOutboxKind.incident && entry.photo != null:
          final photo = incidentPhotoEntry(entry, incident.id);
          await enqueue(photo);
          await ack(entry.id);
          if (_generation != generation) {
            await ack(photo.id);
            return;
          }
          release(photo.id);
          queue.add(photo);
        case Ok(:final value):
          _done.add(entry.id);
          _delivered.add((id: entry.id, value: value));
          await ack(entry.id);
        case Err(:final failure) when !worthRetrying(failure):
          await ack(entry.id);
        case Err(:final failure):
          if (!sos) _rest(entry.id, failure, clock());
      }
    }
  }

  /// The photo of an incident just filed as [incidentId], as its own entry.
  static SafetyOutboxEntry incidentPhotoEntry(
    SafetyOutboxEntry report,
    String incidentId,
  ) => SafetyOutboxEntry(
    id: '${report.id}-photo',
    kind: SafetyOutboxKind.incidentPhoto,
    payload: {'incident_id': incidentId},
    enqueuedAt: report.enqueuedAt,
    photo: report.photo,
  );

  /// Whether to leave [id] alone for now. Only [timed] replays wait out the
  /// app's own backoff: opening the app tries at once. The server's
  /// `Retry-After` holds for both.
  bool _resting(String id, DateTime now, {required bool timed}) {
    final rest = _rests[id];
    if (rest == null) return false;
    final until = timed ? rest.until : rest.serverUntil;
    return until != null && now.isBefore(until);
  }

  void _rest(String id, AppFailure failure, DateTime now) {
    final tries = (_rests[id]?.tries ?? 0) + 1;
    final asked = failure is RateLimitedFailure ? failure.retryAfter : null;
    // 30 s, 1, 2, 4, then every 8 minutes.
    var wait = const Duration(seconds: 30) * (1 << min(tries - 1, 4));
    if (asked != null && asked > wait) wait = asked;
    _rests[id] = (
      tries: tries,
      until: now.add(wait),
      serverUntil: asked == null ? null : now.add(asked),
    );
  }

  /// Whether a failed send is worth another try later, unchanged.
  static bool worthRetrying(AppFailure failure) => switch (failure) {
    NetworkFailure() ||
    TimeoutFailure() ||
    RateLimitedFailure() ||
    ServerFailure() ||
    UnauthorizedFailure() => true,
    _ => false,
  };

  /// Empties the outbox: on sign-out, so one person's queued report or
  /// SOS is never sent from the next person's account.
  Future<void> clear() async {
    _generation++;
    _inFlight.clear();
    _rests.clear();
    try {
      await () async {
        final box = await _open();
        await box.clear();
      }().timeout(storageTimeout);
    } on Object {
      // Nothing more to do.
    }
  }

  Future<Result<Object>> _send(
    SafetyOutboxEntry entry,
    SafetyRepository repo,
  ) async {
    switch (entry.kind) {
      case SafetyOutboxKind.sosTrip:
        return repo.triggerTripSos(
          entry.tripId!,
          TriggerSosRequest.fromJson(entry.payload),
          idempotencyKey: entry.id,
        );
      case SafetyOutboxKind.sosOffTrip:
        return repo.triggerSos(
          TriggerSosRequest.fromJson(entry.payload),
          idempotencyKey: entry.id,
        );
      case SafetyOutboxKind.complaint:
        return repo.fileComplaint(FileComplaintRequest.fromJson(entry.payload));
      case SafetyOutboxKind.sosSafe:
        return repo.markSosSafe(entry.payload['alert_id'] as String);
      case SafetyOutboxKind.incidentPhoto:
        final photo = entry.photo!;
        return repo.uploadIncidentPhoto(
          entry.payload['incident_id'] as String,
          bytes: photo.bytes,
          filename: photo.filename,
          contentType: photo.contentType,
        );
      // Before 21 Dec 2026, Profile's "Report a problem" queued an
      // incident with no trip: send it where it belongs.
      case SafetyOutboxKind.incident
          when entry.tripId == null || entry.tripId!.isEmpty:
        return repo.fileComplaint(
          complaintFromIncident(ReportIncidentRequest.fromJson(entry.payload)),
        );
      case SafetyOutboxKind.incident:
        return repo.reportIncident(
          entry.tripId!,
          ReportIncidentRequest.fromJson(entry.payload),
          idempotencyKey: entry.id,
        );
    }
  }
}

/// A report made away from a trip, as the complaint the backend files it
/// as. The subject is for TroSky's support team, so it stays English.
FileComplaintRequest complaintFromIncident(ReportIncidentRequest report) =>
    FileComplaintRequest(
      category: switch (report.incidentType) {
        IncidentType.accident ||
        IncidentType.safetyConcern ||
        IncidentType.roadHazard => ComplaintCategory.safety,
        IncidentType.breakdown => ComplaintCategory.vehicleCondition,
        IncidentType.delay ||
        IncidentType.passengerIssue ||
        IncidentType.other => ComplaintCategory.other,
      },
      subject: switch (report.incidentType) {
        IncidentType.accident => 'Accident',
        IncidentType.breakdown => 'Breakdown',
        IncidentType.delay => 'Delay',
        IncidentType.safetyConcern => 'Safety concern',
        IncidentType.passengerIssue => 'Passenger issue',
        IncidentType.roadHazard => 'Road hazard',
        IncidentType.other => 'Other problem',
      },
      description: report.description,
    );

/// Whether [result] never got an answer, so sending it again may work.
bool gotNoAnswer(Result<Object> result) => switch (result) {
  Err(failure: NetworkFailure() || TimeoutFailure()) => true,
  _ => false,
};
