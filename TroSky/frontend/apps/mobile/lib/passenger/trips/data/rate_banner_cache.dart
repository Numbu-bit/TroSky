// Encrypted Hive cache for rate-banner dismissals.
//
// A booking's rate banner (Trips tab) hides for 1 day after the user
// dismisses it, and disappears for good 7 days after the trip completes
// regardless. The timestamps are opaque — never render these to UI.

import 'dart:async';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../../../app/encrypted_box.dart';

class RateBannerCache {
  RateBannerCache({
    FlutterSecureStorage secureStorage = troskySecureStorage,
    Random? random,
  }) : _secure = secureStorage,
       _random = random ?? Random.secure();

  static const String boxName = 'rate_banner_v1';
  static const String secureStorageKey = 'trosky.rate_banner.hive_key';

  final FlutterSecureStorage _secure;
  final Random _random;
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
    return box;
  }

  /// Records "dismissed at [now]" for [bookingId]. Best-effort: a
  /// storage failure never blocks the UI (the banner just reappears
  /// on the next cycle).
  Future<void> dismiss(String bookingId, {DateTime? now}) async {
    try {
      final box = await _open();
      await box.put(
        bookingId,
        (now ?? DateTime.now()).toUtc().toIso8601String(),
      );
    } on Object {
      // Best-effort.
    }
  }

  /// The trip is rated: its banner never comes back. Kept as a dismissal
  /// after the banner's own 7 days, so [rateBannerEligible] needs no more.
  Future<void> rated(String bookingId, {DateTime? now}) => dismiss(
    bookingId,
    now: (now ?? DateTime.now()).add(const Duration(days: 30)),
  );

  /// Returns the timestamp the banner was last dismissed for
  /// [bookingId], or null if it was never dismissed.
  Future<DateTime?> lastDismissedAt(String bookingId) async {
    try {
      final box = await _open();
      final raw = box.get(bookingId);
      if (raw == null) return null;
      return DateTime.parse(raw);
    } on Object {
      return null;
    }
  }

  /// All dismissal timestamps keyed by booking id. Convenient for the
  /// provider that renders the row list. Lets the storage error escape
  /// so the provider stays in AsyncError and callers hide the banner
  /// rather than show it on an unknown-dismissal-state list.
  Future<Map<String, DateTime>> allDismissals() async {
    final box = await _open();
    final out = <String, DateTime>{};
    for (final key in box.keys.cast<String>()) {
      final raw = box.get(key);
      if (raw == null) continue;
      try {
        out[key] = DateTime.parse(raw);
      } on FormatException {
        await box.delete(key);
      }
    }
    return out;
  }
}

/// Pure eligibility rule: a banner is shown for a booking that is
/// completed, within [maxAge] of [now], and either never dismissed or
/// dismissed more than [reshowAfter] ago.
bool rateBannerEligible({
  required bool completed,
  required DateTime? completedAt,
  required DateTime? dismissedAt,
  required DateTime now,
  Duration maxAge = const Duration(days: 7),
  Duration reshowAfter = const Duration(days: 1),
}) {
  if (!completed || completedAt == null) return false;
  if (now.difference(completedAt) > maxAge) return false;
  if (dismissedAt == null) return true;
  return now.difference(dismissedAt) >= reshowAfter;
}
