import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_documents.dart';
import '../application/driver_providers.dart';
import 'driver_onboarding_screen.dart';
import 'widgets/driver_widgets.dart';

/// Waiting for approval (D-03, derived from the P-07 "waiting" state): the
/// driver registered and an admin hasn't approved them yet. "Check again"
/// asks the server; once approved, Driver Home opens.
class AwaitingApprovalScreen extends ConsumerStatefulWidget {
  const AwaitingApprovalScreen({super.key});

  @override
  ConsumerState<AwaitingApprovalScreen> createState() =>
      _AwaitingApprovalScreenState();
}

class _AwaitingApprovalScreenState
    extends ConsumerState<AwaitingApprovalScreen> {
  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_awaiting_approval_opened'));
  }

  Future<void> _check() async {
    ref
      ..invalidate(driverProfileProvider)
      ..invalidate(driverDocumentsProvider);
    final result = await ref.read(driverProfileProvider.future);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_approval_checked', {
            'approved': result.valueOrNull?.status == ApprovalStatus.approved,
          }),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(driverProfileProvider, (_, next) {
      if (next.value?.valueOrNull?.status == ApprovalStatus.approved) {
        context.goNamed(AppRoute.driverHome.name);
      }
    });
    final profile = ref.watch(driverProfileProvider);
    final status = profile.value?.valueOrNull?.status;
    final failure = profile.value?.failureOrNull;
    // Only for a driver still waiting: one sent back has to call support.
    final docs = ref.watch(driverDocumentsProvider).value?.valueOrNull;
    final missingDocs =
        status != ApprovalStatus.rejected && docs != null && needsAction(docs);
    final (title, body) = switch (status) {
      ApprovalStatus.rejected => (
        l10n.driverRejectedTitle,
        l10n.driverRejectedBody,
      ),
      ApprovalStatus.suspended || ApprovalStatus.expired => (
        l10n.driverSuspendedTitle,
        l10n.driverSuspendedBody,
      ),
      _ => (l10n.driverAwaitingTitle, l10n.driverAwaitingBody),
    };
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s24),
            children: [
              const SizedBox(height: TroskySpacing.s32),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: TroskyColors.amberA10,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: TroskyIcons.hourglass(
                      color: TroskyColors.goldText,
                      size: 32,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: TroskySpacing.s20),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TroskyTypography.heading22ExtraBold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                body,
                textAlign: TextAlign.center,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              if (failure != null) ...[
                const SizedBox(height: TroskySpacing.s16),
                Text(
                  driverFailureMessage(context, failure),
                  textAlign: TextAlign.center,
                  style: TroskyTypography.body13Regular.copyWith(
                    color: TroskyColors.red,
                  ),
                ),
              ],
              if (missingDocs) ...[
                const SizedBox(height: TroskySpacing.s16),
                Text(
                  l10n.driverAwaitingDocsMissing,
                  key: const Key('driverAwaitingDocsMissing'),
                  textAlign: TextAlign.center,
                  style: TroskyTypography.body13SemiBold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s32),
              TroskyButton(
                key: const Key('driverAwaitingUploadDocs'),
                label: l10n.driverAwaitingUploadDocs,
                variant: missingDocs
                    ? TroskyButtonVariant.primary
                    : TroskyButtonVariant.outline,
                onPressed: () =>
                    context.pushNamed(AppRoute.driverDocuments.name),
              ),
              const SizedBox(height: TroskySpacing.s12),
              TroskyButton(
                label: l10n.driverCheckAgain,
                variant: missingDocs
                    ? TroskyButtonVariant.outline
                    : TroskyButtonVariant.primary,
                loading: profile.isLoading,
                onPressed: _check,
              ),
              const SizedBox(height: TroskySpacing.s12),
              DriverSignOutLink(
                onSignedOut: () => context.goNamed(AppRoute.signIn.name),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
