import 'package:trosky_core/trosky_core.dart';

import '../l10n/app_localizations.dart';

/// What to tell the owner about [failure]: copy for the codes they can act
/// on, never the server's own message (decision 35).
String failureCopy(AppLocalizations l10n, Object failure) => switch (failure) {
  NetworkFailure() || TimeoutFailure() => l10n.errorOffline,
  RateLimitedFailure() => l10n.errorRateLimited,
  ForbiddenFailure() => l10n.errorForbidden,
  NotFoundFailure() => l10n.errorNotFound,
  AppFailure(code: 'VEHICLE_ALREADY_REGISTERED') => l10n.errorVehicleTaken,
  AppFailure(code: 'SEAT_LAYOUT_EXCEEDS_CAPACITY') =>
    l10n.errorSeatsOverCapacity,
  ConflictFailure() => l10n.errorConflict,
  ValidationFailure() => l10n.errorValidation,
  _ => l10n.errorGeneric,
};

/// A stable, PII-free slug for telemetry.
String failureReason(Object failure) =>
    failure is AppFailure ? failure.code.toLowerCase() : 'unknown';
