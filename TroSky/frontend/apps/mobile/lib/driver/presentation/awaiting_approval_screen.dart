import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_documents.dart';
import '../application/driver_providers.dart';
import 'driver_documents_screen.dart' show documentKindTitle, documentStateTag;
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
  /// How often the screen asks by itself while it is open.
  static const Duration _checkEvery = Duration(minutes: 1);

  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  /// "Check again" was tapped. The checks it makes by itself don't show.
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    // What Home knew before this screen opened may be old.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
    _timer = Timer.periodic(_checkEvery, (_) => _reload());
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _reload();
        _timer ??= Timer.periodic(_checkEvery, (_) => _reload());
      },
      onPause: () {
        _timer?.cancel();
        _timer = null;
      },
    );
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_awaiting_approval_opened'));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// The last good answers. A check that fails (it runs by itself every
  /// minute) keeps them, so a suspended driver isn't told to wait.
  DriverResponse? _profile;
  List<VehicleDocumentResponse>? _docs;
  InsuranceStandingResponse? _insurance;

  void _reload() => ref
    ..invalidate(driverProfileProvider)
    ..invalidate(driverDocumentsProvider)
    ..invalidate(driverInsuranceProvider);

  Future<void> _check() async {
    setState(() => _checking = true);
    _reload();
    final result = await ref.read(driverProfileProvider.future);
    if (!mounted) return;
    setState(() => _checking = false);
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
      // While it reloads, next still has the old answer.
      if (!next.isLoading &&
          next.value?.valueOrNull?.status == ApprovalStatus.approved) {
        context.goNamed(AppRoute.driverHome.name);
      }
    });
    final profile = ref.watch(driverProfileProvider);
    final status = (_profile = profile.value?.valueOrNull ?? _profile)?.status;
    final failure = profile.value?.failureOrNull;
    final docs = _docs =
        ref.watch(driverDocumentsProvider).value?.valueOrNull ?? _docs;
    final sentBack =
        docs != null &&
        DriverDocumentKind.values.any(
          (kind) =>
              standingOf(kind, docs).state == DriverDocumentState.rejected,
        );
    final onHold =
        status == ApprovalStatus.suspended || status == ApprovalStatus.expired;
    final insurance = onHold
        ? _insurance =
              ref.watch(driverInsuranceProvider).value?.valueOrNull ??
              _insurance
        : null;
    final uninsured = insurance?.status == InsuranceStatus.blocked;
    final insuranceSent =
        uninsured &&
        docs != null &&
        standingOf(DriverDocumentKind.insurance, docs).state ==
            DriverDocumentState.pending;
    // One refused without a paper sent back has to call support.
    final missingDocs =
        !onHold &&
        docs != null &&
        (status == ApprovalStatus.rejected ? sentBack : needsAction(docs));
    final urgent = missingDocs || (uninsured && !insuranceSent);
    final (title, body) = switch (status) {
      ApprovalStatus.rejected when sentBack => (
        l10n.driverRejectedTitle,
        l10n.driverRejectedPapersBody,
      ),
      _ when uninsured => (
        l10n.driverInsuranceBlockedTitle,
        insuranceSent
            ? l10n.driverInsuranceInReview
            : insurance?.expiryDate == null
            ? l10n.driverInsuranceBlockedBodyNoDate
            : l10n.driverInsuranceBlockedBody(
                DateFormat.yMMMd().format(insurance!.expiryDate!),
              ),
      ),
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
                      color: TroskyColors.textGold,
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
                    color: TroskyColors.textRed,
                  ),
                ),
              ],
              if (missingDocs && status != ApprovalStatus.rejected) ...[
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
              if (docs != null && !onHold) ...[
                const SizedBox(height: TroskySpacing.s24),
                _Papers(docs: docs),
              ],
              const SizedBox(height: TroskySpacing.s32),
              TroskyButton(
                key: const Key('driverAwaitingUploadDocs'),
                label: uninsured
                    ? l10n.driverInsuranceUpload
                    : l10n.driverAwaitingUploadDocs,
                variant: urgent
                    ? TroskyButtonVariant.primary
                    : TroskyButtonVariant.outline,
                onPressed: () => uninsured
                    ? context.pushNamed(
                        AppRoute.driverDocumentUpload.name,
                        pathParameters: {
                          'kind': DriverDocumentKind.insurance.slug,
                        },
                      )
                    : context.pushNamed(AppRoute.driverDocuments.name),
              ),
              const SizedBox(height: TroskySpacing.s12),
              TroskyButton(
                label: l10n.driverCheckAgain,
                variant: urgent
                    ? TroskyButtonVariant.outline
                    : TroskyButtonVariant.primary,
                loading: _checking || (profile.isLoading && !profile.hasValue),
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

/// Where each paper needed for approval stands, with the admin's reason
/// for one sent back. Others show only when they were sent back.
class _Papers extends StatelessWidget {
  const _Papers({required this.docs});

  final List<VehicleDocumentResponse> docs;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rows = [
      for (final kind in DriverDocumentKind.values)
        if (standingOf(kind, docs) case final standing
            when kind.required ||
                standing.state == DriverDocumentState.rejected)
          (kind, standing),
    ];
    return DriverCard(
      key: const Key('driverAwaitingPapers'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DriverCardTitle(l10n.driverAwaitingPapers, large: true),
          for (final (kind, standing) in rows) ...[
            const SizedBox(height: TroskySpacing.s12),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          documentKindTitle(l10n, kind),
                          style: TroskyTypography.body13Medium.copyWith(
                            color: TroskyColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: TroskySpacing.s8),
                      _tag(l10n, standing.state),
                    ],
                  ),
                  if (standing.rejectionReason case final reason?) ...[
                    const SizedBox(height: TroskySpacing.s4),
                    Text(
                      l10n.driverDocsRejectedReason(reason),
                      style: TroskyTypography.body13Regular.copyWith(
                        color: TroskyColors.textRed,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _tag(AppLocalizations l10n, DriverDocumentState state) {
    final (label, tone) = documentStateTag(l10n, state);
    return TroskyStatusChip(label: label, tone: tone);
  }
}
