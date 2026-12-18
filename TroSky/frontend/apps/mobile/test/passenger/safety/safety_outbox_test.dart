import 'dart:async';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mobile/passenger/safety/data/safety_outbox.dart';

import '../trips/_fake_secure_storage.dart';

/// Secure storage that never answers, like a browser blocked on a storage
/// another tab holds.
class _StuckSecureStorage extends FakeSecureStorage {
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => Completer<String?>().future;
}

// The SOS outbox keeps an alert until it is sent. Storage must never hold
// the alert up (SosScreen awaits enqueue before the API call).
void main() {
  late Directory dir;
  late FakeSecureStorage secure;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('trosky_safety_outbox_');
    Hive.init(dir.path);
    secure = FakeSecureStorage();
  });

  tearDown(() async {
    await Hive.close();
    try {
      await dir.delete(recursive: true);
    } on Object {
      // Windows may hold the temp folder briefly.
    }
  });

  SafetyOutboxEntry entry(String id) => SafetyOutboxEntry(
    id: id,
    kind: SafetyOutboxKind.sosOffTrip,
    tripId: null,
    payload: const {'latitude': 5.6, 'longitude': -0.2},
    enqueuedAt: DateTime.now().toUtc(),
  );

  test('storage that never answers doesn\'t hold the SOS up', () async {
    final outbox = SafetyOutbox(
      secureStorage: _StuckSecureStorage(),
      storageTimeout: const Duration(milliseconds: 50),
    );

    // Completes (and so the SOS is sent) instead of waiting forever.
    await outbox.enqueue(entry('sos-1')).timeout(const Duration(seconds: 5));
    // And so does the acknowledgement the screen waits on before it says
    // the alert was sent.
    await outbox.ack('sos-1').timeout(const Duration(seconds: 5));
  });

  test('two first uses at once share one key', () async {
    final outbox = SafetyOutbox(secureStorage: secure);
    await Future.wait([
      outbox.enqueue(entry('sos-1')),
      outbox.enqueue(entry('sos-2')),
    ]);
    await Hive.close();

    final again = SafetyOutbox(secureStorage: secure);
    expect(
      (await again.pending()).map((e) => e.id),
      unorderedEquals(['sos-1', 'sos-2']),
    );
  });

  test('an entry is kept until it is acknowledged', () async {
    final outbox = SafetyOutbox(secureStorage: secure);
    await outbox.enqueue(entry('sos-1'));

    expect((await outbox.pending()).map((e) => e.id), ['sos-1']);
    await outbox.ack('sos-1');
    expect(await outbox.pending(), isEmpty);
  });

  test('a lost key: the old outbox starts empty, then works', () async {
    final outbox = SafetyOutbox(secureStorage: secure);
    await outbox.enqueue(entry('sos-1'));
    await Hive.close();
    await secure.delete(key: SafetyOutbox.secureStorageKey);

    final fresh = SafetyOutbox(secureStorage: secure);
    expect(await fresh.pending(), isEmpty);
    await fresh.enqueue(entry('sos-2'));
    expect((await fresh.pending()).map((e) => e.id), ['sos-2']);
  });
}
