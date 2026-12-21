// D-02 Driver documents (derived, decision 45): the papers an admin checks
// before approving a driver (licence, Ghana Card, profile photo; police
// report optional), where each stands, and an upload page per paper.
// Layout from the Ghana Card screen (P-21b) and the D5 profile cards.
//
// Both pages block screenshots and cover themselves in the app switcher
// (TroskySecureScreen): they show ID documents.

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
import '../../app/secure_window.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/account/application/photo_picker.dart';
import '../application/driver_documents.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_widgets.dart';

String documentKindTitle(AppLocalizations l10n, DriverDocumentKind kind) =>
    switch (kind) {
      DriverDocumentKind.licence => l10n.driverDocLicence,
      DriverDocumentKind.ghanaCard => l10n.driverDocGhanaCard,
      DriverDocumentKind.photo => l10n.driverDocPhoto,
      DriverDocumentKind.policeReport => l10n.driverDocPolice,
    };

String _kindHint(AppLocalizations l10n, DriverDocumentKind kind) =>
    switch (kind) {
      DriverDocumentKind.licence => l10n.driverDocsLicenceHint,
      DriverDocumentKind.ghanaCard => l10n.driverDocsGhanaCardHint,
      DriverDocumentKind.photo => l10n.driverDocsPhotoHint,
      DriverDocumentKind.policeReport => l10n.driverDocsPoliceHint,
    };

IconData _kindIcon(DriverDocumentKind kind) => switch (kind) {
  DriverDocumentKind.licence => Icons.badge_outlined,
  DriverDocumentKind.ghanaCard => Icons.credit_card_outlined,
  DriverDocumentKind.photo => Icons.face_outlined,
  DriverDocumentKind.policeReport => Icons.description_outlined,
};

Widget _secureScaffold(String title, Widget body) => TroskySecureScreen(
  child: AnnotatedRegion<SystemUiOverlayStyle>(
    value: TroskySystemUi.darkIcons,
    child: Scaffold(
      backgroundColor: TroskyColors.background,
      appBar: AppBar(
        title: Text(title),
        backgroundColor: TroskyColors.surface,
        foregroundColor: TroskyColors.ink,
        elevation: 0,
      ),
      body: SafeArea(child: body),
    ),
  ),
);

/// The list: each paper with its status and an Upload button.
class DriverDocumentsScreen extends ConsumerStatefulWidget {
  const DriverDocumentsScreen({super.key});

  @override
  ConsumerState<DriverDocumentsScreen> createState() =>
      _DriverDocumentsScreenState();
}

class _DriverDocumentsScreenState extends ConsumerState<DriverDocumentsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryProvider)
          .emit(TelemetryEvent('driver_documents_opened'));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final documents = ref.watch(driverDocumentsProvider);
    final result = documents.value;
    Widget scrollable(Widget child) => ListView(
      // Pull to refresh works in every state.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(TroskySpacing.s24),
      children: [child],
    );
    final Widget body;
    if (documents.isLoading && result == null) {
      body = scrollable(const DriverCardLoading());
    } else {
      body = switch (result) {
        Ok(:final value) => _list(l10n, value),
        Err(:final failure) => scrollable(
          DriverCardError(
            failure: failure,
            onRetry: () => ref.invalidate(driverDocumentsProvider),
          ),
        ),
        null => scrollable(
          DriverCardError(
            failure: null,
            onRetry: () => ref.invalidate(driverDocumentsProvider),
          ),
        ),
      };
    }
    return _secureScaffold(
      l10n.driverDocsTitle,
      RefreshIndicator(
        color: TroskyColors.green,
        onRefresh: () async {
          ref.invalidate(driverDocumentsProvider);
          await ref.read(driverDocumentsProvider.future);
        },
        child: body,
      ),
    );
  }

  Widget _list(AppLocalizations l10n, List<VehicleDocumentResponse> docs) {
    final (approved, total) = requiredApproved(docs);
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      children: [
        Text(
          l10n.driverDocsIntro,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textBody,
          ),
        ),
        const SizedBox(height: TroskySpacing.s8),
        Semantics(
          liveRegion: true,
          child: Text(
            l10n.driverDocsProgress(approved, total),
            key: const Key('driverDocsProgress'),
            style: TroskyTypography.body13SemiBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: TroskySpacing.s16),
        for (final kind in DriverDocumentKind.values) ...[
          _KindCard(kind: kind, standing: standingOf(kind, docs)),
          const SizedBox(height: TroskySpacing.s12),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.lock_outline,
              size: 16,
              color: TroskyColors.textSecondary,
            ),
            const SizedBox(width: TroskySpacing.s8),
            Expanded(
              child: Text(
                l10n.driverDocsPrivacy,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KindCard extends ConsumerWidget {
  const _KindCard({required this.kind, required this.standing});

  final DriverDocumentKind kind;
  final DriverDocumentStanding standing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (label, tone) = switch (standing.state) {
      DriverDocumentState.missing => (
        l10n.driverDocsNotUploaded,
        TroskyTagTone.gray,
      ),
      DriverDocumentState.pending => (
        l10n.driverDocsInReview,
        TroskyTagTone.amber,
      ),
      DriverDocumentState.approved => (
        l10n.driverDocApproved,
        TroskyTagTone.green,
      ),
      DriverDocumentState.rejected => (
        l10n.driverDocRejected,
        TroskyTagTone.red,
      ),
      DriverDocumentState.expired => (l10n.driverDocExpired, TroskyTagTone.red),
    };
    final action = switch (standing.state) {
      DriverDocumentState.missing => l10n.driverDocsUpload,
      DriverDocumentState.rejected ||
      DriverDocumentState.expired => l10n.driverDocsUploadAgain,
      DriverDocumentState.pending ||
      DriverDocumentState.approved => l10n.driverDocsReplace,
    };
    final urgent =
        standing.state != DriverDocumentState.pending &&
        standing.state != DriverDocumentState.approved;
    return DriverCard(
      key: Key('driverDoc_${kind.slug}'),
      padding: const EdgeInsets.all(TroskySpacing.s14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MergeSemantics(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(_kindIcon(kind), size: 22, color: TroskyColors.navySlate),
                const SizedBox(width: TroskySpacing.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        documentKindTitle(l10n, kind),
                        style: TroskyTypography.heading14Bold.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: TroskySpacing.s2),
                      Text(
                        kind.required
                            ? l10n.driverDocsRequired
                            : l10n.driverDocsOptional,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TroskySpacing.s8),
                TroskyStatusChip(label: label, tone: tone),
              ],
            ),
          ),
          if (standing.state == DriverDocumentState.rejected &&
              standing.rejectionReason != null) ...[
            const SizedBox(height: TroskySpacing.s8),
            Text(
              l10n.driverDocsRejectedReason(standing.rejectionReason!),
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.red,
              ),
            ),
          ],
          const SizedBox(height: TroskySpacing.s10),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _open(context),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: urgent ? TroskyColors.green : TroskyColors.ink,
                side: BorderSide(
                  color: urgent ? TroskyColors.green : TroskyColors.border,
                ),
              ),
              icon: const Icon(Icons.upload_outlined, size: 18),
              label: Text(action),
            ),
          ),
        ],
      ),
    );
  }

  void _open(BuildContext context) => context.pushNamed(
    AppRoute.driverDocumentUpload.name,
    pathParameters: {'kind': kind.slug},
  );
}

/// One paper: a photo per side, its expiry date if it has one, then Send.
class DriverDocumentUploadScreen extends ConsumerStatefulWidget {
  const DriverDocumentUploadScreen({super.key, required this.kind});

  final DriverDocumentKind kind;

  @override
  ConsumerState<DriverDocumentUploadScreen> createState() =>
      _DriverDocumentUploadScreenState();
}

class _DriverDocumentUploadScreenState
    extends ConsumerState<DriverDocumentUploadScreen> {
  late final Map<String, UploadPhoto?> _photos = {
    for (final side in widget.kind.sides) side: null,
  };

  /// Sides the server already has from this attempt, so a retry after a
  /// dropped connection doesn't send them twice.
  final Set<String> _sent = {};
  DateTime? _expiry;
  bool _sending = false;
  String? _error;

  DriverDocumentKind get _kind => widget.kind;

  bool get _ready =>
      !_sending &&
      _photos.values.every((p) => p != null) &&
      (!_kind.needsExpiry || _expiry != null);

  Future<void> _pick(String side, {required bool camera}) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(photoPickerProvider)
        .pick(camera: camera, front: _kind.selfie, stem: '${_kind.slug}-$side');
    if (!mounted) return;
    if (result.photo case final photo?) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('driver_document_photo_added', {
              'kind': _kind.slug,
              'side': side,
              'source': camera ? 'camera' : 'gallery',
            }),
          );
      setState(() {
        _photos[side] = photo;
        // A new photo of a side already sent is a new upload.
        _sent.remove(side);
        _error = null;
      });
      return;
    }
    if (result.failure case final failure?) {
      setState(() {
        _error = failure == PhotoPickFailure.cameraDenied
            ? l10n.ghanaCardCameraDenied
            : l10n.ghanaCardPhotoFailed;
      });
    }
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
    if (!_ready) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_document_submitted', {'kind': _kind.slug}),
        );
    final repo = ref.read(driverRepositoryProvider);
    for (final side in _kind.sides) {
      if (_sent.contains(side)) continue;
      final photo = _photos[side]!;
      final result = await repo.uploadMyDocument(
        documentType: _kind.type,
        bytes: photo.bytes,
        filename: photo.filename,
        contentType: photo.contentType,
        expiryDate: _expiry,
      );
      if (!mounted) return;
      if (result case Err(:final failure)) {
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('driver_document_failed', {
                'kind': _kind.slug,
                'reason': failure.code,
              }),
            );
        setState(() {
          _sending = false;
          // The server's words are technical (byte counts, extensions).
          _error = switch (failure.code) {
            'FILE_VALIDATION_ERROR' ||
            'PAYLOAD_TOO_LARGE' => l10n.driverDocsFileRejected,
            'VALIDATION_ERROR' when _kind.needsExpiry =>
              l10n.driverDocsDatePassed,
            _ => l10n.driverDocsUploadFailed,
          };
        });
        if (_sent.isNotEmpty) ref.invalidate(driverDocumentsProvider);
        return;
      }
      _sent.add(side);
    }
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_document_succeeded', {'kind': _kind.slug}),
        );
    ref
      ..invalidate(driverDocumentsProvider)
      ..invalidate(driverProfileProvider);
    messenger.showSnackBar(SnackBar(content: Text(l10n.driverDocsSent)));
    if (mounted) context.pop();
  }

  String _sideTitle(AppLocalizations l10n, String side) => switch (side) {
    'front' => l10n.driverDocsSideFront,
    'back' => l10n.driverDocsSideBack,
    'photo' => l10n.driverDocsSidePhoto,
    _ => l10n.driverDocsSidePage,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final expiry = _expiry;
    return _secureScaffold(
      documentKindTitle(l10n, _kind),
      ListView(
        padding: const EdgeInsets.all(TroskySpacing.s16),
        children: [
          Text(
            _kindHint(l10n, _kind),
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textBody,
            ),
          ),
          const SizedBox(height: TroskySpacing.s16),
          for (final side in _kind.sides) ...[
            _PhotoSlot(
              key: Key('driverDocSlot_$side'),
              title: _sideTitle(l10n, side),
              icon: _kindIcon(_kind),
              photo: _photos[side],
              onCamera: () => _pick(side, camera: true),
              onGallery: _kind.selfie ? null : () => _pick(side, camera: false),
            ),
            const SizedBox(height: TroskySpacing.s12),
          ],
          if (_kind.needsExpiry) ...[
            const SizedBox(height: TroskySpacing.s4),
            SectionLabel(l10n.driverDocsExpiry),
            const SizedBox(height: TroskySpacing.s8),
            Semantics(
              button: true,
              label: l10n.driverDocsExpiry,
              value: expiry == null ? null : DateFormat.yMMMd().format(expiry),
              excludeSemantics: true,
              child: OutlinedButton(
                key: const Key('driverDocExpiry'),
                onPressed: _pickExpiry,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(54),
                  alignment: Alignment.centerLeft,
                  backgroundColor: TroskyColors.surface,
                  side: const BorderSide(
                    color: TroskyColors.border,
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
            const SizedBox(height: TroskySpacing.s12),
          ],
          if (_error case final error?) ...[
            Semantics(
              liveRegion: true,
              child: Text(
                error,
                key: const Key('driverDocError'),
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.red,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
          ],
          const SizedBox(height: TroskySpacing.s8),
          TroskyButton(
            key: const Key('driverDocSubmit'),
            label: l10n.driverDocsSubmit,
            variant: TroskyButtonVariant.primary,
            loading: _sending,
            onPressed: _ready ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// One photo to add, then the photo with a Retake button (as on P-21b).
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    super.key,
    required this.title,
    required this.icon,
    required this.photo,
    required this.onCamera,
    this.onGallery,
  });

  final String title;
  final IconData icon;
  final UploadPhoto? photo;
  final VoidCallback onCamera;

  /// Null for the selfie, which must be taken now.
  final VoidCallback? onGallery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = this.photo;
    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: TroskyColors.ink,
      side: const BorderSide(color: TroskyColors.border),
    );
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s14),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r18),
        boxShadow: TroskyShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: TroskyColors.navySlate),
              const SizedBox(width: TroskySpacing.s10),
              Expanded(
                child: Text(
                  title,
                  style: TroskyTypography.heading14Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
              if (photo != null)
                Semantics(
                  label: l10n.ghanaCardPhotoAdded,
                  child: const Icon(
                    Icons.check_circle,
                    color: TroskyColors.green,
                    size: 22,
                  ),
                ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s12),
          if (photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(TroskyRadii.r12),
              child: ExcludeSemantics(
                child: Image.memory(
                  Uint8List.fromList(photo.bytes),
                  height: 140,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  errorBuilder: (_, _, _) => const SizedBox(
                    height: 140,
                    child: Center(
                      child: Icon(
                        Icons.image_outlined,
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onCamera,
                icon: const Icon(Icons.refresh, size: 18),
                label: Text(l10n.ghanaCardRetake),
              ),
            ),
          ] else
            Wrap(
              spacing: TroskySpacing.s8,
              runSpacing: TroskySpacing.s8,
              children: [
                OutlinedButton.icon(
                  onPressed: onCamera,
                  style: buttonStyle,
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: Text(l10n.ghanaCardTakePhoto),
                ),
                if (onGallery case final onGallery?)
                  OutlinedButton.icon(
                    onPressed: onGallery,
                    style: buttonStyle,
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: Text(l10n.ghanaCardChooseGallery),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
