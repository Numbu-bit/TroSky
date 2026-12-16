import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/form_frame.dart';
import '../l10n/app_localizations.dart';

/// F-02, the company (derived from A:Login): a signed-in account that is
/// not a fleet owner yet names its business. `POST /fleet-owners/me` makes
/// it one at once; the router then opens the dashboard.
class CompanySetupScreen extends ConsumerStatefulWidget {
  const CompanySetupScreen({super.key});

  @override
  ConsumerState<CompanySetupScreen> createState() => _CompanySetupScreenState();
}

class _CompanySetupScreenState extends ConsumerState<CompanySetupScreen> {
  final _name = TextEditingController();
  final _registration = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _registration.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final name = _name.text.trim();
    final registration = _registration.text.trim();
    if (name.length < 2 || name.length > 200) {
      setState(() => _error = l10n.companyNameInvalid);
      return;
    }
    if (registration.length > 50) {
      setState(() => _error = l10n.companyRegistrationInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final telemetry = ref.read(telemetryProvider);
    final session = ref.read(sessionControllerProvider.notifier);
    final users = ref.read(userRepositoryProvider);
    final result = await ref
        .read(fleetRepositoryProvider)
        .registerOwner(
          FleetOwnerRegisterRequest(
            businessName: name,
            businessRegistrationNumber: registration.isEmpty
                ? null
                : registration,
          ),
        );
    // Already an owner (another tab, say): carry on as one.
    var failure = result.failureOrNull;
    if (failure == null || failure is ConflictFailure) {
      switch (await users.getMe()) {
        case Ok(:final value):
          telemetry.emit(TelemetryEvent('fleet_company_created'));
          await session.applyUpdatedUser(value);
          return;
        case Err(failure: final me):
          failure = me;
      }
    }
    final shown = failure;
    telemetry.emit(
      TelemetryEvent('fleet_company_failed', {'reason': failureReason(shown)}),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = failureCopy(l10n, shown);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: FleetFormFrame(
        title: l10n.companyTitle,
        subtitle: l10n.companySubtitle,
        footer: FleetTextButton(
          label: l10n.signOut,
          color: TroskyColors.white,
          onPressed: _busy
              ? null
              : () => ref.read(sessionControllerProvider.notifier).signOut(),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FleetField(
              label: l10n.companyName,
              field: TroskyInputField(
                controller: _name,
                label: l10n.companyName,
                hintText: l10n.companyNameHint,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.organizationName],
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                enabled: !_busy,
              ),
            ),
            FleetField(
              label: l10n.companyRegistration,
              field: TroskyInputField(
                controller: _registration,
                label: l10n.companyRegistration,
                hintText: l10n.companyRegistrationHint,
                helperText: l10n.optional,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.done,
                inputFormatters: [LengthLimitingTextInputFormatter(50)],
                enabled: !_busy,
                onSubmitted: (_) => _submit(),
              ),
            ),
            if (_error != null) FleetFormError(_error!),
            TroskyButton(
              label: l10n.companyButton,
              variant: TroskyButtonVariant.primary,
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
