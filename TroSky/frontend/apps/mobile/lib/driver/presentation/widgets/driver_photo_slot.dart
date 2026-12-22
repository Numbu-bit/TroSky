import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';

/// One photo to add, then the photo with a Retake button (as on P-21b).
class DriverPhotoSlot extends StatelessWidget {
  const DriverPhotoSlot({
    super.key,
    required this.title,
    required this.icon,
    required this.photo,
    required this.onCamera,
    this.onGallery,
    this.onRemove,
  });

  final String title;
  final IconData icon;
  final UploadPhoto? photo;
  final VoidCallback onCamera;

  /// Null for the selfie, which must be taken now.
  final VoidCallback? onGallery;

  /// "Remove", for a photo that isn't required.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = this.photo;
    final buttonStyle = OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: TroskyColors.textPrimary,
      side: BorderSide(color: TroskyColors.border),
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
              Icon(icon, size: 22, color: TroskyColors.iconSlate),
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
                  errorBuilder: (_, _, _) => SizedBox(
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
            Wrap(
              children: [
                TextButton.icon(
                  onPressed: onCamera,
                  icon: const Icon(Icons.refresh, size: 18),
                  label: Text(l10n.ghanaCardRetake),
                ),
                if (onRemove case final onRemove?)
                  TextButton(
                    onPressed: onRemove,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: TroskyColors.textRed,
                    ),
                    child: Text(l10n.driverPhotoRemove),
                  ),
              ],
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
