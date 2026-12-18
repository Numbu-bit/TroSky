import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';

/// The session lives in memory only (decision 35): a browser's storage
/// can be read by any script that runs on the page, so neither the
/// refresh token nor the account is ever written there. Reloading the tab
/// or closing it signs the owner out.
List<Override> webSessionOverrides() => [
  refreshTokenStoreProvider.overrideWithValue(InMemoryRefreshTokenStore()),
  userCacheProvider.overrideWithValue(MemoryUserCache()),
];

/// [UserCache] in memory, gone with the tab.
class MemoryUserCache implements UserCache {
  UserResponse? _user;

  @override
  Future<UserResponse?> read() async => _user;

  @override
  Future<void> write(UserResponse user) async => _user = user;

  @override
  Future<void> clear() async => _user = null;
}
