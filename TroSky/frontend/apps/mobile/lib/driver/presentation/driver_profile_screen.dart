import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/app_lock.dart';
import '../../app/app_lock_gate.dart';
import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_providers.dart';
import 'driver_onboarding_screen.dart';
import 'widgets/driver_widgets.dart';

/// Profile tab (Figma D5, "Driver Profile / Verification"): who the driver
/// is, their ratings, licence, documents and vehicle; sign out. Each card
/// loads on its own, so one failing call doesn't blank the screen.
class DriverProfileScreen extends ConsumerWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(driverProfileProvider);
    final me = profile.value?.valueOrNull;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(me: me),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: () async {
                  ref
                    ..invalidate(driverProfileProvider)
                    ..invalidate(driverRatingProvider)
                    ..invalidate(driverDocumentsProvider)
                    ..invalidate(driverAssignmentsProvider);
                  await ref.read(driverProfileProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    const _RatingsCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _LicenceCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _DocumentsCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _VehicleCard(),
                    if (ref.watch(appLockEnabledProvider)) ...[
                      const SizedBox(height: TroskySpacing.s12),
                      const DriverCard(
                        padding: EdgeInsets.symmetric(
                          vertical: TroskySpacing.s4,
                        ),
                        child: AppLockSwitchTile(from: 'driver_profile'),
                      ),
                    ],
                    const SizedBox(height: TroskySpacing.s16),
                    DriverSignOutLink(
                      onSignedOut: () => context.goNamed(AppRoute.signIn.name),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// D5's header: avatar with a green tick once approved, name, phone and
/// the "Verified driver" chip.
class _Header extends StatelessWidget {
  const _Header({required this.me});

  final DriverResponse? me;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = me?.fullName?.trim();
    final shown = name == null || name.isEmpty ? l10n.driverFallbackName : name;
    final initial = shown.characters.first.toUpperCase();
    final approved = me?.status == ApprovalStatus.approved;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TroskySpacing.s18,
          MediaQuery.paddingOf(context).top + TroskySpacing.s8,
          TroskySpacing.s18,
          TroskySpacing.s24,
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: SizedBox(
                width: 64,
                height: 64,
                child: Stack(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: TroskyColors.whiteA12,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: TroskyColors.whiteA20,
                          width: TroskyBorders.w2,
                        ),
                      ),
                      child: Text(
                        initial,
                        style: TroskyTypography.heading26ExtraBold.copyWith(
                          color: TroskyColors.white,
                        ),
                      ),
                    ),
                    if (approved)
                      Positioned(
                        right: 2,
                        bottom: 2,
                        child: Container(
                          width: 18,
                          height: 18,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: TroskyColors.green,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: TroskyColors.white,
                              width: TroskyBorders.w2,
                            ),
                          ),
                          child: TroskyIcons.check(
                            color: TroskyColors.white,
                            size: 10,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: TroskySpacing.s14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      shown,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.heading19ExtraBold.copyWith(
                        color: TroskyColors.white,
                      ),
                    ),
                  ),
                  if (me?.phoneNumber case final phone?) ...[
                    const SizedBox(height: TroskySpacing.s2),
                    Text(
                      phone,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.whiteA50,
                      ),
                    ),
                  ],
                  if (approved) ...[
                    const SizedBox(height: TroskySpacing.s4),
                    TroskyStatusChip(
                      label: l10n.driverProfileVerified,
                      tone: TroskyTagTone.green,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loading, failure or [data]: the four states of one card.
Widget _cardBody<T>(
  AsyncValue<Result<T>> value,
  VoidCallback onRetry,
  Widget Function(T data) data,
) {
  final result = value.value;
  if (value.isLoading && result == null) return const DriverCardLoading();
  return switch (result) {
    Ok(:final value) => data(value),
    Err(:final failure) => DriverCardError(failure: failure, onRetry: onRetry),
    null => DriverCardError(failure: null, onRetry: onRetry),
  };
}

Widget _emptyLine(String text) => Text(
  text,
  style: TroskyTypography.body13Regular.copyWith(
    color: TroskyColors.textSecondary,
  ),
);

/// "Driver ratings": the overall score and one bar per aspect.
class _RatingsCard extends ConsumerWidget {
  const _RatingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverCardTitle(l10n.driverProfileRatings),
          const SizedBox(height: TroskySpacing.s14),
          _cardBody(
            ref.watch(driverRatingProvider),
            () => ref.invalidate(driverRatingProvider),
            (rating) {
              final average = rating.averageScore;
              if (average == null || rating.ratingCount == 0) {
                return _emptyLine(l10n.driverProfileNoRatings);
              }
              final aspects = [
                (l10n.driverProfileSafety, rating.safetyAverage),
                (l10n.driverProfileCleanliness, rating.cleanlinessAverage),
                (
                  l10n.driverProfileProfessionalism,
                  rating.professionalismAverage,
                ),
                (l10n.driverProfileTimeliness, rating.timelinessAverage),
              ];
              return Row(
                children: [
                  Column(
                    children: [
                      Text(
                        _score(average),
                        style: TroskyTypography.heading42ExtraBoldH100.copyWith(
                          color: TroskyColors.amber,
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s2),
                      Text(
                        l10n.driverProfileOverall,
                        style: TroskyTypography.body11Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                      Text(
                        l10n.driverProfileRatingCount(rating.ratingCount),
                        style: TroskyTypography.body11Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: TroskySpacing.s20),
                  Expanded(
                    child: Column(
                      children: [
                        for (final (label, score) in aspects)
                          if (score != null)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: TroskySpacing.s4,
                              ),
                              child: _RatingBar(label: label, score: score),
                            ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

/// "4.80" as "4.8": the scores come as Decimal strings.
String _score(String decimal) {
  final value = double.tryParse(decimal);
  return value == null ? decimal : value.toStringAsFixed(1);
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.label, required this.score});

  final String label;
  final String score;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = _score(score);
    final fraction = ((double.tryParse(score) ?? 0) / 5).clamp(0.0, 1.0);
    return Semantics(
      label: l10n.driverProfileRatingBar(label, shown),
      excludeSemantics: true,
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          Expanded(
            flex: 6,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(TroskyRadii.r3),
              child: SizedBox(
                height: 6,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: ColoredBox(color: TroskyColors.border),
                    ),
                    FractionallySizedBox(
                      widthFactor: fraction,
                      heightFactor: 1,
                      child: const ColoredBox(color: TroskyColors.amber),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: TroskySpacing.s8),
          Text(
            shown,
            style: TroskyTypography.body12Bold.copyWith(
              color: TroskyColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// Label on the left, value on the right, a hairline between rows (D5).
class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.first = false});

  final String label;
  final Widget value;
  final bool first;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
    decoration: BoxDecoration(
      border: first
          ? null
          : const Border(top: BorderSide(color: TroskyColors.border)),
    ),
    child: Row(
      children: [
        Text(
          label,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
        const SizedBox(width: TroskySpacing.s12),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: value),
        ),
      ],
    ),
  );
}

Widget _value(String text) => Text(
  text,
  textAlign: TextAlign.end,
  style: TroskyTypography.body13SemiBold.copyWith(
    color: TroskyColors.textPrimary,
  ),
);

class _LicenceCard extends ConsumerWidget {
  const _LicenceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        TroskySpacing.s14,
        TroskySpacing.s16,
        TroskySpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverCardTitle(l10n.driverProfileLicence),
          const SizedBox(height: TroskySpacing.s8),
          _cardBody(
            ref.watch(driverProfileProvider),
            () => ref.invalidate(driverProfileProvider),
            (me) => Column(
              children: [
                _Row(
                  first: true,
                  label: l10n.driverLicenceNumber,
                  value: _value(me.licenseNumber),
                ),
                _Row(
                  label: l10n.driverLicenceExpiry,
                  value: _value(DateFormat.yMMMd().format(me.licenseExpiry)),
                ),
                if (me.licenseClass case final c?)
                  _Row(label: l10n.driverProfileLicenceClass, value: _value(c)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentsCard extends ConsumerWidget {
  const _DocumentsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        TroskySpacing.s14,
        TroskySpacing.s16,
        TroskySpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverCardTitle(l10n.driverProfileDocuments),
          const SizedBox(height: TroskySpacing.s8),
          _cardBody(
            ref.watch(driverDocumentsProvider),
            () => ref.invalidate(driverDocumentsProvider),
            (docs) => docs.isEmpty
                ? Padding(
                    padding: const EdgeInsets.only(bottom: TroskySpacing.s8),
                    child: _emptyLine(l10n.driverProfileNoDocuments),
                  )
                : Column(
                    children: [
                      for (final (i, doc) in docs.indexed)
                        _DocumentRow(doc: doc, first: i == 0),
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s6),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('driverProfileManageDocuments'),
                onPressed: () =>
                    context.pushNamed(AppRoute.driverDocuments.name),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: TroskyColors.green,
                ),
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: Text(l10n.driverProfileManageDocuments),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow({required this.doc, required this.first});

  final VehicleDocumentResponse doc;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = switch (doc.documentType) {
      DocumentType.driverLicense => l10n.driverDocLicence,
      DocumentType.profilePhoto => l10n.driverDocPhoto,
      DocumentType.ghanaCard => l10n.driverDocGhanaCard,
      DocumentType.policeReport => l10n.driverDocPolice,
      DocumentType.vehicleInsurance => l10n.driverDocInsurance,
      DocumentType.vehicleRegistration => l10n.driverDocRegistration,
      DocumentType.roadworthinessCertificate => l10n.driverDocRoadworthy,
      DocumentType.other => l10n.driverDocOther,
    };
    final (label, tone) = switch (doc.status) {
      DocumentStatus.approved => (l10n.driverDocApproved, TroskyTagTone.green),
      DocumentStatus.pending || DocumentStatus.underReview => (
        l10n.driverDocPending,
        TroskyTagTone.amber,
      ),
      DocumentStatus.rejected => (l10n.driverDocRejected, TroskyTagTone.red),
      DocumentStatus.expired => (l10n.driverDocExpired, TroskyTagTone.red),
    };
    return Container(
      padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s10),
      decoration: BoxDecoration(
        border: first
            ? null
            : const Border(top: BorderSide(color: TroskyColors.border)),
      ),
      child: MergeSemantics(
        child: Row(
          children: [
            TroskyIcons.document(color: TroskyColors.textSecondary),
            const SizedBox(width: TroskySpacing.s12),
            Expanded(
              child: Text(
                name,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: TroskySpacing.s8),
            TroskyStatusChip(label: label, tone: tone),
          ],
        ),
      ),
    );
  }
}

class _VehicleCard extends ConsumerWidget {
  const _VehicleCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        TroskySpacing.s14,
        TroskySpacing.s16,
        TroskySpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverCardTitle(l10n.driverProfileVehicle),
          const SizedBox(height: TroskySpacing.s8),
          _cardBody(
            ref.watch(driverAssignmentsProvider),
            () => ref.invalidate(driverAssignmentsProvider),
            (assignments) {
              final vehicle = assignments
                  .where((a) => a.isActive && a.vehicle != null)
                  .firstOrNull
                  ?.vehicle;
              if (vehicle == null) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: TroskySpacing.s8),
                  child: _emptyLine(l10n.driverProfileNoVehicle),
                );
              }
              final type = switch (vehicle.vehicleType) {
                VehicleType.bus => l10n.driverVehicleBus,
                VehicleType.minibus => l10n.driverVehicleMinibus,
                VehicleType.shuttle => l10n.driverVehicleShuttle,
                VehicleType.sedan => l10n.driverVehicleSedan,
                VehicleType.other => l10n.driverVehicleOther,
              };
              final (statusLabel, statusTone) = switch (vehicle.status) {
                ApprovalStatus.approved => (
                  l10n.driverDocApproved,
                  TroskyTagTone.green,
                ),
                ApprovalStatus.pending || ApprovalStatus.underReview => (
                  l10n.driverDocPending,
                  TroskyTagTone.amber,
                ),
                ApprovalStatus.rejected => (
                  l10n.driverDocRejected,
                  TroskyTagTone.red,
                ),
                ApprovalStatus.suspended => (
                  l10n.driverVehicleSuspended,
                  TroskyTagTone.red,
                ),
                ApprovalStatus.expired => (
                  l10n.driverDocExpired,
                  TroskyTagTone.red,
                ),
              };
              return Column(
                children: [
                  _Row(
                    first: true,
                    label: l10n.driverProfileVehicle,
                    value: _value([?vehicle.makeModel, type].join(' ')),
                  ),
                  _Row(
                    label: l10n.driverProfilePlate,
                    value: _value(vehicle.registrationNumber),
                  ),
                  _Row(
                    label: l10n.driverProfileCapacity,
                    value: _value(
                      l10n.driverProfileCapacityValue(vehicle.capacity),
                    ),
                  ),
                  _Row(
                    label: l10n.driverProfileStatus,
                    value: TroskyStatusChip(
                      label: statusLabel,
                      tone: statusTone,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
