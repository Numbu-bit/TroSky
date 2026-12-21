// Forced update (audit P0, 20 Dec 2026): a build TroSky no longer
// supports (a security fix, a breaking API change) shows "Update TroSky"
// and nothing else. Version 1 is the only chance to ship this: a build
// without it can never be moved off.
//
// The rule lives in a public file on the website, `app-config.json`:
//
//   {"android": {"min_build": 12, "store_url": "https://play.google.com/..."},
//    "ios": {"min_build": 0, "store_url": ""}}
//
// The app reads it at start and when it comes back to the front (at most
// hourly), and keeps the last answer, so a build that has been told to
// update stays blocked offline too. When the file can't be read, the
// last answer stands; with none, the app opens (it never locks people out
// because the website is down).

import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import 'app_providers.dart';

/// What `app-config.json` says about this platform.
@immutable
class UpdatePolicy {
  const UpdatePolicy({required this.minBuild, this.storeUrl});

  /// Builds below this number must update.
  final int minBuild;

  /// Where to get the new build: the Play Store or App Store page.
  final Uri? storeUrl;

  /// Reads [platform]'s entry ("android" or "ios"); null when the file
  /// has none or it is malformed.
  static UpdatePolicy? fromJson(Map<String, dynamic> json, String platform) {
    final entry = json[platform];
    if (entry is! Map) return null;
    final min = entry['min_build'];
    if (min is! int || min < 0) return null;
    final url = Uri.tryParse('${entry['store_url'] ?? ''}');
    return UpdatePolicy(
      minBuild: min,
      storeUrl: url != null && url.scheme == 'https' ? url : null,
    );
  }

  Map<String, Object?> toJson() => {
    'min_build': minBuild,
    'store_url': storeUrl?.toString(),
  };
}

/// Where the rule is read from: `APP_CONFIG_URL` when the build sets it,
/// else `app-config.json` beside the help centre on the website. Dev
/// builds read nothing unless they set it.
final appConfigUriProvider = Provider<Uri?>((ref) {
  const explicit = String.fromEnvironment('APP_CONFIG_URL');
  if (explicit.isNotEmpty) return Uri.tryParse(explicit);
  final env = ref.watch(envProvider);
  if (env.deployEnv == DeployEnv.dev) return null;
  final help = Uri.tryParse(env.helpCentreUrl);
  if (help == null || help.scheme != 'https') return null;
  return Uri(
    scheme: help.scheme,
    host: help.host,
    port: help.hasPort ? help.port : null,
    path: '/app-config.json',
  );
});

final appConfigClientProvider = Provider<AppConfigClient>(
  (ref) => AppConfigClient(),
);

/// This build's number (the `+N` of the version), or null when the
/// platform can't say.
final currentBuildProvider = FutureProvider<int?>((ref) async {
  try {
    return int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
  } on Object {
    return null;
  }
}, retry: noRetry);

/// Keeps the last policy read, for starts without a connection.
abstract interface class UpdatePolicyStore {
  Future<UpdatePolicy?> read();
  Future<void> write(UpdatePolicy policy);
}

class SharedPreferencesUpdatePolicyStore implements UpdatePolicyStore {
  SharedPreferencesUpdatePolicyStore(this._preferences, this._platform);

  final SharedPreferencesAsync _preferences;
  final String _platform;
  static const String key = 'app_update.policy';

  @override
  Future<UpdatePolicy?> read() async {
    try {
      final raw = await _preferences.getString(key);
      if (raw == null) return null;
      final json = jsonDecode(raw);
      return json is Map<String, dynamic>
          ? UpdatePolicy.fromJson({_platform: json}, _platform)
          : null;
    } on Object {
      return null;
    }
  }

  @override
  Future<void> write(UpdatePolicy policy) async {
    try {
      await _preferences.setString(key, jsonEncode(policy.toJson()));
    } on Object {
      // Not kept: the next start reads the file again.
    }
  }
}

/// "android" or "ios"; null where forced update doesn't apply (web,
/// desktop).
String? updatePlatform() {
  if (kIsWeb) return null;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => null,
  };
}

final updatePlatformProvider = Provider<String?>((ref) => updatePlatform());

final updatePolicyStoreProvider = Provider<UpdatePolicyStore?>((ref) {
  final platform = ref.watch(updatePlatformProvider);
  return platform == null
      ? null
      : SharedPreferencesUpdatePolicyStore(SharedPreferencesAsync(), platform);
});

/// Whether this build must update: the store page when it must, null
/// when it may run. Checked again on resume, at most every [recheckEvery].
class RequiredUpdate {
  const RequiredUpdate(this.storeUrl);

  final Uri? storeUrl;
}

class AppUpdateController extends AsyncNotifier<RequiredUpdate?> {
  static const Duration recheckEvery = Duration(hours: 1);
  DateTime? _checkedAt;

  @override
  Future<RequiredUpdate?> build() async {
    final listener = AppLifecycleListener(onResume: _maybeRecheck);
    ref.onDispose(listener.dispose);
    final platform = ref.watch(updatePlatformProvider);
    final store = ref.watch(updatePolicyStoreProvider);
    if (platform == null || store == null) return null;
    final build = await ref.watch(currentBuildProvider.future);
    if (build == null) return null;

    var policy = await store.read();
    final uri = ref.watch(appConfigUriProvider);
    if (uri != null) {
      final json = await ref.read(appConfigClientProvider).fetch(uri);
      final fresh = json == null ? null : UpdatePolicy.fromJson(json, platform);
      if (fresh != null) {
        policy = fresh;
        await store.write(fresh);
      }
    }
    _checkedAt = ref.read(clockProvider)();
    if (policy == null || build >= policy.minBuild) return null;
    return RequiredUpdate(policy.storeUrl);
  }

  void _maybeRecheck() {
    final at = _checkedAt;
    if (at != null && ref.read(clockProvider)().difference(at) < recheckEvery) {
      return;
    }
    ref.invalidateSelf();
  }
}

final appUpdateProvider =
    AsyncNotifierProvider<AppUpdateController, RequiredUpdate?>(
      AppUpdateController.new,
      retry: noRetry,
    );
