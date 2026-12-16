import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_providers.dart';
import 'driver_onboarding_screen.dart';
import 'widgets/driver_widgets.dart';

/// Profile tab: who the driver is and their licence; sign out.
/// Derived from Profile (Figma P11) with the driver's navy header.
class DriverProfileScreen extends ConsumerWidget {
  const DriverProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(driverProfileProvider);
    final result = profile.value;
    final me = result?.valueOrNull;
    final Widget details;
    if (profile.isLoading && result == null) {
      details = const DriverCardLoading();
    } else if (me == null) {
      details = DriverCardError(
        failure: result?.failureOrNull,
        onRetry: () => ref.invalidate(driverProfileProvider),
      );
    } else {
      Widget row(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
            Text(
              value,
              style: TroskyTypography.body13SemiBold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
          ],
        ),
      );
      details = Column(
        children: [
          row(l10n.driverLicenceNumber, me.licenseNumber),
          row(
            l10n.driverLicenceExpiry,
            DateFormat.yMMMd().format(me.licenseExpiry),
          ),
          if (me.licenseClass case final c?) row(l10n.driverLicenceClass, c),
        ],
      );
    }
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
              padding: EdgeInsets.fromLTRB(
                TroskySpacing.s18,
                MediaQuery.paddingOf(context).top + TroskySpacing.s8,
                TroskySpacing.s18,
                TroskySpacing.s16,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  me?.fullName ?? l10n.driverFallbackName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TroskyTypography.heading20Bold.copyWith(
                    color: TroskyColors.white,
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(TroskySpacing.s14),
                children: [
                  DriverCard(child: details),
                  const SizedBox(height: TroskySpacing.s16),
                  DriverSignOutLink(
                    onSignedOut: () => context.goNamed(AppRoute.signIn.name),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
