import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/app_providers.dart';
import '../../app/routes.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/driver_widgets.dart';

/// Become a driver (D-01, derived from the S-06 form and the P-07 header):
/// the licence the backend needs (`POST /drivers/me`). Then the account
/// waits for approval (D-03).
class DriverOnboardingScreen extends ConsumerStatefulWidget {
  const DriverOnboardingScreen({super.key});

  @override
  ConsumerState<DriverOnboardingScreen> createState() =>
      _DriverOnboardingScreenState();
}

class _DriverOnboardingScreenState
    extends ConsumerState<DriverOnboardingScreen> {
  final _number = TextEditingController();
  final _class = TextEditingController();
  final _years = TextEditingController();
  DateTime? _expiry;
  bool _sending = false;
  String? _numberError;
  String? _expiryError;

  @override
  void initState() {
    super.initState();
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_onboarding_opened'));
  }

  @override
  void dispose() {
    _number.dispose();
    _class.dispose();
    _years.dispose();
    super.dispose();
  }

  Future<void> _pickExpiry() async {
    final now = ref.read(clockProvider)();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiry ?? now.add(const Duration(days: 365)),
      firstDate: now,
      lastDate: DateTime(now.year + 15),
    );
    if (picked != null) setState(() => _expiry = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final number = _number.text.trim();
    setState(() {
      _numberError = number.length < 3 ? l10n.driverLicenceNumberError : null;
      _expiryError = _expiry == null ? l10n.driverLicenceExpiryError : null;
    });
    if (_numberError != null || _expiryError != null) return;
    setState(() => _sending = true);
    final years = int.tryParse(_years.text.trim());
    final result = await ref
        .read(driverRepositoryProvider)
        .register(
          DriverRegisterRequest(
            licenseNumber: number,
            licenseExpiry: _expiry!,
            licenseClass: _class.text.trim().isEmpty
                ? null
                : _class.text.trim(),
            yearsOfExperience: years,
          ),
        );
    if (!mounted) return;
    setState(() => _sending = false);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_onboarding_submitted', {
            'ok': result.failureOrNull == null,
          }),
        );
    switch (result) {
      case Ok():
        context.goNamed(AppRoute.driverAwaitingApproval.name);
      case Err(:final failure) when failure.code == 'CONFLICT':
        // A profile already exists: it is waiting for approval.
        context.goNamed(AppRoute.driverAwaitingApproval.name);
      case Err(:final failure):
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(driverFailureMessage(context, failure))),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expiry = _expiry;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TroskyPageHeader(
              title: l10n.driverOnboardingTitle,
              subtitle: l10n.driverOnboardingSubtitle,
              onBack: null,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(TroskySpacing.s20),
                children: [
                  SectionLabel(l10n.driverLicenceNumber),
                  const SizedBox(height: TroskySpacing.s8),
                  TroskyInputField(
                    controller: _number,
                    label: l10n.driverLicenceNumber,
                    hintText: l10n.driverLicenceNumberHint,
                    errorText: _numberError,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(50)],
                  ),
                  const SizedBox(height: TroskySpacing.s16),
                  SectionLabel(l10n.driverLicenceExpiry),
                  const SizedBox(height: TroskySpacing.s8),
                  Semantics(
                    button: true,
                    label: l10n.driverLicenceExpiry,
                    value: expiry == null
                        ? null
                        : DateFormat.yMMMd().format(expiry),
                    excludeSemantics: true,
                    child: OutlinedButton(
                      onPressed: _pickExpiry,
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(54),
                        alignment: Alignment.centerLeft,
                        backgroundColor: TroskyColors.surface,
                        side: BorderSide(
                          color: _expiryError == null
                              ? TroskyColors.border
                              : TroskyColors.red,
                          width: TroskyBorders.w1p5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(TroskyRadii.r14),
                        ),
                      ),
                      child: Text(
                        expiry == null
                            ? l10n.driverLicenceExpiryPick
                            : DateFormat.yMMMd().format(expiry),
                        style: TroskyTypography.body16Regular.copyWith(
                          color: expiry == null
                              ? TroskyColors.textSecondary
                              : TroskyColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  if (_expiryError case final error?)
                    Padding(
                      padding: const EdgeInsets.only(top: TroskySpacing.s6),
                      child: Text(
                        error,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textRed,
                        ),
                      ),
                    ),
                  const SizedBox(height: TroskySpacing.s16),
                  SectionLabel(l10n.driverLicenceClass),
                  const SizedBox(height: TroskySpacing.s8),
                  TroskyInputField(
                    controller: _class,
                    label: l10n.driverLicenceClass,
                    hintText: l10n.driverLicenceClassHint,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(20)],
                  ),
                  const SizedBox(height: TroskySpacing.s16),
                  SectionLabel(l10n.driverYearsDriving),
                  const SizedBox(height: TroskySpacing.s8),
                  TroskyInputField(
                    controller: _years,
                    label: l10n.driverYearsDriving,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(2),
                    ],
                    onSubmitted: (_) => _submit(),
                  ),
                  const SizedBox(height: TroskySpacing.s24),
                  TroskyButton(
                    label: l10n.driverOnboardingSubmit,
                    variant: TroskyButtonVariant.primary,
                    loading: _sending,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: TroskySpacing.s12),
                  _SignOut(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sign out from a driver screen that has no Profile tab yet.
class _SignOut extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) => DriverSignOutLink(
    onSignedOut: () => context.goNamed(AppRoute.signIn.name),
  );
}

/// "Sign out" as a link, for the screens before approval.
class DriverSignOutLink extends ConsumerWidget {
  const DriverSignOutLink({super.key, required this.onSignedOut});

  final VoidCallback onSignedOut;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: TextButton(
        style: TextButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: TroskyColors.textSecondary,
        ),
        onPressed: () async {
          await ref.read(sessionControllerProvider.notifier).signOut();
          onSignedOut();
        },
        child: Text(l10n.signOut),
      ),
    );
  }
}
