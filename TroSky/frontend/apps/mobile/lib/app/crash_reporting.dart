// Crash reporting (Sentry) with nothing personal in it.
//
// On only when the build has a SENTRY_DSN (`env/*.json`); dev builds, tests
// and any build without one send nothing. Revoking the DSN's key in Sentry
// stops installed apps from sending too: that is the kill switch.
//
// What leaves the phone: the error, its stack, the app's version and build,
// the deploy environment, the OS and device model, and breadcrumbs such as
// "app went to background". What never does:
//   - who the user is: no user, no IP address (sendDefaultPii off), no
//     session tracking, none of the IDs Sentry makes for each install
//     (user id, device id, app hash) and not the phone's boot time, so no
//     ID ties one phone's crashes together;
//   - what was on screen: no screenshots, no view hierarchy, no session
//     replay, no tap breadcrumbs, and not Flutter's description of the
//     widget that failed (it can quote text from the screen);
//   - network traffic: no request breadcrumbs or bodies;
//   - the app's own log lines (no print breadcrumbs);
//   - the device's name.
// Every piece of text in a report (exception text, messages, tags,
// breadcrumbs, plugin error data) is redacted, in case something slipped
// into an error message: URL query strings, lat/lng/token/code/otp/phone/
// email values, phone numbers (also with spaces), emails, coordinates and
// tokens (LogRedactor plus [redactCrashText]).
//
// Crashes and freezes inside Android's or iOS's own code (rare in a Flutter
// app) are sent by Sentry's native SDKs without passing through
// [scrubEvent]. Java crashes, Android freezes (ANRs) and everything native
// on iOS are off. Android's C/C++ crash handler stays on: switching it off
// would also cost readable Dart stack traces in obfuscated store builds.
// Its reports carry an install ID, which is why the Sentry project's own
// scrubbing rules must be in place before a DSN is (env/README.md).
//
// Anyone adding tracing (tracesSampleRate), a navigator observer or an
// HTTP integration must scrub those too: [scrubEvent] doesn't see them.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:trosky_core/trosky_core.dart';

/// The Sentry project's DSN. Empty means crash reporting is off.
const String sentryDsn = String.fromEnvironment('SENTRY_DSN');

/// Runs [appRunner], inside Sentry when [dsn] is set. Sentry then reports
/// Flutter errors and uncaught async errors by itself.
Future<void> runWithCrashReporting({
  required FutureOr<void> Function() appRunner,
  String dsn = sentryDsn,
  String environment = const String.fromEnvironment('DEPLOY_ENV'),
}) async {
  if (dsn.isEmpty) {
    await appRunner();
    return;
  }
  await SentryFlutter.init(
    (options) =>
        configureCrashReporting(options, dsn: dsn, environment: environment),
    appRunner: appRunner,
  );
}

/// Reports an error the app caught itself, such as a failed start. Does
/// nothing when crash reporting is off.
Future<void> reportError(Object error, StackTrace stack) async {
  if (!Sentry.isEnabled) return;
  await Sentry.captureException(error, stackTrace: stack);
}

@visibleForTesting
void configureCrashReporting(
  SentryFlutterOptions options, {
  required String dsn,
  required String environment,
}) {
  options
    ..dsn = dsn
    ..environment = environment
    ..sendDefaultPii = false
    ..enableAutoSessionTracking = false
    ..attachScreenshot = false
    ..attachViewHierarchy = false
    ..enableUserInteractionBreadcrumbs = false
    ..enableUserInteractionTracing = false
    ..enableAutoPerformanceTracing = false
    ..captureFailedRequests = false
    ..enablePrintBreadcrumbs = false
    ..enableNativeCrashHandling = false
    ..anrEnabled = false
    ..enableAppHangTracking = false
    ..enableWatchdogTerminationTracking = false
    ..maxBreadcrumbs = 30
    ..beforeSend = scrubEvent
    ..beforeBreadcrumb = scrubBreadcrumb;
  options.replay
    ..sessionSampleRate = 0
    ..onErrorSampleRate = 0;
}

/// Removes anything personal from [event] before it is sent.
@visibleForTesting
SentryEvent? scrubEvent(SentryEvent event, Hint hint) {
  hint
    ..attachments.clear()
    ..screenshot = null
    ..viewHierarchy = null;
  event
    ..user = null
    ..request = null
    ..serverName = null
    ..tags = event.tags?.map(
      (key, value) => MapEntry(key, redactCrashText(value)),
    )
    // Native scope extras. The app sets none.
    // ignore: deprecated_member_use
    ..extra = null
    ..breadcrumbs = event.breadcrumbs
        ?.map((crumb) => scrubBreadcrumb(crumb, hint))
        .whereType<Breadcrumb>()
        .toList();
  final contexts = event.contexts;
  // Flutter's description of the failed widget can quote the screen.
  contexts.remove('flutter_error_details');
  contexts.app?.deviceAppHash = null;
  if (contexts.device case final device?) {
    contexts.device = SentryDevice.fromJson(
      device.toJson()
        ..remove('name')
        ..remove('id')
        ..remove('device_unique_identifier')
        ..remove('boot_time'),
    );
  }
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    exception.value = _redactOrNull(exception.value);
    if (exception.mechanism case final mechanism?) {
      mechanism.data = {
        for (final entry in mechanism.data.entries)
          entry.key: _redactValue(entry.value),
      };
    }
  }
  if (event.message case final message?) {
    message
      ..formatted = redactCrashText(message.formatted)
      ..template = _redactOrNull(message.template)
      ..params = message.params?.map(_redactValue).toList();
  }
  return event;
}

/// Drops network and tap breadcrumbs and redacts the rest.
@visibleForTesting
Breadcrumb? scrubBreadcrumb(Breadcrumb? crumb, Hint hint) {
  if (crumb == null) return null;
  final category = crumb.category ?? '';
  if (crumb.type == 'http' ||
      category == 'http' ||
      category.startsWith('ui.')) {
    return null;
  }
  crumb.message = _redactOrNull(crumb.message);
  crumb.data = crumb.data?.map(
    (key, value) => MapEntry(key, _redactValue(value)),
  );
  return crumb;
}

final RegExp _urlQuery = RegExp(r'((?:https?|wss?)://[^\s?#]+)\?[^\s#]*');
// Keys whose value is personal or secret. Password, token, otp, phone and
// email also inside longer names, as data classes print them: refreshToken,
// newPassword, pushToken, phoneNumber.
const String _sensitiveKey =
    r'(?:lat|latitude|lng|lon|longitude|'
    r'\w*(?:password|token|otp|phone|email)\w*)';
final RegExp _sensitiveParam = RegExp(
  '\\b($_sensitiveKey|code)=[^\\s&#]+',
  caseSensitive: false,
);
// The same values in a Dart map, JSON or a data class's toString():
// `latitude: 5.6`, `"phone": "024…"`, `refreshToken: abc`.
final RegExp _sensitiveField = RegExp(
  '(\\b$_sensitiveKey"?\\s*:\\s*)"?[^\\s,})\\]"]+"?',
  caseSensitive: false,
);
// A reset or sign-in code, `code: 482913`. Only 4 to 10 digits, so
// `status code: 404` stays readable.
final RegExp _numericCode = RegExp(
  r'(\bcode"?\s*:\s*"?)\d{4,10}\b',
  caseSensitive: false,
);
final RegExp _spacedPhone = RegExp(
  r'(?:\+233|\b233|\b0)[\s-]?[2-5]\d[\s-]?\d{3}[\s-]?\d{4}\b',
);

/// Crash-report text with the personal bits blanked: LogRedactor's rules,
/// then URL query strings, sensitive `key=value` and `key: value` pairs, and
/// phone numbers written with spaces or dashes. (These rules could move into
/// LogRedactor so the dev log gets them too.)
@visibleForTesting
String redactCrashText(String text) => troskyRedactor
    .redactString(text)
    // Before the key rules, which stop at a space.
    .replaceAll(_spacedPhone, '<phone-redacted>')
    .replaceAllMapped(_urlQuery, (m) => '${m[1]}?<query-redacted>')
    .replaceAllMapped(_sensitiveParam, (m) => '${m[1]}=<redacted>')
    .replaceAllMapped(_sensitiveField, (m) => '${m[1]}<redacted>')
    .replaceAllMapped(_numericCode, (m) => '${m[1]}<redacted>');

String? _redactOrNull(String? text) =>
    text == null ? null : redactCrashText(text);

Object? _redactValue(Object? value) => switch (value) {
  final String text => redactCrashText(text),
  final Map<dynamic, dynamic> map => map.map(
    (key, inner) => MapEntry(key, _redactValue(inner)),
  ),
  final Iterable<dynamic> list => list.map(_redactValue).toList(),
  _ => value,
};
