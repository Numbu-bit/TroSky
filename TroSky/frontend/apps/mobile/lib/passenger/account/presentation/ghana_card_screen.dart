// P-21b Ghana Card verification (derived from Figma P11's Verify card and
// the Personal information layout). Optional: the passenger types their
// card number, photographs the card's front (camera or gallery) and takes
// a selfie (camera only, so it is a live photo), and sends them for an
// admin to check. Then it shows where the check stands.
//
// The screen blocks screenshots and covers itself in the app switcher
// (TroskySecureScreen): it shows an ID document.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/offline_banner.dart';
import '../../../app/secure_window.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../application/identity_providers.dart';
import '../application/photo_picker.dart';

final _cardNumber = RegExp(r'^GHA-\d{9}-\d$');

/// Types `GHA-123456789-0` from digits alone: the prefix and dashes come
/// by themselves, and anything else is dropped.
class GhanaCardNumberFormatter extends TextInputFormatter {
  const GhanaCardNumberFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var raw = newValue.text.toUpperCase();
    if (raw.startsWith('GHA')) raw = raw.substring(3);
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    final kept = digits.length > 10 ? digits.substring(0, 10) : digits;
    final text = kept.isEmpty
        ? ''
        : 'GHA-${kept.length > 9 ? '${kept.substring(0, 9)}-${kept[9]}' : kept}';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

class GhanaCardScreen extends ConsumerStatefulWidget {
  const GhanaCardScreen({super.key});

  @override
  ConsumerState<GhanaCardScreen> createState() => _GhanaCardScreenState();
}

class _GhanaCardScreenState extends ConsumerState<GhanaCardScreen> {
  final _number = TextEditingController();
  UploadPhoto? _front;
  UploadPhoto? _selfie;
  bool _numberTouched = false;
  bool _sending = false;
  String? _idempotencyKey;
  bool _sendAgain = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('ghana_card_opened'));
    });
  }

  @override
  void dispose() {
    _number.dispose();
    super.dispose();
  }

  bool get _numberValid => _cardNumber.hasMatch(_number.text);
  bool get _ready =>
      _numberValid && _front != null && _selfie != null && !_sending;

  Future<void> _pick({required bool selfie, required bool camera}) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(photoPickerProvider)
        .pick(
          camera: camera,
          front: selfie,
          stem: selfie ? 'selfie' : 'card-front',
        );
    if (!mounted) return;
    final slot = selfie ? 'selfie' : 'card_front';
    if (result.photo case final photo?) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('ghana_card_photo_added', {
              'slot': slot,
              'source': camera ? 'camera' : 'gallery',
            }),
          );
      setState(() {
        if (selfie) {
          _selfie = photo;
        } else {
          _front = photo;
        }
        _error = null;
      });
      return;
    }
    if (result.failure case final failure?) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('ghana_card_photo_failed', {
              'slot': slot,
              'reason': failure.name,
            }),
          );
      setState(() {
        _error = failure == PhotoPickFailure.cameraDenied
            ? l10n.ghanaCardCameraDenied
            : l10n.ghanaCardPhotoFailed;
      });
    }
  }

  Future<void> _submit() async {
    if (!_ready) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    ref.read(telemetryProvider).emit(TelemetryEvent('ghana_card_submitted'));
    final result = await ref
        .read(ghanaCardRepositoryProvider)
        .submit(
          cardNumber: _number.text,
          cardFront: _front!,
          selfie: _selfie!,
          // One key per filled-in form: a resend after a lost answer
          // can't create a second request.
          idempotencyKey: _idempotencyKey ??= uuidV4(),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        ref
            .read(telemetryProvider)
            .emit(TelemetryEvent('ghana_card_submit_succeeded'));
        setState(() {
          _sending = false;
          _sendAgain = false;
          // Nothing of the card stays in memory once it's sent.
          _front = null;
          _selfie = null;
          _number.clear();
          _idempotencyKey = null;
        });
        ref.invalidate(ghanaCardStatusProvider);
      case Err(:final failure):
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('ghana_card_submit_failed', {
                'reason': failure.code,
              }),
            );
        setState(() {
          _sending = false;
          _error = switch (failure) {
            _ when failure.code == ghanaCardNotAvailableCode =>
              l10n.ghanaCardNotAvailable,
            // The server's words for these are written for the passenger.
            ConflictFailure() || ValidationFailure() => failure.message,
            _ => l10n.ghanaCardSubmitFailed,
          };
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = ref.watch(ghanaCardStatusProvider);
    final Widget body = switch (status.value) {
      null when status.isLoading => const Center(
        child: CircularProgressIndicator(),
      ),
      Ok(:final value)
          when value.status == GhanaCardStatus.pending ||
              value.status == GhanaCardStatus.verified =>
        _StatusView(card: value),
      Ok(:final value)
          when value.status == GhanaCardStatus.rejected && !_sendAgain =>
        _StatusView(
          card: value,
          onSendAgain: () => setState(() => _sendAgain = true),
        ),
      Ok() => _form(l10n),
      Err() || null => _LoadError(
        onRetry: () => ref.invalidate(ghanaCardStatusProvider),
      ),
    };
    return TroskySecureScreen(
      child: AnnotatedRegion(
        value: TroskySystemUi.darkIcons,
        child: Scaffold(
          backgroundColor: TroskyColors.background,
          appBar: AppBar(
            title: Text(l10n.ghanaCardTitle),
            backgroundColor: TroskyColors.surface,
            foregroundColor: TroskyColors.ink,
            elevation: 0,
          ),
          body: SafeArea(
            child: Column(
              children: [
                const SessionOfflineBanner(),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n) {
    final showNumberError =
        _numberTouched && _number.text.isNotEmpty && !_numberValid;
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      children: [
        Text(
          l10n.ghanaCardIntro,
          style: TroskyTypography.body14Regular.copyWith(
            color: TroskyColors.textBody,
          ),
        ),
        const SizedBox(height: TroskySpacing.s16),
        SectionLabel(l10n.ghanaCardNumberLabel),
        const SizedBox(height: TroskySpacing.s8),
        TroskyInputField(
          key: const Key('ghanaCardNumber'),
          controller: _number,
          label: l10n.ghanaCardNumberLabel,
          hintText: l10n.ghanaCardNumberHint,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          inputFormatters: const [GhanaCardNumberFormatter()],
          errorText: showNumberError ? l10n.ghanaCardNumberInvalid : null,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => setState(() => _numberTouched = true),
        ),
        const SizedBox(height: TroskySpacing.s16),
        _PhotoSlot(
          key: const Key('ghanaCardFront'),
          title: l10n.ghanaCardFrontTitle,
          hint: l10n.ghanaCardFrontHint,
          icon: Icons.badge_outlined,
          photo: _front,
          onCamera: () => _pick(selfie: false, camera: true),
          onGallery: () => _pick(selfie: false, camera: false),
        ),
        const SizedBox(height: TroskySpacing.s12),
        _PhotoSlot(
          key: const Key('ghanaCardSelfie'),
          title: l10n.ghanaCardSelfieTitle,
          hint: l10n.ghanaCardSelfieHint,
          icon: Icons.face_outlined,
          photo: _selfie,
          onCamera: () => _pick(selfie: true, camera: true),
        ),
        const SizedBox(height: TroskySpacing.s12),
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
                l10n.ghanaCardPrivacy,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        if (_error case final error?) ...[
          const SizedBox(height: TroskySpacing.s12),
          Semantics(
            liveRegion: true,
            child: Text(
              error,
              key: const Key('ghanaCardError'),
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.red,
              ),
            ),
          ),
        ],
        const SizedBox(height: TroskySpacing.s20),
        TroskyButton(
          key: const Key('ghanaCardSubmit'),
          label: l10n.ghanaCardSubmit,
          variant: TroskyButtonVariant.primary,
          loading: _sending,
          onPressed: _ready ? _submit : null,
        ),
      ],
    );
  }
}

/// One photo to add: what to photograph, then the buttons, or the photo
/// with a Retake button.
class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    super.key,
    required this.title,
    required this.hint,
    required this.icon,
    required this.photo,
    required this.onCamera,
    this.onGallery,
  });

  final String title;
  final String hint;
  final IconData icon;
  final UploadPhoto? photo;
  final VoidCallback onCamera;

  /// Null for the selfie, which must be taken now.
  final VoidCallback? onGallery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = this.photo;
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 22, color: TroskyColors.navySlate),
              const SizedBox(width: TroskySpacing.s10),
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
                    const SizedBox(height: TroskySpacing.s2),
                    Text(
                      hint,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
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
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: TroskyColors.ink,
                    side: const BorderSide(color: TroskyColors.border),
                  ),
                  icon: const Icon(Icons.photo_camera_outlined, size: 18),
                  label: Text(l10n.ghanaCardTakePhoto),
                ),
                if (onGallery case final onGallery?)
                  OutlinedButton.icon(
                    onPressed: onGallery,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: TroskyColors.ink,
                      side: const BorderSide(color: TroskyColors.border),
                    ),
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

/// Pending, verified, or rejected with the reason and "Send it again".
class _StatusView extends StatelessWidget {
  const _StatusView({required this.card, this.onSendAgain});
  final GhanaCardStatusResponse card;
  final VoidCallback? onSendAgain;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (icon, color, title, body) = switch (card.status) {
      GhanaCardStatus.verified => (
        Icons.verified,
        TroskyColors.green,
        l10n.ghanaCardVerifiedTitle,
        l10n.ghanaCardVerifiedBody,
      ),
      GhanaCardStatus.rejected => (
        Icons.error_outline,
        TroskyColors.red,
        l10n.ghanaCardRejectedTitle,
        card.rejectionReason == null
            ? ''
            : l10n.ghanaCardRejectedReason(card.rejectionReason!),
      ),
      _ => (
        Icons.hourglass_top,
        TroskyColors.amberDeep,
        l10n.ghanaCardPendingTitle,
        l10n.ghanaCardPendingBody,
      ),
    };
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s24),
      children: [
        const SizedBox(height: TroskySpacing.s24),
        Icon(icon, size: 56, color: color),
        const SizedBox(height: TroskySpacing.s16),
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TroskyTypography.heading20ExtraBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
        if (body.isNotEmpty) ...[
          const SizedBox(height: TroskySpacing.s8),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ],
        if (card.cardNumber case final number?) ...[
          const SizedBox(height: TroskySpacing.s12),
          Text(
            l10n.ghanaCardNumberOnFile(number),
            textAlign: TextAlign.center,
            style: TroskyTypography.body13Medium.copyWith(
              color: TroskyColors.textBody,
            ),
          ),
        ],
        if (onSendAgain case final onSendAgain?) ...[
          const SizedBox(height: TroskySpacing.s24),
          TroskyButton(
            key: const Key('ghanaCardSendAgain'),
            label: l10n.ghanaCardSendAgain,
            variant: TroskyButtonVariant.primary,
            onPressed: onSendAgain,
          ),
        ],
      ],
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(TroskySpacing.s24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              l10n.ghanaCardLoadFailed,
              textAlign: TextAlign.center,
              style: TroskyTypography.body14Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
            const SizedBox(height: TroskySpacing.s12),
            TextButton(onPressed: onRetry, child: Text(l10n.ghanaCardRetry)),
          ],
        ),
      ),
    );
  }
}
