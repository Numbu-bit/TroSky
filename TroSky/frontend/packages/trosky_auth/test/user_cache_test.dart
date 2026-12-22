import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/src/user_cache.dart';

final _user = UserResponse(
  id: 'u1',
  phoneNumber: '+233241234567',
  isActive: true,
  phoneVerified: true,
  emailVerified: false,
  roles: const ['passenger'],
  createdAt: DateTime.utc(2026, 7),
);

void main() {
  late SharedPreferencesAsync preferences;
  late SecureUserCache cache;
  const storage = FlutterSecureStorage();

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    FlutterSecureStorage.setMockInitialValues({});
    preferences = SharedPreferencesAsync();
    cache = SecureUserCache(preferences, storage);
  });

  test('keeps the user in secure storage only', () async {
    await cache.write(_user);
    expect((await cache.read())?.id, _user.id);
    expect(await preferences.getKeys(), isEmpty);
    await cache.clear();
    expect(await cache.read(), isNull);
    expect(await storage.readAll(), isEmpty);
  });

  test('moves an older install over and removes the readable copy', () async {
    await preferences.setString(
      SecureUserCache.legacyKey,
      jsonEncode(_user.toJson()),
    );
    expect((await cache.read())?.id, _user.id);
    expect(await preferences.getKeys(), isEmpty);
    expect(await storage.read(key: SecureUserCache.key), isNotNull);
  });

  test('a damaged entry is a missing cache', () async {
    await storage.write(key: SecureUserCache.key, value: '{');
    expect(await cache.read(), isNull);
  });
}
