import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../../../app/encrypted_box.dart';

/// Encrypted on-disk cache for the signed QR tokens. Treat its contents
/// as bearer tokens: never write them in a plaintext box, never log,
/// never emit in telemetry.
///
/// Storage:
///   - Hive box `tickets_v1` with AES encryption.
///   - Encryption key kept in `flutter_secure_storage` under
///     [secureStorageKey]. Generated on first access (32 random bytes,
///     base64). The key never leaves secure storage; rotating it drops
///     every cached ticket at once.
///   - Each entry is a JSON string of [TicketResponse] list, keyed by
///     booking id. Beside a ticket's own fields, `seat_number` keeps the
///     seat's number ("A1"), which only the trip's seat map has.
class TicketCache {
  TicketCache({
    FlutterSecureStorage secureStorage = troskySecureStorage,
    Random? random,
  }) : _secure = secureStorage,
       _random = random ?? Random.secure();

  static const String boxName = 'tickets_v1';
  static const String secureStorageKey = 'trosky.tickets.hive_key';

  final FlutterSecureStorage _secure;
  final Random _random;

  Box<String>? _box;
  Future<Box<String>>? _opening;

  /// Opens the Hive box if it is not open yet.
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
    return box;
  }

  /// Reads the cached tickets for [bookingId], evicting any expired
  /// entries first. Returns null for a miss.
  Future<List<TicketResponse>?> read(String bookingId, {DateTime? now}) async {
    final box = await _open();
    await _evictExpired(box, now: now);
    final raw = box.get(bookingId);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .cast<Map<String, dynamic>>()
          .map(TicketResponse.fromJson)
          .toList();
    } on FormatException {
      await box.delete(bookingId);
      return null;
    }
  }

  static const String _seatNumberKey = 'seat_number';

  /// Writes [tickets] under [bookingId], replacing any previous entry. The
  /// seat numbers saved for the same tickets stay.
  Future<void> write(String bookingId, List<TicketResponse> tickets) async {
    final box = await _open();
    final numbers = _seatNumbersIn(box.get(bookingId));
    await box.put(bookingId, _encode(tickets, numbers));
  }

  String _encode(List<TicketResponse> tickets, Map<String, String> numbers) =>
      jsonEncode([
        for (final t in tickets)
          {...t.toJson(), _seatNumberKey: ?numbers[t.id]},
      ]);

  /// The saved seat numbers of [bookingId], by ticket id.
  Future<Map<String, String>> readSeatNumbers(String bookingId) async =>
      _seatNumbersIn((await _open()).get(bookingId));

  /// Saves seat [numbers] (by ticket id) with the cached tickets, so the
  /// ticket shows them offline. Does nothing for a booking not cached.
  Future<void> writeSeatNumbers(
    String bookingId,
    Map<String, String> numbers,
  ) async {
    final box = await _open();
    final raw = box.get(bookingId);
    final tickets = await read(bookingId);
    if (tickets == null) return;
    await box.put(
      bookingId,
      _encode(tickets, {..._seatNumbersIn(raw), ...numbers}),
    );
  }

  static Map<String, String> _seatNumbersIn(String? raw) {
    if (raw == null) return const {};
    try {
      final decoded = jsonDecode(raw);
      return {
        if (decoded is List)
          for (final t in decoded)
            if (t case {
              'id': final String id,
              _seatNumberKey: final String number,
            })
              id: number,
      };
    } on FormatException {
      return const {};
    }
  }

  Future<void> _evictExpired(Box<String> box, {DateTime? now}) async {
    final cutoff = (now ?? DateTime.now().toUtc()).toUtc();
    final expired = <String>[];
    for (final key in box.keys.cast<String>()) {
      final raw = box.get(key);
      if (raw == null) continue;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is! List) {
          expired.add(key);
          continue;
        }
        final tickets = decoded.cast<Map<String, dynamic>>();
        final allExpired = tickets.every((t) {
          final exp = t['expires_at'];
          if (exp is! String) return true;
          final parsed = DateTime.tryParse(exp);
          return parsed == null || parsed.isBefore(cutoff);
        });
        if (allExpired) expired.add(key);
      } on FormatException {
        expired.add(key);
      }
    }
    if (expired.isNotEmpty) await box.deleteAll(expired);
  }

  /// Wipes every cached entry and rotates the secure-storage key, so no
  /// prior encrypted bytes on disk can be decrypted again. Call on sign
  /// out and from the tester-menu "Sign out & clear data" action.
  Future<void> wipeAndRotate() async {
    final current = _box;
    if (current != null && current.isOpen) {
      await current.clear();
      await current.close();
    }
    _box = null;
    await deleteEncryptedBox(boxName);
    await _secure.delete(key: secureStorageKey);
  }

  /// Visible for tests.
  Future<void> close() async {
    await _box?.close();
    _box = null;
  }
}
