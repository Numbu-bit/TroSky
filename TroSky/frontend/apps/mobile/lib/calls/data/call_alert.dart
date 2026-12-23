import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Rings for an incoming call.
abstract interface class CallAlert {
  /// Makes Android's "Calls" channel, which the backend's push rings on too
  /// while the app is closed. Never asks for anything.
  Future<void> prepare();

  /// Rings until [stop], or for [atMost].
  Future<void> ring({
    required String title,
    required String body,
    required Duration atMost,
  });

  /// Also takes away the push notification for the call.
  Future<void> stop();
}

/// Vibrates while the app is open: all there is without notifications.
class VibratingCallAlert implements CallAlert {
  Timer? _buzz;

  @override
  Future<void> prepare() async {}

  @override
  Future<void> ring({
    required String title,
    required String body,
    required Duration atMost,
  }) async {
    _buzz?.cancel();
    unawaited(HapticFeedback.vibrate());
    _buzz = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(HapticFeedback.vibrate()),
    );
  }

  @override
  Future<void> stop() async {
    _buzz?.cancel();
    _buzz = null;
  }
}

/// Android: the phone's own ringtone, over and over, with a notification
/// that opens the app. It vibrates too, for when notifications are off.
class NotificationCallAlert extends VibratingCallAlert {
  NotificationCallAlert([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  Future<bool>? _ready;

  /// The backend's push has this tag, and Firebase gives it the id 0: with
  /// the same pair here, one call is one notification.
  static const int notificationId = 0;
  static const String tag = 'incoming_call';

  static const _ringtone = UriAndroidNotificationSound(
    'content://settings/system/ringtone',
  );

  static const channel = AndroidNotificationChannel(
    'incoming_calls',
    'Calls',
    description: 'Rings when your driver or passenger calls you.',
    importance: Importance.max,
    sound: _ringtone,
    audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
  );

  Future<bool> _setUp() async {
    try {
      final ok = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
      return ok ?? false;
    } on Object catch (error) {
      debugPrint('Call alert unavailable: ${error.runtimeType}');
      return false;
    }
  }

  @override
  Future<void> prepare() => _ready ??= _setUp();

  @override
  Future<void> ring({
    required String title,
    required String body,
    required Duration atMost,
  }) async {
    unawaited(super.ring(title: title, body: body, atMost: atMost));
    if (!await (_ready ??= _setUp())) return;
    // Answered or over while Android was being set up.
    if (_buzz == null) return;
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
            priority: Priority.max,
            category: AndroidNotificationCategory.call,
            // On the lock screen: the text must hold no names.
            visibility: NotificationVisibility.public,
            sound: _ringtone,
            audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
            // Notification.FLAG_INSISTENT: ring until it is taken away.
            additionalFlags: Int32List.fromList(const [4]),
            tag: tag,
            timeoutAfter: atMost.inMilliseconds,
          ),
        ),
      );
    } on Object catch (error) {
      debugPrint('Call alert failed: ${error.runtimeType}');
    }
  }

  @override
  Future<void> stop() async {
    await super.stop();
    if (_ready == null) return;
    try {
      await _plugin.cancel(id: notificationId, tag: tag);
    } on Object catch (error) {
      debugPrint('Call alert not stopped: ${error.runtimeType}');
    }
  }
}

final callAlertProvider = Provider<CallAlert>(
  (ref) => !kIsWeb && defaultTargetPlatform == TargetPlatform.android
      ? NotificationCallAlert()
      : VibratingCallAlert(),
);
