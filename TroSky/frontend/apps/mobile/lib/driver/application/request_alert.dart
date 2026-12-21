// The sound for a new booking request (decision 45). A request expires in
// two minutes, so a buzz alone is easy to miss in a moving vehicle. Flutter
// has no way to play a ringtone itself (SystemSound.alert does nothing on
// Android), so the alert is a local notification on a high-importance
// channel: Android plays the driver's notification sound with it, and
// shows it on the lock screen and over other apps.

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rings for a new booking request.
abstract interface class RequestAlert {
  /// Sets the alert up and, on Android 13+, asks once to show
  /// notifications. Called when the driver shell opens, not when a request
  /// arrives, so the prompt doesn't cover the request.
  Future<void> prepare();

  /// Rings once, with [title] and [body] on the notification.
  Future<void> ring({required String title, required String body});

  /// Takes the notification away once no request is waiting.
  Future<void> cancel();
}

/// No sound: web, desktop and tests.
class SilentRequestAlert implements RequestAlert {
  const SilentRequestAlert();

  @override
  Future<void> prepare() async {}

  @override
  Future<void> ring({required String title, required String body}) async {}

  @override
  Future<void> cancel() async {}
}

/// Android: a notification on the `booking_requests` channel.
class NotificationRequestAlert implements RequestAlert {
  NotificationRequestAlert([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;

  /// One id for every request notification: a new one replaces the last,
  /// so the shade never fills with expired requests.
  static const int notificationId = 4401;

  static const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'booking_requests',
    'Booking requests',
    description: 'Rings when a passenger asks to ride with you.',
    importance: Importance.max,
  );

  Future<bool> _setUp() async {
    try {
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      await android?.createNotificationChannel(channel);
      await android?.requestNotificationsPermission();
      return ok ?? false;
    } on Object catch (error) {
      // No sound is better than a crash: the screen still opens and buzzes.
      debugPrint('Request alert unavailable: $error');
      return false;
    }
  }

  @override
  Future<void> prepare() => _ready ??= _setUp();

  @override
  Future<void> ring({required String title, required String body}) async {
    if (!await (_ready ??= _setUp())) return;
    try {
      await _plugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.call,
            // Public: the whole text shows on a locked phone. Keep passenger
            // details (name, stop, fare) out of the title and body.
            visibility: NotificationVisibility.public,
            // Gone once the request has expired.
            timeoutAfter: 120000,
            autoCancel: true,
          ),
        ),
      );
    } on Object catch (error) {
      debugPrint('Request alert failed: $error');
    }
  }

  @override
  Future<void> cancel() async {
    if (_ready == null) return;
    try {
      await _plugin.cancel(id: notificationId);
    } on Object catch (error) {
      debugPrint('Request alert cancel failed: $error');
    }
  }
}

/// The alert for this platform: the notification on Android, silent
/// elsewhere. Tests override it.
final requestAlertProvider = Provider<RequestAlert>(
  (ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? NotificationRequestAlert()
      : const SilentRequestAlert(),
);
