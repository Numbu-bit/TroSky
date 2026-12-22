import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';

/// Ghana's emergency numbers: 112 for every service, then each one's own.
enum EmergencyService {
  any('112'),
  police('191'),
  fire('192'),
  ambulance('193');

  const EmergencyService(this.number);
  final String number;

  String label(AppLocalizations l10n) => switch (this) {
    any => l10n.sosCallAny,
    police => l10n.sosCallPolice,
    fire => l10n.sosCallFire,
    ambulance => l10n.sosCallAmbulance,
  };
}

/// The four numbers side by side, on navy: one tap opens the phone's
/// dialler with the number in it.
class EmergencyNumbers extends StatelessWidget {
  const EmergencyNumbers({super.key, required this.onCall});

  final ValueChanged<EmergencyService> onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        for (final service in EmergencyService.values) ...[
          if (service != EmergencyService.values.first)
            const SizedBox(width: TroskySpacing.s8),
          Expanded(
            child: Semantics(
              button: true,
              label: l10n.sosCallSemantics(service.number, service.label(l10n)),
              onTap: () => onCall(service),
              excludeSemantics: true,
              child: OutlinedButton(
                onPressed: () => onCall(service),
                style: OutlinedButton.styleFrom(
                  foregroundColor: TroskyColors.surface,
                  side: const BorderSide(color: TroskyColors.whiteA40),
                  minimumSize: const Size(48, 56),
                  padding: const EdgeInsets.all(TroskySpacing.s4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(TroskyRadii.r20),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      service.number,
                      style: TroskyTypography.body16Regular.copyWith(
                        color: TroskyColors.surface,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        service.label(l10n),
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.whiteA75,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Opens the phone's dialler (`tel:`) or messages app (`sms:`).
final openPhoneAppProvider = Provider<Future<void> Function(Uri)>(
  (ref) => (uri) async {
    await launchUrl(uri);
  },
);

/// The phone's own messages app with [body] written, for someone who picks
/// who to send it to: a text goes through where mobile data doesn't.
Uri helpTextUri(String body) =>
    // Not queryParameters: that writes spaces as "+", which messages apps
    // show as they are.
    Uri.parse('sms:?body=${Uri.encodeComponent(body)}');
