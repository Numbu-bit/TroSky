// P-21 Profile (Account home), Figma P11: navy header with the avatar,
// name, phone and the Ghana Card status pill; the optional "Verify Ghana
// Card" card; then Account, Preferences, Payments and Support cards with
// the section title inside each, and Sign out.
//
// The avatar shows the profile photo when there is one, the initial
// otherwise; picking a photo comes in a later change.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_lock.dart';
import '../../../app/app_lock_gate.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../application/identity_providers.dart';
import '../domain/account_args.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _openedTracked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_openedTracked) return;
    _openedTracked = true;
    ref.read(telemetryProvider).emit(TelemetryEvent('profile_opened'));
  }

  void _trackSection(ProfileSection section) {
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('profile_section_tapped', {
            'section': profileSectionName(section),
          }),
        );
  }

  void _openGhanaCard() {
    _trackSection(ProfileSection.ghanaCard);
    context.pushNamed(AppRoute.ghanaCard.name);
  }

  Future<void> _confirmSignOut() async {
    final l10n = AppLocalizations.of(context);
    ref.read(telemetryProvider).emit(TelemetryEvent('profile_signout_tapped'));
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s20,
            TroskySpacing.s8,
            TroskySpacing.s20,
            TroskySpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.profileSignOutConfirmTitle,
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.profileSignOutConfirmBody,
                style: TroskyTypography.body14Regular,
              ),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.profileSignOut,
                variant: TroskyButtonVariant.danger,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
              const SizedBox(height: TroskySpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(false),
                child: Text(l10n.profileSignOutCancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(sessionControllerProvider.notifier).signOut();
  }

  /// Change password, change email and delete account, in one sheet.
  Future<void> _openPrivacySecurity() async {
    _trackSection(ProfileSection.privacySecurity);
    final l10n = AppLocalizations.of(context);
    final route = await showModalBottomSheet<AppRoute>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TroskySpacing.s20,
                0,
                TroskySpacing.s20,
                TroskySpacing.s8,
              ),
              child: Text(
                l10n.profileRowPrivacySecurity,
                style: TroskyTypography.heading18ExtraBold,
              ),
            ),
            _Row(
              icon: Icons.lock_outline,
              title: l10n.profileRowChangePassword,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.changePassword),
            ),
            _Row(
              icon: Icons.email_outlined,
              title: l10n.profileRowChangeEmail,
              divided: true,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.changeEmail),
            ),
            if (ref.read(appLockEnabledProvider))
              const DecoratedBox(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: TroskyColors.border)),
                ),
                child: AppLockSwitchTile(),
              ),
            _Row(
              icon: Icons.devices_outlined,
              title: l10n.devicesTitle,
              divided: true,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.devices),
            ),
            _Row(
              icon: Icons.delete_outline,
              title: l10n.profileDeleteAccount,
              danger: true,
              divided: true,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.deleteAccount),
            ),
            const SizedBox(height: TroskySpacing.s8),
          ],
        ),
      ),
    );
    if (route == null || !mounted) return;
    switch (route) {
      case AppRoute.changePassword:
        _trackSection(ProfileSection.changePassword);
        context.pushNamed(AppRoute.changePassword.name);
      case AppRoute.changeEmail:
        _trackSection(ProfileSection.changeEmail);
        context.pushNamed(AppRoute.changeEmail.name);
      case AppRoute.devices:
        _trackSection(ProfileSection.devices);
        context.pushNamed(AppRoute.devices.name);
      default:
        context.pushNamed(AppRoute.deleteAccount.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessionAsync = ref.watch(sessionControllerProvider);
    final user = switch (sessionAsync.value) {
      SessionAuthenticated(:final user) => user,
      _ => null,
    };
    final card = ghanaCardEnabled
        ? _cardStatus(ref.watch(ghanaCardStatusProvider), user)
        : null;
    return AnnotatedRegion(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        // No SafeArea on top: the navy header runs up behind the status
        // bar, as on the driver Profile, and pads itself below it.
        body: user == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Pinned like the driver Profile's, so nothing light
                  // ever scrolls under the status bar.
                  _Header(
                    key: const Key('profileHeader'),
                    user: user,
                    card: card,
                  ),
                  Expanded(
                    // The header bleeds to the edges; the rows keep clear
                    // of a side cutout in landscape.
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: RefreshIndicator(
                        onRefresh: () async {
                          ref.invalidate(ghanaCardStatusProvider);
                          final me = await ref
                              .read(userRepositoryProvider)
                              .getMe();
                          if (me case Ok(:final value)) {
                            await ref
                                .read(sessionControllerProvider.notifier)
                                .applyUpdatedUser(value);
                          }
                        },
                        child: ListView(
                          padding: const EdgeInsets.all(TroskySpacing.s14),
                          children: [
                            if (card != null &&
                                card.status != GhanaCardStatus.verified) ...[
                              _VerifyCard(
                                key: const Key('profileVerifyCard'),
                                card: card,
                                onTap: _openGhanaCard,
                              ),
                              const SizedBox(height: TroskySpacing.s12),
                            ],
                            _Section(
                              title: l10n.profileSectionAccount,
                              rows: [
                                _Row(
                                  icon: Icons.person_outline,
                                  title: l10n.profileRowPersonalInfo,
                                  onTap: () {
                                    _trackSection(ProfileSection.personalInfo);
                                    context.pushNamed(
                                      AppRoute.personalInfo.name,
                                    );
                                  },
                                ),
                                if (favouritesEnabled)
                                  _Row(
                                    icon: Icons.place_outlined,
                                    title: l10n.profileRowSavedAddresses,
                                    onTap: () {
                                      _trackSection(
                                        ProfileSection.savedAddresses,
                                      );
                                      context.pushNamed(
                                        AppRoute.favouriteRoutes.name,
                                      );
                                    },
                                  ),
                                _Row(
                                  icon: Icons.people_outline,
                                  title: l10n.profileRowTrustedContacts,
                                  onTap: () {
                                    _trackSection(
                                      ProfileSection.trustedContacts,
                                    );
                                    context.pushNamed(
                                      AppRoute.trustedContacts.name,
                                    );
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: TroskySpacing.s12),
                            _Section(
                              title: l10n.profileSectionPreferences,
                              rows: [
                                if (notificationsEnabled)
                                  _Row(
                                    icon: Icons.notifications_outlined,
                                    title: l10n.profileRowNotifications,
                                    onTap: () {
                                      _trackSection(
                                        ProfileSection.notifications,
                                      );
                                      context.pushNamed(
                                        AppRoute.notifications.name,
                                      );
                                    },
                                  ),
                                _Row(
                                  icon: Icons.shield_outlined,
                                  title: l10n.profileRowPrivacySecurity,
                                  onTap: _openPrivacySecurity,
                                ),
                                _Row(
                                  icon: Icons.language_outlined,
                                  title: l10n.profileRowLanguage,
                                  onTap: () {
                                    _trackSection(ProfileSection.language);
                                    context.pushNamed(AppRoute.language.name);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: TroskySpacing.s12),
                            _Section(
                              title: l10n.profileSectionPayments,
                              rows: [
                                _Row(
                                  icon: Icons.account_balance_wallet_outlined,
                                  title: l10n.profileRowPaymentMethods,
                                  onTap: () {
                                    _trackSection(
                                      ProfileSection.paymentMethods,
                                    );
                                    context.goNamed(AppRoute.wallet.name);
                                  },
                                ),
                                _Row(
                                  icon: Icons.receipt_long_outlined,
                                  title: l10n.profileRowTransactions,
                                  onTap: () {
                                    _trackSection(ProfileSection.transactions);
                                    context.goNamed(AppRoute.wallet.name);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: TroskySpacing.s12),
                            _Section(
                              title: l10n.profileSectionSupport,
                              rows: [
                                _Row(
                                  icon: Icons.help_outline,
                                  title: l10n.profileRowHelpCentre,
                                  onTap: () async {
                                    _trackSection(ProfileSection.helpCentre);
                                    await launchUrl(
                                      Uri.parse(
                                        ref.read(envProvider).helpCentreUrl,
                                      ),
                                    );
                                  },
                                ),
                                _Row(
                                  icon: Icons.flag_outlined,
                                  title: l10n.profileRowReportProblem,
                                  onTap: () {
                                    _trackSection(ProfileSection.reportProblem);
                                    ref
                                        .read(telemetryProvider)
                                        .emit(
                                          TelemetryEvent(
                                            'profile_report_problem_opened',
                                          ),
                                        );
                                    context.pushNamed(
                                      AppRoute.reportGeneral.name,
                                    );
                                  },
                                ),
                                _Row(
                                  icon: Icons.info_outline,
                                  title: l10n.profileRowAbout,
                                  onTap: () {
                                    _trackSection(ProfileSection.about);
                                    context.pushNamed(AppRoute.about.name);
                                  },
                                ),
                              ],
                            ),
                            const SizedBox(height: TroskySpacing.s12),
                            _SignOutButton(onPressed: _confirmSignOut),
                            const SizedBox(height: TroskySpacing.s24),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The Ghana Card status to show: the profile's own flag wins (it is the
/// account's truth); otherwise whatever the check says. Null while it
/// loads for the first time, so nothing flickers in.
GhanaCardStatusResponse? _cardStatus(
  AsyncValue<Result<GhanaCardStatusResponse>> value,
  UserResponse? user,
) {
  if (user?.profile?.ghanaCardVerified ?? false) {
    return const GhanaCardStatusResponse(status: GhanaCardStatus.verified);
  }
  return switch (value.value) {
    Ok(:final value) => value,
    // Offline or failing: still offer to verify.
    Err() => const GhanaCardStatusResponse.unverified(),
    null => null,
  };
}

/// `+233558214493` as `+233 55 821 4493`; anything else as it is.
String formatGhanaPhone(String e164) {
  if (e164.length == 13 && e164.startsWith('+233')) {
    return '+233 ${e164.substring(4, 6)} ${e164.substring(6, 9)} '
        '${e164.substring(9)}';
  }
  return e164;
}

/// P11's header: the avatar (with a green tick once the Ghana Card is
/// verified), the name, the phone and the Ghana Card pill.
class _Header extends StatelessWidget {
  const _Header({super.key, required this.user, required this.card});
  final UserResponse user;
  final GhanaCardStatusResponse? card;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trimmed = user.profile?.fullName.trim() ?? '';
    final name = trimmed.isEmpty ? l10n.profileAnonymousName : trimmed;
    final verified = card?.status == GhanaCardStatus.verified;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          MediaQuery.paddingOf(context).top + TroskySpacing.s8,
          TroskySpacing.s20,
          TroskySpacing.s24,
        ),
        child: Row(
          children: [
            _Avatar(
              name: name,
              photoUrl: user.profile?.avatarUrl,
              verified: verified,
              verifiedLabel: l10n.profileAvatarVerified,
            ),
            const SizedBox(width: TroskySpacing.s16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.heading20ExtraBold.copyWith(
                        color: TroskyColors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s2),
                  Text(
                    formatGhanaPhone(user.phoneNumber),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.whiteA55,
                    ),
                  ),
                  if (card case final card?) ...[
                    const SizedBox(height: TroskySpacing.s6),
                    _CardPill(status: card.status),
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

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.name,
    required this.photoUrl,
    required this.verified,
    required this.verifiedLabel,
  });

  final String name;
  final String? photoUrl;
  final bool verified;
  final String verifiedLabel;

  static const double _size = 68;

  @override
  Widget build(BuildContext context) {
    final initial = Text(
      name.characters.first.toUpperCase(),
      style: TroskyTypography.heading26ExtraBold.copyWith(
        color: TroskyColors.white,
      ),
    );
    final url = photoUrl;
    return Semantics(
      label: verified ? verifiedLabel : null,
      child: SizedBox(
        width: _size,
        height: _size,
        child: Stack(
          children: [
            Container(
              width: _size,
              height: _size,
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
              child: ExcludeSemantics(
                child: url == null || url.isEmpty
                    ? initial
                    : Image.network(
                        url,
                        width: _size,
                        height: _size,
                        fit: BoxFit.cover,
                        // A short-lived link that has expired, or no
                        // connection: the initial instead.
                        errorBuilder: (_, _, _) => initial,
                      ),
              ),
            ),
            if (verified)
              Positioned(
                right: 2,
                bottom: 2,
                child: Container(
                  key: const Key('profileVerifiedTick'),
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
                  child: TroskyIcons.check(color: TroskyColors.white, size: 8),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// P11's "Ghana Card Unverified" pill: 20 % tint, radius 8, a 6 px dot.
class _CardPill extends StatelessWidget {
  const _CardPill({required this.status});
  final GhanaCardStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (label, color, tint) = switch (status) {
      GhanaCardStatus.verified => (
        l10n.profileGhanaCardVerified,
        TroskyColors.green,
        TroskyColors.greenA20,
      ),
      GhanaCardStatus.pending => (
        l10n.profileGhanaCardPending,
        TroskyColors.amber,
        TroskyColors.amberA20,
      ),
      GhanaCardStatus.rejected => (
        l10n.profileGhanaCardRejected,
        TroskyColors.amber,
        TroskyColors.amberA20,
      ),
      GhanaCardStatus.unverified => (
        l10n.profileGhanaCardUnverified,
        TroskyColors.amber,
        TroskyColors.amberA20,
      ),
    };
    return Container(
      key: const Key('profileCardPill'),
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s8,
        vertical: TroskySpacing.s4,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(TroskyRadii.r8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: TroskySpacing.s5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TroskyTypography.body10Bold.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// P11's "Verify Ghana Card" card: white, radius 18, a 1.5 px dashed amber
/// border, the amber "Verify" pill. Under review it says so; after a
/// rejection it offers to try again.
class _VerifyCard extends StatelessWidget {
  const _VerifyCard({super.key, required this.card, required this.onTap});
  final GhanaCardStatusResponse card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (subtitle, action) = switch (card.status) {
      GhanaCardStatus.pending => (l10n.profileVerifyCardPendingBody, null),
      GhanaCardStatus.rejected => (
        l10n.profileVerifyCardRejectedBody,
        l10n.profileVerifyCardRetry,
      ),
      _ => (l10n.profileVerifyCardBody, l10n.profileVerifyCardAction),
    };
    final title = card.status == GhanaCardStatus.pending
        ? l10n.profileGhanaCardPending
        : l10n.profileVerifyCardTitle;
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: CustomPaint(
          foregroundPainter: const _DashedAmberBorder(),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s16,
              vertical: TroskySpacing.s12,
            ),
            decoration: BoxDecoration(
              color: TroskyColors.surface,
              borderRadius: BorderRadius.circular(TroskyRadii.r18),
              boxShadow: TroskyShadows.verifyCard,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.badge_outlined,
                  size: 24,
                  color: TroskyColors.amberDeep,
                ),
                const SizedBox(width: TroskySpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TroskyTypography.heading14Bold.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TroskyTypography.body11Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (action != null) ...[
                  const SizedBox(width: TroskySpacing.s8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TroskySpacing.s14,
                      vertical: TroskySpacing.s6,
                    ),
                    decoration: BoxDecoration(
                      color: TroskyColors.amber,
                      borderRadius: BorderRadius.circular(TroskyRadii.r20),
                    ),
                    child: Text(
                      action,
                      style: TroskyTypography.body12Bold.copyWith(
                        color: TroskyColors.ink,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// CSS `1.5px dashed var(--amber)` around radius 18.
class _DashedAmberBorder extends CustomPainter {
  const _DashedAmberBorder();

  @override
  void paint(Canvas canvas, Size size) {
    const width = TroskyBorders.w1p5;
    final rect = (Offset.zero & size).deflate(width / 2);
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          rect,
          const Radius.circular(TroskyRadii.r18 - width / 2),
        ),
      );
    canvas.drawPath(
      dashedPath(outline, const [width * 3, width * 3]),
      Paint()
        ..color = TroskyColors.amber
        ..style = PaintingStyle.stroke
        ..strokeWidth = width,
    );
  }

  @override
  bool shouldRepaint(_DashedAmberBorder oldDelegate) => false;
}

/// P11's section: a white card, radius 18, the title inside it.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});
  final String title;
  final List<_Row> rows;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r18),
        boxShadow: TroskyShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TroskySpacing.s14,
              TroskySpacing.s10,
              TroskySpacing.s14,
              TroskySpacing.s6,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: TroskyTypography.body10Bold.copyWith(
                  color: TroskyColors.textSecondary,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          for (final (index, row) in rows.indexed)
            index == 0 ? row : row.withDivider(),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.title,
    required this.onTap,
    this.divided = false,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool divided;
  final bool danger;

  _Row withDivider() => _Row(
    icon: icon,
    title: title,
    onTap: onTap,
    divided: true,
    danger: danger,
  );

  @override
  Widget build(BuildContext context) {
    final color = danger ? TroskyColors.red : TroskyColors.textPrimary;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? const Border(top: BorderSide(color: TroskyColors.border))
            : null,
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s14,
              vertical: TroskySpacing.s11,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Icon(
                    icon,
                    size: 20,
                    color: danger ? TroskyColors.red : TroskyColors.navySlate,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s10),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body13Regular.copyWith(
                      color: color,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: TroskyColors.chevron,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// P11's Sign Out: 50 px, radius 16, red at 6 % with a 15 % red border.
class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: 50,
      child: TextButton(
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: TroskyColors.red,
          backgroundColor: TroskyColors.redA06,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TroskyRadii.r16),
            side: const BorderSide(color: TroskyColors.redA15),
          ),
          textStyle: TroskyTypography.body14SemiBold,
        ),
        child: Text(l10n.profileSignOut),
      ),
    );
  }
}
