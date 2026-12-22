import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/feature_flag_providers.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../../passenger/safety/domain/safety_args.dart';

/// The driver's SOS (decision 66): opens the same hold-to-send screen the
/// passenger has (P-12), on [tripId] when a trip is under way. Hidden in
/// builds without `SOS_ENABLED`.
class DriverSosButton extends ConsumerWidget {
  const DriverSosButton({super.key, required this.from, this.tripId});

  /// `home` or `trip`, for analytics.
  final String from;
  final String? tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sosEnabledProvider)) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return TroskySosButton(
      label: l10n.homeSos,
      semanticsLabel: l10n.homeSosLabel,
      onPressed: () {
        ref
            .read(telemetryProvider)
            .emit(TelemetryEvent('driver_sos_tapped', {'from': from}));
        context.pushNamed(
          AppRoute.sosAlert.name,
          extra: SosArgs(tripId: tripId, driver: true),
        );
      },
    );
  }
}
