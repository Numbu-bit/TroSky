import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../calls/application/call_listener.dart';
import '../../passenger/notifications/application/notification_router.dart';
import '../../passenger/notifications/application/notifications_providers.dart';
import '../../passenger/tracking/domain/track_trip_args.dart';
import '../feature_flag_providers.dart';
import '../open_routes.dart';
import '../routes.dart';
import '../telemetry.dart';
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
/// - [signedIn]: starts Firebase and, if notifications are already allowed,
///   sends the token to `POST /users/me/devices`, again whenever Firebase
///   rotates it. It never shows the system prompt: a passenger is asked
///   with [askPermission] after a short explanation at their first booking,
///   a driver when the driver app opens (audit 01 #11).
/// - [askPermission]: shows the system prompt (Android 13+), then
///   registers if allowed.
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
    if (!await _messaging.permitted()) return;
    await _registerToken();
  }

  /// Whether notifications are allowed now, without asking.
  Future<bool> permitted() async {
    await _messaging.start();
    return _messaging.permitted();
  }

  /// Shows the system prompt, then registers if allowed. True if allowed.
  Future<bool> askPermission() async {
    await _messaging.start();
    _listen();
    if (!await _messaging.requestPermission()) return false;
    if (!_registered) await _registerToken();
    return true;
  }

  Future<void> _registerToken() async {
    final token = await _messaging.token();
    if (token == null) return;
    _registered = await _register(token);
  }

  Future<void> signingOut() async {
    // An earlier run may have registered it: Firebase then refuses it.
    if (!_registered) return sessionEnded();
    _registered = false;
    await _send(null);
    await _messaging.deleteToken();
  }

  /// The backend ended the session (signed out elsewhere, suspended), so
  /// the token can't be removed there: throw it away instead. Firebase then
  /// refuses the backend's next push to it, which retires it there.
  ///
  /// Also when this run never registered: an earlier one may have. Bounded,
  /// so signing out never waits on Firebase.
  Future<void> sessionEnded() async {
    _registered = false;
    await () async {
      await _messaging.start();
      await _messaging.deleteToken();
    }().timeout(logoutTimeout);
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
    onForeground: () {
      ref
        ..invalidate(notificationsInboxProvider)
        ..invalidate(unreadCountProvider);
      // It may be someone calling, with the line down.
      unawaited(ref.read(callListenerProvider.notifier).refresh());
    },
  );
  ref.onDispose(service.dispose);
  return service;
});

/// Where a tapped push goes, or null to stay put: where the inbox would
/// take them, else the inbox (when this build has it). A driver only ever
/// lands on their own screens, and a tab switch never closes a
/// [driverBusyRoutes] screen anywhere in [openRoutes].
NotificationRoute? pushDestination(
  String? link, {
  required bool driver,
  required bool notificationsOn,
  Set<String> openRoutes = const {},
}) {
  final route =
      NotificationRouter.resolveLink(
        link,
        category: null,
        trackingEnabled: tripTrackingEnabled,
        driver: driver,
      ) ??
      (notificationsOn
          ? NotificationRoute(
              routeName: AppRoute.notifications.name,
              pathPattern: 'inbox',
            )
          : driver
          ? NotificationRoute(
              routeName: AppRoute.driverHome.name,
              pathPattern: 'home',
              useGo: true,
            )
          : null);
  if (route == null || !driver) return route;
  // `go` would close the trip or the requests under the driver, even with
  // Documents or the inbox open over them; a pushed screen still opens,
  // and back returns.
  if (route.useGo && driverBusy(openRoutes)) return null;
  return route;
}

/// Opens what a tapped push points at (see [pushDestination]).
///
/// The push for a call has nowhere to go: the call shows itself over the
/// app ([CallHost]).
void openPushLink(Ref ref, String? link) {
  if (link == callPushLink) {
    unawaited(ref.read(callListenerProvider.notifier).refresh());
    return;
  }
  final mode = ref.read(appModeControllerProvider).value;
  if (mode == null) return;
  if (ref.read(sessionControllerProvider).value is! SessionAuthenticated) {
    return;
  }
  final router = ref.read(routerProvider);
  final driver = mode == AppMode.driver;
  final open = openRouteNames(router.routerDelegate.currentConfiguration);
  final route = pushDestination(
    link,
    driver: driver,
    notificationsOn: ref.read(notificationsEnabledProvider),
    openRoutes: open,
  );
  if (route == null) {
    // Held so the trip or the requests stay open (decision 54).
    if (driver && driverBusy(open)) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('notification_held', {
              'path_pattern': NotificationRouter.patternOf(link),
              'from': 'push',
            }),
          );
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
