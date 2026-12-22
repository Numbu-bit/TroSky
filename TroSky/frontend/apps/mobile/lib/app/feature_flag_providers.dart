// The build's feature flags behind providers, so widget tests can turn a
// flag on without a --dart-define (decision 54). Screens and the router
// read these; the consts stay the single source for a real build.

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../passenger/account/domain/account_args.dart';
import '../passenger/safety/domain/safety_args.dart';

/// `ACCOUNT_ENABLED`: the Account group (personal information, privacy &
/// security, language, about, delete account).
final accountEnabledProvider = Provider<bool>((ref) => accountEnabled);

/// `NOTIFICATIONS_ENABLED`: the inbox, its Profile row and the Home bell.
final notificationsEnabledProvider = Provider<bool>(
  (ref) => notificationsEnabled,
);

/// `REPORT_ENABLED`: Report a problem and the driver's incident report.
final reportEnabledProvider = Provider<bool>((ref) => reportEnabled);

/// `SOS_ENABLED`: the SOS screen (P-12) and every button that opens it.
final sosEnabledProvider = Provider<bool>((ref) => sosEnabled);

/// `RATE_ENABLED`: rating a completed trip (P-14).
final rateEnabledProvider = Provider<bool>((ref) => rateEnabled);
