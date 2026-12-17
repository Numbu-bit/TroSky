import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';

/// Opens one of the app's encrypted Hive boxes (tickets, SOS outbox, share
/// links, rate banner). Its AES key is 32 random bytes kept in [secure]
/// under [keyName], made on first use.
///
/// - Phone: the box is on disk. A new key can't read a box written under an
///   old one (the keystore lost it, or a backup was restored), so that box
///   is deleted first and starts empty.
/// - Web ([inMemory], true there): the box lives in memory, for this tab
///   only. The key is in the tab's session storage (troskySecureStorage),
///   but the browser's IndexedDB is shared by every tab of the site:
///   deleting a box another tab holds open blocks forever, and an SOS would
///   wait on it. Nothing is lost: the web has no offline ticket (WEB.md).
Future<Box<String>> openEncryptedBox({
  required String name,
  required String keyName,
  required FlutterSecureStorage secure,
  required Random random,
  bool inMemory = kIsWeb,
}) async {
  final stored = await secure.read(key: keyName);
  final List<int> key;
  if (stored != null && stored.isNotEmpty) {
    key = base64Decode(stored);
  } else {
    await deleteEncryptedBox(name, inMemory: inMemory);
    key = List<int>.generate(32, (_) => random.nextInt(256));
    await secure.write(key: keyName, value: base64Encode(key));
  }
  return Hive.openBox<String>(
    name,
    encryptionCipher: HiveAesCipher(key),
    bytes: inMemory ? Uint8List(0) : null,
  );
}

/// Deletes box [name] from disk. Never on the web, where the box is only in
/// memory (see [openEncryptedBox]).
Future<void> deleteEncryptedBox(String name, {bool inMemory = kIsWeb}) async {
  if (inMemory) return;
  try {
    await Hive.deleteBoxFromDisk(name);
  } on Object {
    // Nothing on disk, or Hive isn't set up (unit tests).
  }
}
