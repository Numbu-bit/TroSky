// Pieces the driver screens share: the white card, the stat tile (D1), the
// failure text, and the loading / error rows every card shows.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/money_text.dart';
import '../../../app/offline_banner.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';

/// The white card the driver screens put things on (D1, D3, D4):
/// radius 18–20, `0 2px 12px rgba(0,0,0,0.05)`.
class DriverCard extends StatelessWidget {
  const DriverCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(TroskySpacing.s16),
    this.border,
    this.shadow,
    this.radius = TroskyRadii.r20,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BoxBorder? border;
  final List<BoxShadow>? shadow;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      borderRadius: BorderRadius.circular(radius),
      border: border,
      boxShadow: shadow ?? TroskyShadows.driverStatTile,
    ),
    child: child,
  );
}

/// A card's title: Plus Jakarta Sans 13/700 (D3, D5) or 14/700 (D4).
class DriverCardTitle extends StatelessWidget {
  const DriverCardTitle(this.text, {super.key, this.large = false});

  final String text;
  final bool large;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style:
          (large
                  ? TroskyTypography.heading14Bold
                  : TroskyTypography.heading13Bold)
              .copyWith(color: TroskyColors.textPrimary),
    ),
  );
}

/// One of the three tiles under the map on Driver Home (D1): an icon, a
/// value in Plus Jakarta Sans 16/800 and a label in Inter 10.
class DriverStatTile extends StatelessWidget {
  const DriverStatTile({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });

  final Widget icon;

  /// Null while loading or after a failure: shows a dash.
  final String? value;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: '$label: ${value ?? '–'}',
    excludeSemantics: true,
    child: DriverCard(
      radius: TroskyRadii.r16,
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s10,
        vertical: TroskySpacing.s12,
      ),
      child: Column(
        children: [
          icon,
          const SizedBox(height: TroskySpacing.s4),
          Text(
            value ?? '–',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TroskyTypography.heading16ExtraBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TroskyTypography.body11Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ],
      ),
    ),
  );
}

/// What to tell the driver when [failure] stops an action.
String driverFailureMessage(BuildContext context, AppFailure failure) {
  final l10n = AppLocalizations.of(context);
  return switch (failure.code) {
    'PASSENGERS_ON_BOARD' => l10n.driverOfflineRefused,
    'DRIVER_NOT_APPROVED' => l10n.driverNotApprovedYet,
    'DRIVER_BLOCKED' => l10n.driverBlocked,
    'DRIVER_OFFLINE' => l10n.driverGoOnlineForCode,
    'INVALID_STATE_TRANSITION' => l10n.driverActionNotNow,
    'FORBIDDEN' => l10n.driverNotYourTrip,
    'NOT_AT_PICKUP_YET' => l10n.driverNoShowTooEarly,
    'NOT_DEPARTURE_TIME_YET' => l10n.driverNoShowBeforeTime,
    'PASSENGER_BOARDED' => l10n.driverNoShowBoarded,
    'TRIP_NOT_ON_THE_ROAD' => l10n.driverActionNotNow,
    'CASH_ALREADY_SETTLED' => l10n.driverCashSettled,
    'TRIP_NOT_BOARDING' => l10n.driverCashNotYet,
    'NOT_A_CASH_BOOKING' => l10n.driverCashNotCash,
    'CASH_ALREADY_RECEIVED' => l10n.driverCashAlreadyReceived,
    'CASH_WITH_NEXT_DRIVER' => l10n.driverCashNextDriver,
    'CASH_NOT_ANSWERED' => l10n.driverCashNotAnswered,
    'CASH_WITH_ANOTHER_DRIVER' => l10n.driverCashOtherDriver,
    'LICENSE_ALREADY_REGISTERED' => l10n.driverLicenceTaken,
    _ => failureMessage(context, failure),
  };
}

/// "4.80" as "4.8": the scores come as Decimal strings.
String driverScore(String decimal) {
  final value = double.tryParse(decimal);
  return value == null ? decimal : value.toStringAsFixed(1);
}

/// "You're offline" with Retry, when the app started offline or the
/// server doesn't answer (decision 9, decision 29). Nothing otherwise.
class DriverOfflineBanner extends ConsumerWidget {
  const DriverOfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = switch (ref.watch(sessionControllerProvider).value) {
      SessionAuthenticated(:final offline) => offline,
      _ => false,
    };
    final unreachable =
        ref.watch(serverStatusProvider) == ServerState.unreachable;
    return offline || unreachable
        ? const OfflineBanner()
        : const SizedBox.shrink();
  }
}

/// A card body while its data loads: two grey blocks (decision 82).
class DriverCardLoading extends StatelessWidget {
  const DriverCardLoading({super.key, this.dark = false, this.onWhite = false});

  final bool dark;

  /// On a card that stays white in the dark look too.
  final bool onWhite;

  @override
  Widget build(BuildContext context) => TroskyLoadingBlocks(
    label: AppLocalizations.of(context).driverLoading,
    count: 2,
    itemHeight: 20,
    radius: TroskyRadii.r8,
    padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
    color: onWhite
        ? TroskyColors.borderOnWhite
        : dark
        ? TroskyColors.whiteA12
        : TroskyColors.border,
  );
}

/// A card body after a failure: what went wrong and "Try again".
class DriverCardError extends StatelessWidget {
  const DriverCardError({
    super.key,
    required this.failure,
    required this.onRetry,
    this.dark = false,
    this.onWhite = false,
  });

  final AppFailure? failure;
  final VoidCallback onRetry;
  final bool dark;

  /// On a card that stays white in the dark look too.
  final bool onWhite;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TroskyInlineError(
      message: failure == null
          ? l10n.errorGeneric
          : driverFailureMessage(context, failure!),
      retryLabel: l10n.offlineRetry,
      onRetry: onRetry,
      dark: dark,
      onWhite: onWhite,
    );
  }
}

final NumberFormat _cedis = NumberFormat.currency(
  locale: 'en_GH',
  symbol: '₵',
  decimalDigits: 2,
);

/// A money string from the API ("186.00") as "₵186.00". Display only:
/// amounts are never computed from the parsed value.
String cedis(String amount) =>
    moneyText(_cedis.format(double.tryParse(amount) ?? 0));

/// "08:30" in the phone's time zone.
String clockTime(BuildContext context, DateTime at) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(at.toLocal()),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// "Wed 16 Dec · 08:30" in the phone's time zone.
String dayAndTime(BuildContext context, DateTime at) =>
    AppLocalizations.of(context).driverDateTime(
      DateFormat('E d MMM').format(at.toLocal()),
      clockTime(context, at),
    );
