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
//     session tracking with its install id;
//   - what was on screen: no screenshots, no view hierarchy, no session
//     replay, no tap breadcrumbs;
//   - network traffic: no request breadcrumbs or bodies;
//   - the device's name.
// Exception text, messages and breadcrumbs also go through LogRedactor,
// which blanks phone numbers, emails, coordinates and tokens, in case one
// slipped into an error message.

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
  event
    ..user = null
    ..request = null
    ..serverName = null
    ..breadcrumbs = event.breadcrumbs
        ?.map((crumb) => scrubBreadcrumb(crumb, hint))
        .whereType<Breadcrumb>()
        .toList();
  event.contexts.device?.name = null;
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    exception.value = _redact(exception.value);
  }
  if (event.message case final message?) {
    message.formatted = troskyRedactor.redactString(message.formatted);
  }
  return event;
}

/// Drops network breadcrumbs and redacts the rest.
@visibleForTesting
Breadcrumb? scrubBreadcrumb(Breadcrumb? crumb, Hint hint) {
  if (crumb == null) return null;
  final category = crumb.category ?? '';
  if (crumb.type == 'http' ||
      category == 'http' ||
      category.startsWith('ui.')) {
    return null;
  }
  crumb.message = _redact(crumb.message);
  crumb.data = crumb.data?.map(
    (key, value) => MapEntry(
      key,
      value is String ? troskyRedactor.redactString(value) : value,
    ),
  );
  return crumb;
}

String? _redact(String? text) =>
    text == null ? null : troskyRedactor.redactString(text);
