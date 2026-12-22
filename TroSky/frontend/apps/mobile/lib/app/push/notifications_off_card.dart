import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../passenger/home/application/home_providers.dart';
import '../crash_reporting.dart';
import '../telemetry.dart';
import 'push_service.dart';

/// "This phone blocks our notifications", on top of Notifications >
/// Preferences: the way back after "Not now" on the primer (decision 64).
/// The first tap shows the system prompt; if the phone no longer shows it,
/// or it is refused, the button opens the phone's settings for the app.
/// Gone once notifications are allowed, and in builds without push.
class NotificationsOffCard extends ConsumerStatefulWidget {
  const NotificationsOffCard({super.key});

  @override
  ConsumerState<NotificationsOffCard> createState() =>
      _NotificationsOffCardState();
}

class _NotificationsOffCardState extends ConsumerState<NotificationsOffCard> {
  late final AppLifecycleListener _lifecycle;
  bool _off = false;
  bool _refused = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // Back from the phone's settings: look again.
    _lifecycle = AppLifecycleListener(onResume: () => unawaited(_check()));
    unawaited(_check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final push = ref.read(pushServiceProvider);
    if (push == null) return;
    try {
      final allowed = await push.permitted();
      // Allowed in the settings: register this phone now, not at the next
      // start.
      if (allowed && _off) await push.signedIn();
      if (mounted) setState(() => _off = !allowed);
    } on Object catch (error, stack) {
      unawaited(reportError(error, stack));
    }
  }

  Future<void> _turnOn() async {
    final push = ref.read(pushServiceProvider);
    if (push == null || _busy) return;
    final telemetry = ref.read(telemetryProvider);
    if (_refused) {
      telemetry.emit(TelemetryEvent('notifications_settings_opened'));
      await ref.read(locationServiceProvider).openAppSettings();
      return;
    }
    setState(() => _busy = true);
    var granted = false;
    try {
      granted = await push.askPermission();
    } on Object catch (error, stack) {
      unawaited(reportError(error, stack));
    }
    telemetry.emit(
      TelemetryEvent('notifications_off_answered', {'granted': granted}),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _off = !granted;
      _refused = !granted;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_off) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: TroskySpacing.s16),
      padding: const EdgeInsets.all(TroskySpacing.s16),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        border: Border.all(color: TroskyColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.notifOffTitle,
            style: TroskyTypography.body14SemiBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            _refused ? l10n.notifOffSettingsBody : l10n.notifOffBody,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          TroskyButton(
            label: _refused ? l10n.notifOffOpenSettings : l10n.notifOffTurnOn,
            variant: TroskyButtonVariant.outline,
            onPressed: _busy ? null : _turnOn,
          ),
        ],
      ),
    );
  }
}
