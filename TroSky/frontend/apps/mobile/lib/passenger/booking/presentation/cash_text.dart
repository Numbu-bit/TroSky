import '../../../l10n/app_localizations.dart';

/// Why a booking can't be paid in cash, for a [code] of the backend's
/// cash_service.py; null for a code this app doesn't know.
String? cashRefusalText(AppLocalizations l10n, String? code) => switch (code) {
  'CASH_OFF' => l10n.payCashOff,
  'CASH_TOO_MANY_SEATS' => l10n.payCashTooManySeats,
  'CASH_ALREADY_OPEN' => l10n.payCashAlreadyOpen,
  'CASH_UNPAID_BEFORE' => l10n.payCashUnpaidBefore,
  'CASH_NOT_TAKEN_BY_DRIVER' => l10n.payCashNotTaken,
  'CASH_TRIP_OVER' => l10n.payCashTripOver,
  _ => null,
};
