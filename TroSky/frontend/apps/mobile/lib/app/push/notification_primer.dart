import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../crash_reporting.dart';
import '../telemetry.dart';
import 'push_service.dart';

/// Whether this install has already shown the notification primer.
abstract interface class NotificationPrimerStore {
  Future<bool> seen();
  Future<void> markSeen();
}

class SharedPreferencesNotificationPrimerStore
    implements NotificationPrimerStore {
  SharedPreferencesNotificationPrimerStore(this._prefs);

  final SharedPreferencesAsync _prefs;
  static const String key = 'trosky.push_primer_seen';

  @override
  Future<bool> seen() async => await _prefs.getBool(key) ?? false;

  @override
  Future<void> markSeen() => _prefs.setBool(key, true);
}

final notificationPrimerStoreProvider = Provider<NotificationPrimerStore>(
  (ref) => SharedPreferencesNotificationPrimerStore(SharedPreferencesAsync()),
);

/// Explains notifications before Android's one-time prompt, at the moment
/// they matter: the passenger has just asked for a seat and waits for the
/// driver's answer (audit 01 #11; decision 55). Shown once per install,
/// and only when this build has push and notifications are still off.
/// "Turn on" shows the system prompt; after "Not now" they can still be
/// turned on from Notifications > Preferences (`NotificationsOffCard`).
Future<void> maybeShowNotificationPrimer(
  BuildContext context,
  WidgetRef ref,
) async {
  final push = ref.read(pushServiceProvider);
  if (push == null) return;
  final store = ref.read(notificationPrimerStoreProvider);
  final telemetry = ref.read(telemetryProvider);
  try {
    if (await store.seen()) return;
    if (await push.permitted()) {
      await store.markSeen();
      return;
    }
    if (!context.mounted) return;
    await store.markSeen();
    telemetry.emit(TelemetryEvent('push_primer_shown'));
    if (!context.mounted) return;
    final allow = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: TroskyColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r24),
        ),
      ),
      builder: (_) => const NotificationPrimerSheet(),
    );
    final granted = allow == true && await push.askPermission();
    telemetry.emit(
      TelemetryEvent('push_primer_answered', {
        'choice': allow == true ? 'allow' : 'later',
        'granted': granted,
      }),
    );
  } on Object catch (error, stack) {
    // Notifications are a bonus: booking carries on without them.
    unawaited(reportError(error, stack));
  }
}

/// The primer's content: pops true for "Turn on notifications".
class NotificationPrimerSheet extends StatelessWidget {
  const NotificationPrimerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      key: const Key('notificationPrimer'),
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s20,
        TroskySpacing.s12,
        TroskySpacing.s20,
        TroskySpacing.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Center(child: TroskySheetHandle()),
          const SizedBox(height: TroskySpacing.s16),
          Semantics(
            header: true,
            child: Text(
              l10n.pushPrimerTitle,
              style: TroskyTypography.heading22ExtraBold.copyWith(
                color: TroskyColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s6),
          Text(
            l10n.pushPrimerBody,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s20),
          TroskyButton(
            key: const Key('notificationPrimerAllow'),
            label: l10n.pushPrimerAllow,
            variant: TroskyButtonVariant.primary,
            onPressed: () => Navigator.of(context).pop(true),
          ),
          const SizedBox(height: TroskySpacing.s10),
          TroskyButton(
            label: l10n.pushPrimerLater,
            variant: TroskyButtonVariant.outlinePill,
            onPressed: () => Navigator.of(context).pop(false),
          ),
        ],
      ),
    );
  }
}
