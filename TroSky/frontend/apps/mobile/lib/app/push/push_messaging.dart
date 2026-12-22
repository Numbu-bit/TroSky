import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// The Firebase project the backend sends pushes through, from the build's
/// settings (`--dart-define-from-file`). Firebase reads these from the
/// build instead of a `google-services.json`, so nothing about the project
/// is committed and a build without them simply has no push.
///
/// They identify the project, they don't unlock it: sending a push needs
/// the backend's service-account key, which never reaches the app.
class PushConfig {
  const PushConfig({
    required this.apiKey,
    required this.appId,
    required this.senderId,
    required this.projectId,
  });

  /// `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_SENDER_ID` and
  /// `FIREBASE_PROJECT_ID`.
  factory PushConfig.fromDefines() => const PushConfig(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    senderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
  );

  final String apiKey;
  final String appId;
  final String senderId;
  final String projectId;

  /// Push works only in the Android app for now (iOS also needs an APNs
  /// key in Firebase), and only when every setting is there.
  bool get enabled =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      [apiKey, appId, senderId, projectId].every((v) => v.trim().isNotEmpty);

  FirebaseOptions get options => FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
  );
}

/// What the app needs from Firebase Cloud Messaging, so tests can use a fake.
abstract interface class PushMessaging {
  /// Starts Firebase. Safe to call more than once.
  Future<void> start();

  /// Asks to show notifications (the Android 13+ prompt). True if allowed.
  Future<bool> requestPermission();

  /// Whether notifications are allowed now, without asking.
  Future<bool> permitted();

  /// This install's push token, or null when there is none yet.
  Future<String?> token();

  /// New tokens: Firebase rotates them now and then.
  Stream<String> get tokenRefreshes;

  /// The `deep_link` of each notification the user taps while the app
  /// is running in the background.
  Stream<String?> get openedLinks;

  /// The `deep_link` of the notification that launched the app, if any.
  Future<String?> launchLink();

  /// A push arrived while the app was open (Android shows nothing then).
  Stream<void> get foregroundMessages;

  /// Throws the token away, so this install gets nothing until it asks
  /// for a new one.
  Future<void> deleteToken();
}

/// Uses FCM registration tokens, which the backend's Firebase Admin SDK
/// sends to (backend/app/providers/push/firebase.py). Firebase now also
/// offers registration by installation id (`register()`), but that turns
/// the token API off and the backend can't send to those ids yet, so the
/// token calls below stay until it can.
class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging(this._config);

  final PushConfig _config;
  Future<void>? _started;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;

  static String? _linkOf(RemoteMessage? message) {
    final link = message?.data['deep_link'];
    return link is String ? link : null;
  }

  @override
  Future<void> start() => _started ??= () async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: _config.options);
    }
  }();

  @override
  Future<bool> requestPermission() async {
    final settings = await _fcm.requestPermission();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  Future<bool> permitted() async {
    final settings = await _fcm.getNotificationSettings();
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  @override
  // ignore: deprecated_member_use (see the class comment)
  Future<String?> token() => _fcm.getToken();

  @override
  // ignore: deprecated_member_use (see the class comment)
  Stream<String> get tokenRefreshes => _fcm.onTokenRefresh;

  @override
  Stream<String?> get openedLinks =>
      FirebaseMessaging.onMessageOpenedApp.map(_linkOf);

  @override
  Future<String?> launchLink() async => _linkOf(await _fcm.getInitialMessage());

  @override
  Stream<void> get foregroundMessages => FirebaseMessaging.onMessage;

  @override
  // ignore: deprecated_member_use (see the class comment)
  Future<void> deleteToken() => _fcm.deleteToken();
}
