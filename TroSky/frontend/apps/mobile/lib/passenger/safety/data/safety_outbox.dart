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
/// already filed (`POST /incidents/{id}/photo`).
enum SafetyOutboxKind {
  sosTrip,
  sosOffTrip,
  incident,
  complaint,
  incidentPhoto,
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
  });

  final String id;
  final SafetyOutboxKind kind;
  final String? tripId;
  final Map<String, dynamic> payload;
  final DateTime enqueuedAt;

  /// A photo to attach once the incident is filed.
  final UploadPhoto? photo;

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
  Future<void>? _replaying;

  /// Bumped by [clear]: a replay that began before a sign-out stops
  /// before its next send instead of finishing the old list.
  int _generation = 0;

  /// Entries a screen is sending right now: [enqueue] adds, [ack] and
  /// [release] remove. A replay skips them, so a resume mid-send can't
  /// send the same SOS or complaint a second time.
  final Set<String> _inFlight = {};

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
    _inFlight.add(entry.id);
    try {
      await () async {
        final box = await _open();
        await box.put(entry.id, jsonEncode(entry.toJson()));
      }().timeout(storageTimeout);
    } on Object {
      // Outbox is best-effort; never fail the SOS because persistence did.
    }
  }

  /// Drops a sent entry. Like [enqueue], it waits on storage at most
  /// [storageTimeout]: the SOS screen confirms the alert only after this.
  Future<void> ack(String id) async {
    _inFlight.remove(id);
    try {
      await () async {
        final box = await _open();
        await box.delete(id);
      }().timeout(storageTimeout);
    } on Object {
      // Nothing to do — the entry is lost forever but the alert was sent.
    }
  }

  /// A screen's send failed but the entry stays queued: the replay may
  /// send it from now on.
  void release(String id) => _inFlight.remove(id);

  Future<List<SafetyOutboxEntry>> pending() async {
    final box = await _open();
    final out = <SafetyOutboxEntry>[];
    for (final key in box.keys.cast<String>()) {
      final raw = box.get(key);
      if (raw == null) continue;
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

  /// Replays every pending entry via [repository], oldest first: on app
  /// start and when the connection comes back. Entries that succeed are
  /// acknowledged. A dropped connection, a timeout, a busy or failing
  /// server leave the entry for the next replay; any other refusal (the
  /// trip is over, the request is invalid) drops it, so it can't retry
  /// forever. An SOS older than [sosMaxAge] is dropped unsent. Calls that
  /// arrive during a replay share it, so nothing is sent twice.
  Future<void> replay(SafetyRepository repository, {DateTime? now}) =>
      _replaying ??= _replay(
        repository,
        now ?? DateTime.now().toUtc(),
      ).whenComplete(() => _replaying = null);

  Future<void> _replay(SafetyRepository repository, DateTime now) async {
    final generation = _generation;
    final List<SafetyOutboxEntry> entries;
    try {
      entries = await pending();
    } on Object {
      return; // Storage unavailable: try again next time.
    }
    for (final entry in entries) {
      if (_generation != generation) return; // Signed out meanwhile.
      if (_inFlight.contains(entry.id)) continue; // A screen is sending it.
      final isSos =
          entry.kind == SafetyOutboxKind.sosTrip ||
          entry.kind == SafetyOutboxKind.sosOffTrip;
      if (isSos && now.difference(entry.enqueuedAt) > sosMaxAge) {
        await ack(entry.id);
        continue;
      }
      final Result<Object> result;
      try {
        result = await _send(entry, repository);
      } on Object {
        await ack(entry.id); // An entry that can't be rebuilt.
        continue;
      }
      switch (result) {
        // Filed, but its photo still has to go: keep only the photo, so
        // the incident isn't filed twice.
        case Ok(value: final IncidentResponse incident)
            when entry.kind == SafetyOutboxKind.incident && entry.photo != null:
          final photo = SafetyOutboxEntry(
            id: '${entry.id}-photo',
            kind: SafetyOutboxKind.incidentPhoto,
            payload: {'incident_id': incident.id},
            enqueuedAt: entry.enqueuedAt,
            photo: entry.photo,
          );
          await enqueue(photo);
          await ack(entry.id);
          if (_generation != generation) {
            await ack(photo.id);
            return;
          }
          final sent = await _send(photo, repository);
          if (sent case Err(:final failure) when _worthRetrying(failure)) {
            release(photo.id);
          } else {
            await ack(photo.id);
          }
        case Ok():
          await ack(entry.id);
        case Err(:final failure) when !_worthRetrying(failure):
          await ack(entry.id);
        case Err():
          break;
      }
    }
  }

  static bool _worthRetrying(AppFailure failure) => switch (failure) {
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
