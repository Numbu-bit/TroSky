import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';

import 'secure_storage.dart';

/// The last `GET /users/me`, kept so the app can open offline with a saved
/// session (docs/design-decisions.md, decision 9).
abstract interface class UserCache {
  Future<UserResponse?> read();

  Future<void> write(UserResponse user);

  Future<void> clear();
}

/// [UserCache] in the phone's secure storage, beside the sign-in: a name,
/// phone number and email aren't left readable in a preferences file.
/// Installs from before 22 Dec 2026 kept them there; [read] moves them.
class SecureUserCache implements UserCache {
  SecureUserCache(this._preferences, [this._storage = troskySecureStorage]);

  final SharedPreferencesAsync _preferences;
  final FlutterSecureStorage _storage;

  static const String key = 'trosky.session.last_user';
  static const String legacyKey = 'session.last_user';

  @override
  Future<UserResponse?> read() async {
    try {
      final old = await _preferences.getString(legacyKey);
      if (old != null) {
        if (!await _storage.containsKey(key: key)) {
          await _storage.write(key: key, value: old);
        }
        await _preferences.remove(legacyKey);
      }
      final json = await _storage.read(key: key);
      if (json == null) return null;
      return UserResponse.fromJson(
        (jsonDecode(json) as Map).cast<String, dynamic>(),
      );
    } on Object {
      // An older or damaged entry is just a missing cache.
      return null;
    }
  }

  @override
  Future<void> write(UserResponse user) async {
    try {
      await _storage.write(key: key, value: jsonEncode(user.toJson()));
      await _preferences.remove(legacyKey);
    } on Object {
      // Only a cache: signing in must not fail because it wasn't kept. But
      // the person before must not come back in its place.
      await clear();
    }
  }

  @override
  Future<void> clear() async {
    // Each goes even when the other fails, and signing out goes on.
    try {
      await _preferences.remove(legacyKey);
    } on Object {
      // Storage unavailable.
    }
    try {
      await _storage.delete(key: key);
    } on Object {
      // Storage unavailable.
    }
  }
}

/// [UserCache] in memory, for tests.
class InMemoryUserCache implements UserCache {
  InMemoryUserCache([this.user]);

  UserResponse? user;

  @override
  Future<UserResponse?> read() async => user;

  @override
  Future<void> write(UserResponse user) async => this.user = user;

  @override
  Future<void> clear() async => user = null;
}
