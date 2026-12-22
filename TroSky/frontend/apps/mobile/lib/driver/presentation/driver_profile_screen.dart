import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/appearance.dart';
import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/account/domain/account_args.dart';
import '../../passenger/account/presentation/widgets/profile_menu.dart';
import '../../passenger/notifications/application/notifications_providers.dart';
import '../../app/feature_flag_providers.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_widgets.dart';

/// Profile tab (Figma D5, "Driver Profile / Verification"): who the driver
/// is, their ratings, licence, documents and vehicle; then the same
/// Account, Preferences and Support cards as the passenger Profile (P11):
/// personal info, trusted contacts, notifications, privacy & security
/// (password, email, app lock, devices, delete account), language, help,
/// report a problem and About; sign out. Each D5 card loads on its own,
/// so one failing call doesn't blank the screen.
class DriverProfileScreen extends ConsumerStatefulWidget {
  const DriverProfileScreen({super.key});

  @override
  ConsumerState<DriverProfileScreen> createState() =>
      _DriverProfileScreenState();
}

class _DriverProfileScreenState extends ConsumerState<DriverProfileScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_profile_opened'));
  }

  void _track(ProfileSection section) => ref
      .read(telemetryProvider)
      .emit(
        TelemetryEvent('driver_profile_section_tapped', {
          'section': profileSectionName(section),
        }),
      );

  void _open(ProfileSection section, AppRoute route) {
    _track(section);
    context.pushNamed(route.name);
  }

  Future<void> _openPrivacySecurity() async {
    _track(ProfileSection.privacySecurity);
    final route = await showPrivacySecuritySheet(
      context,
      appLockFrom: 'driver_profile',
    );
    if (route == null || !mounted) return;
    final section = switch (route) {
      AppRoute.changePassword => ProfileSection.changePassword,
      AppRoute.changeEmail => ProfileSection.changeEmail,
      AppRoute.changePhone => ProfileSection.changePhone,
      AppRoute.devices => ProfileSection.devices,
      _ => null,
    };
    if (section != null) _track(section);
    context.pushNamed(route.name);
  }

  Future<void> _confirmSignOut() async {
    final l10n = AppLocalizations.of(context);
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_profile_signout_tapped'));
    final confirmed = await confirmSignOutSheet(
      context,
      body: l10n.driverProfileSignOutBody,
    );
    if (!confirmed || !mounted) return;
    await ref.read(sessionControllerProvider.notifier).signOut();
    if (mounted) context.goNamed(AppRoute.signIn.name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(driverProfileProvider);
    final me = profile.value?.valueOrNull;
    final photoUrl = switch (ref.watch(sessionControllerProvider).value) {
      SessionAuthenticated(:final user) => user.profile?.avatarUrl,
      _ => null,
    };
    final accountOn = ref.watch(accountEnabledProvider);
    final notificationsOn = ref.watch(notificationsEnabledProvider);
    final reportOn = ref.watch(reportEnabledProvider);
    final unread = notificationsOn
        ? switch (ref.watch(unreadCountProvider)) {
            AsyncData(value: Ok(:final value)) => value.unreadCount,
            _ => 0,
          }
        : 0;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(me: me, photoUrl: photoUrl),
            Expanded(
              child: RefreshIndicator(
                color: TroskyColors.green,
                onRefresh: () async {
                  ref
                    ..invalidate(driverProfileProvider)
                    ..invalidate(driverRatingProvider)
                    ..invalidate(driverPerformanceProvider)
                    ..invalidate(driverDocumentsProvider)
                    ..invalidate(driverAssignmentsProvider)
                    ..invalidate(unreadCountProvider);
                  await ref.read(driverProfileProvider.future);
                },
                child: ListView(
                  padding: const EdgeInsets.all(TroskySpacing.s14),
                  children: [
                    const _RatingsCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _PerformanceCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _LicenceCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _DocumentsCard(),
                    const SizedBox(height: TroskySpacing.s12),
                    const _VehicleCard(),
                    if (accountOn) ...[
                      const SizedBox(height: TroskySpacing.s12),
                      ProfileMenuSection(
                        key: const Key('driverProfileAccount'),
                        title: l10n.profileSectionAccount,
                        rows: [
                          ProfileMenuRow(
                            icon: Icons.person_outline,
                            title: l10n.profileRowPersonalInfo,
                            onTap: () => _open(
                              ProfileSection.personalInfo,
                              AppRoute.personalInfo,
                            ),
                          ),
                          ProfileMenuRow(
                            icon: Icons.people_outline,
                            title: l10n.profileRowTrustedContacts,
                            onTap: () => _open(
                              ProfileSection.trustedContacts,
                              AppRoute.trustedContacts,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (notificationsOn || accountOn) ...[
                      const SizedBox(height: TroskySpacing.s12),
                      ProfileMenuSection(
                        key: const Key('driverProfilePreferences'),
                        title: l10n.profileSectionPreferences,
                        rows: [
                          if (notificationsOn)
                            ProfileMenuRow(
                              key: const Key('driverProfileNotifications'),
                              icon: Icons.notifications_outlined,
                              title: l10n.profileRowNotifications,
                              badgeSemantics: l10n.homeBellSemantics,
                              badge: unread,
                              onTap: () => _open(
                                ProfileSection.notifications,
                                AppRoute.notifications,
                              ),
                            ),
                          if (accountOn) ...[
                            ProfileMenuRow(
                              icon: Icons.shield_outlined,
                              title: l10n.profileRowPrivacySecurity,
                              onTap: _openPrivacySecurity,
                            ),
                            if (ref.watch(darkModeEnabledProvider))
                              ProfileMenuRow(
                                icon: Icons.dark_mode_outlined,
                                title: l10n.appearanceTitle,
                                onTap: () =>
                                    unawaited(showAppearanceSheet(context)),
                              ),
                            ProfileMenuRow(
                              icon: Icons.language_outlined,
                              title: l10n.profileRowLanguage,
                              onTap: () => _open(
                                ProfileSection.language,
                                AppRoute.language,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                    const SizedBox(height: TroskySpacing.s12),
                    ProfileMenuSection(
                      key: const Key('driverProfileSupport'),
                      title: l10n.profileSectionSupport,
                      rows: [
                        ProfileMenuRow(
                          icon: Icons.help_outline,
                          title: l10n.profileRowHelpCentre,
                          onTap: () async {
                            _track(ProfileSection.helpCentre);
                            await launchUrl(
                              Uri.parse(ref.read(envProvider).helpCentreUrl),
                            );
                          },
                        ),
                        if (reportOn)
                          ProfileMenuRow(
                            icon: Icons.flag_outlined,
                            title: l10n.profileRowReportProblem,
                            onTap: () => _open(
                              ProfileSection.reportProblem,
                              AppRoute.reportGeneral,
                            ),
                          ),
                        if (accountOn)
                          ProfileMenuRow(
                            icon: Icons.info_outline,
                            title: l10n.profileRowAbout,
                            onTap: () =>
                                _open(ProfileSection.about, AppRoute.about),
                          ),
                      ],
                    ),
                    const SizedBox(height: TroskySpacing.s16),
                    ProfileSignOutButton(onPressed: _confirmSignOut),
                    const SizedBox(height: TroskySpacing.s24),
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
  const _Header({required this.me, required this.photoUrl});

  final DriverResponse? me;

  /// The photo set in Personal information, if any; else the initial.
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = me?.fullName?.trim();
    final shown = name == null || name.isEmpty ? l10n.driverFallbackName : name;
    final initial = Text(
      shown.characters.first.toUpperCase(),
      style: TroskyTypography.heading26ExtraBold.copyWith(
        color: TroskyColors.white,
      ),
    );
    final url = photoUrl;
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
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: TroskyColors.whiteA12,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: TroskyColors.whiteA20,
                          width: TroskyBorders.w2,
                        ),
                      ),
                      child: url == null || url.isEmpty
                          ? initial
                          : Image.network(
                              url,
                              width: 64,
                              height: 64,
                              fit: BoxFit.cover,
                              // An expired link or no connection: the
                              // initial instead.
                              errorBuilder: (_, _, _) => initial,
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
                        driverScore(average),
                        style: TroskyTypography.heading42ExtraBoldH100.copyWith(
                          color: TroskyColors.amber,
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s2),
                      Text(
                        l10n.driverProfileOverall,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                      Text(
                        l10n.driverProfileRatingCount(rating.ratingCount),
                        style: TroskyTypography.body12Regular.copyWith(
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

/// "Last 30 days": how many requests the driver accepted, and how many
/// trips they gave back (decision 92).
class _PerformanceCard extends ConsumerWidget {
  const _PerformanceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DriverCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DriverCardTitle(l10n.driverPerformanceTitle),
          const SizedBox(height: TroskySpacing.s14),
          _cardBody(
            ref.watch(driverPerformanceProvider),
            () => ref.invalidate(driverPerformanceProvider),
            (performance) {
              final accepted = performance.acceptanceRate;
              final cancelled = performance.cancellationRate;
              if (accepted == null && cancelled == null) {
                return _emptyLine(l10n.driverPerformanceNone);
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (accepted != null)
                    Expanded(
                      child: _Rate(
                        percent: accepted,
                        label: l10n.driverPerformanceAccepted,
                        detail: l10n.driverPerformanceAcceptedOf(
                          performance.requestsAccepted,
                          performance.requestsReceived,
                        ),
                      ),
                    ),
                  if (accepted != null && cancelled != null)
                    const SizedBox(width: TroskySpacing.s16),
                  if (cancelled != null)
                    Expanded(
                      child: _Rate(
                        percent: cancelled,
                        label: l10n.driverPerformanceCancelled,
                        detail: l10n.driverPerformanceCancelledOf(
                          performance.tripsCancelled,
                          performance.tripsAccepted,
                        ),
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

class _Rate extends StatelessWidget {
  const _Rate({
    required this.percent,
    required this.label,
    required this.detail,
  });

  final int percent;
  final String label;
  final String detail;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppLocalizations.of(context).driverPerformancePercent(percent),
          style: TroskyTypography.heading24ExtraBold.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        Text(
          label,
          style: TroskyTypography.body13Medium.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        Text(
          detail,
          style: TroskyTypography.body12Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      ],
    ),
  );
}

class _RatingBar extends StatelessWidget {
  const _RatingBar({required this.label, required this.score});

  final String label;
  final String score;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = driverScore(score);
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
                    Positioned.fill(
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
              color: TroskyColors.textPrimary,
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
          : Border(top: BorderSide(color: TroskyColors.border)),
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
                  foregroundColor: TroskyColors.textGreen,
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
            : Border(top: BorderSide(color: TroskyColors.border)),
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
