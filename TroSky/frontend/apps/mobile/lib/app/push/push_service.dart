import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../passenger/account/domain/account_args.dart';
import '../../passenger/notifications/application/notification_router.dart';
import '../../passenger/notifications/application/notifications_providers.dart';
import '../../passenger/tracking/domain/track_trip_args.dart';
import '../routes.dart';
import 'push_messaging.dart';

/// A random id for this install, kept between app starts, so the backend
/// keeps one push registration per phone (not per sign-in). It says
/// nothing about the phone or the person.
abstract interface class PushDeviceIdStore {
  Future<String> deviceId();
}

class SharedPreferencesPushDeviceIdStore implements PushDeviceIdStore {
  SharedPreferencesPushDeviceIdStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const String key = 'trosky.push_device_id';

  @override
  Future<String> deviceId() async {
    final saved = await _prefs.getString(key);
    if (saved != null && saved.isNotEmpty) return saved;
    final fresh = uuidV4();
    await _prefs.setString(key, fresh);
    return fresh;
  }
}

/// Push notifications: the backend sends booking, trip and safety alerts
/// through Firebase, and this registers the phone for them while someone is
/// signed in.
///
/// - [signedIn]: starts Firebase, asks to show notifications (once; Android
///   13+ shows its prompt), and sends the token to `POST /users/me/devices`,
///   again whenever Firebase rotates it.
/// - [signingOut]: before the session ends, removes the token from the
///   backend and throws it away, so a shared phone doesn't get the last
///   person's alerts.
/// - [sessionEnded]: the backend ended the session, so only the local token
///   is thrown away.
/// - A tapped notification opens the same place as tapping it in the inbox.
class PushService {
  PushService({
    required this._messaging,
    required this._devices,
    required this._ids,
    required this._onOpen,
    required this._onForeground,
  });

  final PushMessaging _messaging;
  final DeviceRepository Function() _devices;
  final PushDeviceIdStore _ids;
  final void Function(String? deepLink) _onOpen;
  final void Function() _onForeground;

  final List<StreamSubscription<Object?>> _subs = [];
  bool _registered = false;
  bool _listening = false;

  /// Whether this install is registered with the backend now.
  bool get registered => _registered;

  Future<void> signedIn() async {
    if (_registered) return;
    await _messaging.start();
    _listen();
    if (!await _messaging.requestPermission()) return;
    final token = await _messaging.token();
    if (token == null) return;
    _registered = await _register(token);
  }

  Future<void> signingOut() async {
    if (!_registered) return;
    _registered = false;
    await _send(null);
    await _messaging.deleteToken();
  }

  /// The backend ended the session (signed out elsewhere, suspended), so
  /// the token can't be removed there: throw it away instead. Firebase then
  /// refuses the backend's next push to it, which retires it there.
  Future<void> sessionEnded() async {
    if (!_registered) return;
    _registered = false;
    await _messaging.deleteToken();
  }

  void _listen() {
    if (_listening) return;
    _listening = true;
    _subs
      ..add(
        _messaging.tokenRefreshes.listen((token) {
          if (_registered) unawaited(_register(token));
        }),
      )
      ..add(_messaging.openedLinks.listen(_onOpen))
      ..add(_messaging.foregroundMessages.listen((_) => _onForeground()));
    unawaited(
      _messaging.launchLink().then((link) {
        if (link != null) _onOpen(link);
      }),
    );
  }

  Future<bool> _register(String token) async =>
      (await _send(token)) is Ok<void>;

  Future<Result<void>> _send(String? token) async => _devices().register(
    deviceId: await _ids.deviceId(),
    platform: DevicePlatform.android,
    pushToken: token,
  );

  void dispose() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _subs.clear();
  }
}

/// The app's [PushService], or null when this build has no push settings
/// (see [PushConfig]).
final pushServiceProvider = Provider<PushService?>((ref) {
  final config = PushConfig.fromDefines();
  if (!config.enabled) return null;
  final service = PushService(
    messaging: FirebasePushMessaging(config),
    devices: () => ref.read(deviceRepositoryProvider),
    ids: SharedPreferencesPushDeviceIdStore(SharedPreferencesAsync()),
    onOpen: (link) => openPushLink(ref, link),
    onForeground: () => ref
      ..invalidate(notificationsInboxProvider)
      ..invalidate(unreadCountProvider),
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Opens what a tapped push points at: where the inbox would take them,
/// or the inbox. A driver only ever lands on their own screens (a trip
/// opens their Home, which shows the request or trip).
void openPushLink(Ref ref, String? link) {
  final mode = ref.read(appModeControllerProvider).value;
  if (mode == null) return;
  if (ref.read(sessionControllerProvider).value is! SessionAuthenticated) {
    return;
  }
  final router = ref.read(routerProvider);
  final driver = mode == AppMode.driver;
  final route = NotificationRouter.resolveLink(
    link,
    category: null,
    trackingEnabled: tripTrackingEnabled,
    driver: driver,
  );
  if (route == null) {
    if (notificationsEnabled) {
      router.pushNamed(AppRoute.notifications.name);
    } else if (driver) {
      router.goNamed(AppRoute.driverHome.name);
    }
    return;
  }
  if (route.useGo) {
    router.goNamed(
      route.routeName,
      pathParameters: route.pathParameters,
      extra: route.extra,
    );
  } else {
    router.pushNamed(
      route.routeName,
      pathParameters: route.pathParameters,
      extra: route.extra,
    );
  }
}
