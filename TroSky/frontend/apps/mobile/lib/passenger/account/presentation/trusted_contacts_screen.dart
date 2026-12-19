// P-21c Trusted contacts (derived from Personal information and the
// Favourites list): the people an SOS is texted to
// (`/users/me/emergency-contacts`). List, add and remove.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/offline_banner.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../application/identity_providers.dart';
import 'profile_screen.dart' show formatGhanaPhone;

class TrustedContactsScreen extends ConsumerStatefulWidget {
  const TrustedContactsScreen({super.key});

  @override
  ConsumerState<TrustedContactsScreen> createState() =>
      _TrustedContactsScreenState();
}

class _TrustedContactsScreenState extends ConsumerState<TrustedContactsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryProvider)
          .emit(TelemetryEvent('trusted_contacts_opened'));
    });
  }

  Future<void> _add() async {
    final added = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (_) => const _AddContactSheet(),
    );
    if (added == true) ref.invalidate(trustedContactsProvider);
  }

  Future<void> _remove(EmergencyContactResponse contact) async {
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
                l10n.trustedContactsRemoveTitle(contact.name),
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.trustedContactsRemoveBody,
                style: TroskyTypography.body14Regular,
              ),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.trustedContactsRemove,
                variant: TroskyButtonVariant.danger,
                onPressed: () => Navigator.of(sheetCtx).pop(true),
              ),
              const SizedBox(height: TroskySpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(sheetCtx).pop(false),
                child: Text(l10n.trustedContactsCancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    final result = await ref
        .read(trustedContactsRepositoryProvider)
        .delete(contact.id);
    if (!mounted) return;
    if (result case Err()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.trustedContactsRemoveFailed)));
      return;
    }
    ref.read(telemetryProvider).emit(TelemetryEvent('trusted_contact_removed'));
    ref.invalidate(trustedContactsProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final contacts = ref.watch(trustedContactsProvider);
    final list = switch (contacts.value) {
      Ok(:final value) => value,
      _ => null,
    };
    final Widget body = switch (contacts.value) {
      null when contacts.isLoading => const Center(
        child: CircularProgressIndicator(),
      ),
      Ok(:final value) when value.isEmpty => _Empty(onAdd: _add),
      Ok(:final value) => ListView(
        padding: const EdgeInsets.all(TroskySpacing.s14),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TroskySpacing.s4,
              0,
              TroskySpacing.s4,
              TroskySpacing.s12,
            ),
            child: Text(
              l10n.trustedContactsIntro,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: TroskyColors.surface,
              borderRadius: BorderRadius.circular(TroskyRadii.r18),
              boxShadow: TroskyShadows.card,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, contact) in value.indexed)
                  _ContactRow(
                    contact: contact,
                    divided: index > 0,
                    onRemove: () => _remove(contact),
                  ),
              ],
            ),
          ),
        ],
      ),
      _ => Center(
        child: Padding(
          padding: const EdgeInsets.all(TroskySpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.trustedContactsLoadFailed,
                textAlign: TextAlign.center,
                style: TroskyTypography.body14Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s12),
              TextButton(
                onPressed: () => ref.invalidate(trustedContactsProvider),
                child: Text(l10n.ghanaCardRetry),
              ),
            ],
          ),
        ),
      ),
    };
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(
          title: Text(l10n.trustedContactsTitle),
          backgroundColor: TroskyColors.surface,
          foregroundColor: TroskyColors.ink,
          elevation: 0,
        ),
        floatingActionButton: list != null && list.isNotEmpty
            ? FloatingActionButton.extended(
                key: const Key('trustedContactsAdd'),
                onPressed: _add,
                backgroundColor: TroskyColors.green,
                foregroundColor: TroskyColors.white,
                icon: const Icon(Icons.person_add_alt_1_outlined),
                label: Text(l10n.trustedContactsAdd),
              )
            : null,
        body: SafeArea(
          child: Column(
            children: [
              const SessionOfflineBanner(),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s24),
      children: [
        const SizedBox(height: TroskySpacing.s24),
        const Icon(
          Icons.people_outline,
          size: 56,
          color: TroskyColors.navySlate,
        ),
        const SizedBox(height: TroskySpacing.s16),
        Text(
          l10n.trustedContactsEmptyTitle,
          textAlign: TextAlign.center,
          style: TroskyTypography.heading20ExtraBold.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        const SizedBox(height: TroskySpacing.s8),
        Text(
          l10n.trustedContactsEmptyBody,
          textAlign: TextAlign.center,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
        const SizedBox(height: TroskySpacing.s24),
        TroskyButton(
          key: const Key('trustedContactsAddEmpty'),
          label: l10n.trustedContactsAdd,
          variant: TroskyButtonVariant.primary,
          onPressed: onAdd,
        ),
      ],
    );
  }
}

class _ContactRow extends StatelessWidget {
  const _ContactRow({
    required this.contact,
    required this.divided,
    required this.onRemove,
  });

  final EmergencyContactResponse contact;
  final bool divided;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final details = [
      formatGhanaPhone(contact.phoneNumber),
      if (contact.relationshipLabel case final label? when label.isNotEmpty)
        label,
    ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divided
            ? const Border(top: BorderSide(color: TroskyColors.border))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TroskySpacing.s14,
          TroskySpacing.s10,
          TroskySpacing.s4,
          TroskySpacing.s10,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.person_outline,
              size: 22,
              color: TroskyColors.navySlate,
            ),
            const SizedBox(width: TroskySpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          contact.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TroskyTypography.body14SemiBold.copyWith(
                            color: TroskyColors.textPrimary,
                          ),
                        ),
                      ),
                      if (contact.isPrimary) ...[
                        const SizedBox(width: TroskySpacing.s6),
                        TroskyStatusChip(
                          label: l10n.trustedContactsPrimary,
                          tone: TroskyTagTone.green,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: l10n.trustedContactsRemove,
              onPressed: onRemove,
              icon: const Icon(
                Icons.delete_outline,
                color: TroskyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddContactSheet extends ConsumerStatefulWidget {
  const _AddContactSheet();

  @override
  ConsumerState<_AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends ConsumerState<_AddContactSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _relation = TextEditingController();
  bool _tried = false;
  bool _saving = false;
  String? _idempotencyKey;
  String? _failure;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _relation.dispose();
    super.dispose();
  }

  String? get _normalizedPhone => tryNormalizePhoneNumber(_phone.text);
  bool get _nameValid => _name.text.trim().length >= 2;

  Future<void> _save() async {
    setState(() => _tried = true);
    final phone = _normalizedPhone;
    if (!_nameValid || phone == null) return;
    setState(() {
      _saving = true;
      _failure = null;
    });
    final relation = _relation.text.trim();
    final result = await ref
        .read(trustedContactsRepositoryProvider)
        .add(
          EmergencyContactCreateRequest(
            name: _name.text.trim(),
            phoneNumber: phone,
            relationshipLabel: relation.isEmpty ? null : relation,
          ),
          idempotencyKey: _idempotencyKey ??= uuidV4(),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref
            .read(telemetryProvider)
            .emit(TelemetryEvent('trusted_contact_added'));
        Navigator.of(context).pop(true);
      case Err(:final failure):
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('trusted_contact_add_failed', {
                'reason': failure.code,
              }),
            );
        setState(() {
          _saving = false;
          _failure = failure is ValidationFailure
              ? failure.message
              : AppLocalizations.of(context).trustedContactsSaveFailed;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TroskySpacing.s20,
          0,
          TroskySpacing.s20,
          TroskySpacing.s20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.trustedContactsAdd,
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s16),
              SectionLabel(l10n.trustedContactsNameLabel),
              const SizedBox(height: TroskySpacing.s8),
              TroskyInputField(
                key: const Key('trustedContactName'),
                controller: _name,
                label: l10n.trustedContactsNameLabel,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(200)],
                errorText: _tried && !_nameValid
                    ? l10n.trustedContactsNameInvalid
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: TroskySpacing.s12),
              SectionLabel(l10n.trustedContactsPhoneLabel),
              const SizedBox(height: TroskySpacing.s8),
              TroskyInputField(
                key: const Key('trustedContactPhone'),
                controller: _phone,
                label: l10n.trustedContactsPhoneLabel,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [LengthLimitingTextInputFormatter(20)],
                errorText: _tried && _normalizedPhone == null
                    ? l10n.errorPhoneInvalid
                    : null,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: TroskySpacing.s12),
              SectionLabel(l10n.trustedContactsRelationLabel),
              const SizedBox(height: TroskySpacing.s8),
              TroskyInputField(
                key: const Key('trustedContactRelation'),
                controller: _relation,
                label: l10n.trustedContactsRelationLabel,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                inputFormatters: [LengthLimitingTextInputFormatter(100)],
                onSubmitted: (_) => _save(),
              ),
              if (_failure case final failure?) ...[
                const SizedBox(height: TroskySpacing.s12),
                Text(
                  failure,
                  style: TroskyTypography.body13Regular.copyWith(
                    color: TroskyColors.red,
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s20),
              TroskyButton(
                key: const Key('trustedContactSave'),
                label: l10n.trustedContactsSave,
                variant: TroskyButtonVariant.primary,
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
