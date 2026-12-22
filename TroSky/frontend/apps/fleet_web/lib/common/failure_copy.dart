import 'package:trosky_core/trosky_core.dart';

import '../l10n/app_localizations.dart';

/// What to tell the owner about [failure]: copy for the codes they can act
/// on, never the server's own message (decision 35).
String failureCopy(AppLocalizations l10n, Object failure) => switch (failure) {
  NetworkFailure() || TimeoutFailure() => l10n.errorOffline,
  RateLimitedFailure() => l10n.errorRateLimited,
  AccountLockedFailure() => l10n.signInLocked,
  AccountSuspendedFailure() => l10n.signInSuspended,
  ForbiddenFailure() => l10n.errorForbidden,
  NotFoundFailure() => l10n.errorNotFound,
  AppFailure(code: 'VEHICLE_ALREADY_REGISTERED') => l10n.errorVehicleTaken,
  AppFailure(code: 'SEAT_LAYOUT_EXCEEDS_CAPACITY') =>
    l10n.errorSeatsOverCapacity,
  ConflictFailure() => l10n.errorConflict,
  ValidationFailure() => l10n.errorValidation,
  _ => l10n.errorGeneric,
};

/// Why a code was refused. A number with no account reads the same as a
/// wrong code, so the page doesn't say which numbers have one.
String codeFailureCopy(AppLocalizations l10n, Object failure) =>
    switch (failure) {
      AppFailure(code: 'OTP_ATTEMPTS_EXCEEDED') => l10n.codeTooMany,
      AppFailure(code: 'OTP_INVALID' || 'OTP_EXPIRED' || 'OTP_NOT_FOUND') ||
      NotFoundFailure() => l10n.codeWrong,
      _ => failureCopy(l10n, failure),
    };

/// A stable, PII-free slug for telemetry.
String failureReason(Object failure) =>
    failure is AppFailure ? failure.code.toLowerCase() : 'unknown';
