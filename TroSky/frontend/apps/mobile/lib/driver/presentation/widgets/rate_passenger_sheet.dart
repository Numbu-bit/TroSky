import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import 'driver_widgets.dart';

/// Rates whoever booked [passenger]'s seat, 1 to 5, with an optional
/// comment (decision 92). True once the server has it. The passenger isn't
/// told; drivers see their average on booking requests.
Future<bool> showRatePassengerSheet(
  BuildContext context, {
  required String tripId,
  required ManifestEntryResponse passenger,
}) async =>
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: TroskyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r24),
        ),
      ),
      builder: (context) =>
          RatePassengerSheet(tripId: tripId, passenger: passenger),
    ) ??
    false;

class RatePassengerSheet extends ConsumerStatefulWidget {
  const RatePassengerSheet({
    super.key,
    required this.tripId,
    required this.passenger,
  });

  final String tripId;
  final ManifestEntryResponse passenger;

  @override
  ConsumerState<RatePassengerSheet> createState() => _RatePassengerSheetState();
}

class _RatePassengerSheetState extends ConsumerState<RatePassengerSheet> {
  final _comment = TextEditingController();
  int _stars = 0;
  bool _busy = false;
  AppFailure? _failure;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _failure = null;
    });
    final comment = _comment.text.trim();
    final result = await ref
        .read(driverTripRepositoryProvider)
        .ratePassenger(
          widget.tripId,
          widget.passenger.bookingId!,
          RatePassengerRequest(
            score: _stars,
            comment: comment.isEmpty ? null : comment,
          ),
        );
    if (!mounted) return;
    final failure = result.failureOrNull;
    // Rated already, from another phone say: there is nothing left to do.
    final done = failure == null || failure.code == 'ALREADY_RATED';
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_passenger_rated', {'ok': done}));
    if (done) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _failure = failure;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          TroskySpacing.s12,
          TroskySpacing.s20,
          TroskySpacing.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Center(child: TroskySheetHandle()),
            const SizedBox(height: TroskySpacing.s16),
            Semantics(
              header: true,
              child: Text(
                l10n.driverRatePassengerNamed(
                  widget.passenger.passengerFullName,
                ),
                style: TroskyTypography.heading22ExtraBold.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s6),
            Text(
              l10n.driverRatePassengerBody,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 5; i++)
                  Flexible(
                    child: IconButton(
                      iconSize: 44,
                      padding: EdgeInsets.zero,
                      isSelected: i <= _stars,
                      onPressed: _busy
                          ? null
                          : () => setState(() => _stars = i),
                      icon: Icon(
                        i <= _stars ? Icons.star : Icons.star_border,
                        color: i <= _stars
                            ? TroskyColors.mtnYellow
                            : TroskyColors.textSecondary,
                      ),
                      tooltip: l10n.rateStarTooltip(i),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: TroskySpacing.s12),
            TextField(
              controller: _comment,
              enabled: !_busy,
              maxLength: 280,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: l10n.driverRatePassengerHint,
              ),
            ),
            if (_failure case final failure?) ...[
              const SizedBox(height: TroskySpacing.s8),
              Semantics(
                liveRegion: true,
                child: Text(
                  failure.code == 'BOOKING_NOT_COMPLETED'
                      ? l10n.driverRatePassengerNotYet
                      : driverFailureMessage(context, failure),
                  style: TroskyTypography.body13Medium.copyWith(
                    color: TroskyColors.textRed,
                  ),
                ),
              ),
            ],
            const SizedBox(height: TroskySpacing.s12),
            TroskyButton(
              label: l10n.driverRatePassengerSend,
              variant: TroskyButtonVariant.primary,
              loading: _busy,
              onPressed: _stars == 0 || _busy ? null : _submit,
            ),
          ],
        ),
      ),
    );
  }
}
