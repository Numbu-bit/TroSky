// P-14 Rate your trip. Driver avatar + name on top, five-star picker,
// optional comment, submit. Rating is final after submit.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../trips/application/rate_banner_provider.dart';
import '../../trips/application/trip_details_providers.dart';
import '../domain/safety_args.dart';

class RateScreen extends ConsumerStatefulWidget {
  const RateScreen({super.key, required this.args});
  final RateArgs args;

  @override
  ConsumerState<RateScreen> createState() => _RateScreenState();
}

class _RateScreenState extends ConsumerState<RateScreen> {
  int _stars = 0;

  /// Optional stars for one side of the trip each.
  final Map<RateDetail, int> _details = {};
  final TextEditingController _comment = TextEditingController();
  bool _submitting = false;
  String? _failure;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryProvider)
          .emit(TelemetryEvent('rate_opened', {'from': widget.args.from}));
    });
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_stars == 0) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    final comment = _comment.text.trim().isEmpty ? null : _comment.text.trim();
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('rate_submitted', {
            'stars': _stars,
            'has_comment': comment != null,
            'details': _details.length,
          }),
        );
    final result = await ref
        .read(bookingRepositoryProvider)
        .rate(
          widget.args.booking.id,
          RateBookingRequest(
            score: _stars,
            comment: comment,
            safety: _details[RateDetail.safety],
            cleanliness: _details[RateDetail.cleanliness],
            professionalism: _details[RateDetail.driver],
            timeliness: _details[RateDetail.onTime],
          ),
        );
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case Ok():
        await _done(l10n.rateThanks);
      // Rated before, on another phone say: nothing left to do here.
      case Err(:final failure) when failure.code == 'ALREADY_RATED':
        await _done(l10n.rateAlready);
      case Err(:final failure):
        setState(() {
          _submitting = false;
          _failure = failure.code;
        });
    }
  }

  Future<void> _done(String message) async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await ref.read(rateBannerCacheProvider).rated(widget.args.booking.id);
    if (!mounted) return;
    ref.invalidate(rateBannerDismissalsProvider);
    messenger.showSnackBar(SnackBar(content: Text(message)));
    await navigator.maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The booking doesn't name the driver; its trip does.
    final driver = ref
        .watch(tripDetailsProvider(widget.args.booking.tripId))
        .value
        ?.driver
        ?.fullName
        ?.trim();
    final driverName = driver == null || driver.isEmpty
        ? l10n.rateDriverFallback
        : driver;
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(
          title: Text(l10n.rateTitle),
          backgroundColor: TroskyColors.surface,
          foregroundColor: TroskyColors.ink,
          elevation: 0,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: TroskyColors.background,
                    child: Text(
                      driverName.characters.first.toUpperCase(),
                      style: TroskyTypography.heading22ExtraBold.copyWith(
                        color: TroskyColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: TroskySpacing.s12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          driverName,
                          style: TroskyTypography.heading18Bold.copyWith(
                            color: TroskyColors.ink,
                          ),
                        ),
                        Text(
                          widget.args.booking.trip?.routeName ??
                              l10n.rateRouteFallback,
                          style: TroskyTypography.body12Regular.copyWith(
                            color: TroskyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: TroskySpacing.s24),
              Semantics(
                slider: true,
                value: l10n.rateStarsSemantic(_stars),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 1; i <= 5; i++)
                      IconButton(
                        iconSize: 44,
                        onPressed: () => setState(() => _stars = i),
                        icon: Icon(
                          i <= _stars ? Icons.star : Icons.star_border,
                          color: i <= _stars
                              ? TroskyColors.mtnYellow
                              : TroskyColors.textSecondary,
                        ),
                        tooltip: l10n.rateStarTooltip(i),
                      ),
                  ],
                ),
              ),
              if (_stars > 0) ...[
                const SizedBox(height: TroskySpacing.s16),
                Text(
                  l10n.rateDetailsLabel,
                  style: TroskyTypography.body14SemiBold.copyWith(
                    color: TroskyColors.ink,
                  ),
                ),
                for (final detail in RateDetail.values)
                  _DetailStars(
                    label: _detailLabel(l10n, detail),
                    stars: _details[detail] ?? 0,
                    // The same star again takes the answer back.
                    onPick: (stars) => setState(
                      () => _details[detail] == stars
                          ? _details.remove(detail)
                          : _details[detail] = stars,
                    ),
                  ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              TextField(
                controller: _comment,
                maxLength: 280,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: l10n.rateCommentHint,
                  border: const OutlineInputBorder(),
                ),
              ),
              if (_failure != null) ...[
                const SizedBox(height: TroskySpacing.s8),
                Text(
                  // The server closes the trip a little after it ends.
                  _failure == 'BOOKING_NOT_COMPLETED'
                      ? l10n.rateNotYet
                      : l10n.rateSubmitFailure,
                  style: TroskyTypography.body14Regular.copyWith(
                    color: TroskyColors.red,
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.rateSubmit,
                variant: TroskyButtonVariant.primary,
                onPressed: (_stars > 0 && !_submitting) ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The sides of a trip the backend keeps apart from the overall score.
enum RateDetail { safety, cleanliness, driver, onTime }

String _detailLabel(AppLocalizations l10n, RateDetail detail) =>
    switch (detail) {
      RateDetail.safety => l10n.rateDetailSafety,
      RateDetail.cleanliness => l10n.rateDetailCleanliness,
      RateDetail.driver => l10n.rateDetailDriver,
      RateDetail.onTime => l10n.rateDetailOnTime,
    };

class _DetailStars extends StatelessWidget {
  const _DetailStars({
    required this.label,
    required this.stars,
    required this.onPick,
  });

  final String label;
  final int stars;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          label,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                iconSize: 24,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: () => onPick(i),
                isSelected: i <= stars,
                icon: Icon(
                  i <= stars ? Icons.star : Icons.star_border,
                  color: i <= stars
                      ? TroskyColors.mtnYellow
                      : TroskyColors.textSecondary,
                ),
                tooltip: '$label, ${l10n.rateStarTooltip(i)}',
              ),
          ],
        ),
      ],
    );
  }
}
