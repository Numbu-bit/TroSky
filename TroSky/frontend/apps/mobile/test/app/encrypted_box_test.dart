import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:mobile/app/encrypted_box.dart';

import '../passenger/trips/_fake_secure_storage.dart';

// The encrypted Hive boxes (tickets, SOS outbox, share links, rate banner):
// on disk on a phone, in memory on the web (WEB.md).
void main() {
  late Directory dir;
  late FakeSecureStorage secure;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('trosky_encrypted_box_');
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

  Future<Box<String>> open({bool inMemory = false}) => openEncryptedBox(
    name: 'test_box',
    keyName: 'test.key',
    secure: secure,
    random: Random(1),
    inMemory: inMemory,
  );

  File onDisk() => File('${dir.path}/test_box.hive');

  test('phone: the first open makes a key, and it reads back later', () async {
    final box = await open();
    await box.put('a', 'one');
    await box.close();

    expect(await secure.read(key: 'test.key'), isNotEmpty);
    expect((await open()).get('a'), 'one');
  });

  test('phone: with its key lost, the old box starts empty', () async {
    final box = await open();
    await box.put('a', 'one');
    await box.close();
    await secure.delete(key: 'test.key');

    final fresh = await open();
    expect(fresh.get('a'), isNull);
    await fresh.put('b', 'two');
    await fresh.close();
    expect((await open()).get('b'), 'two');
  });

  test('web: the box is in memory and never touches storage', () async {
    final disk = await open();
    await disk.put('a', 'one');
    await disk.close();
    final before = await onDisk().readAsBytes();
    // A new tab: its own key, while another tab holds the shared box.
    await secure.delete(key: 'test.key');

    final memory = await open(inMemory: true);
    await memory.put('b', 'two');

    expect(memory.get('b'), 'two');
    expect(memory.get('a'), isNull);
    expect(await onDisk().readAsBytes(), before);
    // No key either: nothing in memory needs one, and an SOS waits on none.
    expect(await secure.read(key: 'test.key'), isNull);
  });

  test('web: deleting never touches storage', () async {
    final disk = await open();
    await disk.put('a', 'one');
    await disk.close();

    await deleteEncryptedBox('test_box', inMemory: true);
    expect(onDisk().existsSync(), isTrue);

    await deleteEncryptedBox('test_box', inMemory: false);
    expect(onDisk().existsSync(), isFalse);
  });
}
