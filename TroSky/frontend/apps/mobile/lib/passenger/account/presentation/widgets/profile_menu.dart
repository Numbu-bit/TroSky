// The pieces both Profiles share (P11): the white section card with its
// title inside, the icon row, the Privacy & security sheet, the Sign out
// button and its confirmation. The passenger Profile and the driver
// Profile build from these, so the two look and behave the same.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../../app/app_lock.dart';
import '../../../../app/app_lock_gate.dart';
import '../../../../app/routes.dart';
import '../../../../l10n/app_localizations.dart';

/// P11's section: a white card, radius 18, the title inside it.
class ProfileMenuSection extends StatelessWidget {
  const ProfileMenuSection({
    super.key,
    required this.title,
    required this.rows,
  });

  final String title;
  final List<ProfileMenuRow> rows;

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

/// One P11 row: icon, title, an optional count badge, chevron. 48 px
/// at least, so it is an easy tap.
class ProfileMenuRow extends StatelessWidget {
  const ProfileMenuRow({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.badge,
    this.divided = false,
    this.danger = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  /// A red count at the row's end (unread notifications); hidden at 0.
  final int? badge;
  final bool divided;
  final bool danger;

  ProfileMenuRow withDivider() => ProfileMenuRow(
    key: key,
    icon: icon,
    title: title,
    onTap: onTap,
    badge: badge,
    divided: true,
    danger: danger,
  );

  @override
  Widget build(BuildContext context) {
    final color = danger ? TroskyColors.red : TroskyColors.textPrimary;
    final count = badge ?? 0;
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
                if (count > 0) ...[
                  const SizedBox(width: TroskySpacing.s8),
                  ProfileCountBadge(count: count),
                ],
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

/// The red unread count, as on the Home bell: "99+" past 99.
class ProfileCountBadge extends StatelessWidget {
  const ProfileCountBadge({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: TroskyColors.red,
        borderRadius: BorderRadius.circular(9),
      ),
      child: Text(
        count > 99 ? '99+' : '$count',
        style: TroskyTypography.body10Bold.copyWith(color: TroskyColors.white),
      ),
    );
  }
}

/// Change password, change email, app lock, devices and delete account,
/// in one sheet. Returns the screen picked, or null. [appLockFrom] tells
/// telemetry which Profile the app lock switch was on.
Future<AppRoute?> showPrivacySecuritySheet(
  BuildContext context, {
  required String appLockFrom,
}) {
  final l10n = AppLocalizations.of(context);
  final lockOn = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(appLockEnabledProvider);
  return showModalBottomSheet<AppRoute>(
    context: context,
    backgroundColor: TroskyColors.surface,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (sheetCtx) => SafeArea(
      child: SingleChildScrollView(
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
            ProfileMenuRow(
              icon: Icons.lock_outline,
              title: l10n.profileRowChangePassword,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.changePassword),
            ),
            ProfileMenuRow(
              icon: Icons.email_outlined,
              title: l10n.profileRowChangeEmail,
              divided: true,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.changeEmail),
            ),
            if (lockOn)
              DecoratedBox(
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: TroskyColors.border)),
                ),
                child: AppLockSwitchTile(from: appLockFrom),
              ),
            ProfileMenuRow(
              icon: Icons.devices_outlined,
              title: l10n.devicesTitle,
              divided: true,
              onTap: () => Navigator.of(sheetCtx).pop(AppRoute.devices),
            ),
            ProfileMenuRow(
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
    ),
  );
}

/// "Sign out of TroSky?" with Sign out and Cancel. True to sign out.
/// [body] replaces the usual line (the driver's says they go offline).
Future<bool> confirmSignOutSheet(BuildContext context, {String? body}) async {
  final l10n = AppLocalizations.of(context);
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
              body ?? l10n.profileSignOutConfirmBody,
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
  return confirmed ?? false;
}

/// P11's Sign Out: 50 px, radius 16, red at 6 % with a 15 % red border.
class ProfileSignOutButton extends StatelessWidget {
  const ProfileSignOutButton({super.key, required this.onPressed});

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
