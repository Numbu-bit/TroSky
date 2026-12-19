import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';

/// "You're offline. Showing your last saved details." with Retry, after an
/// offline start (decision 9). The app keeps checking by itself and the
/// banner goes once the backend answers (decision 33); Retry wakes the
/// server again at once and checks the session.
///
/// When the phone has internet but the server didn't answer, it says so
/// instead (decision 29).
///
/// [floating] draws it as a card over a map, on a white base so the map
/// doesn't show through.
class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key, this.floating = false});

  final bool floating;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unreachable =
        ref.watch(serverStatusProvider) == ServerState.unreachable;
    final radius = BorderRadius.circular(floating ? TroskyRadii.r12 : 0);
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: radius,
          boxShadow: floating ? TroskyShadows.mapFab : null,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: TroskyColors.amberA15,
            borderRadius: radius,
          ),
          padding: const EdgeInsets.only(
            left: TroskySpacing.s16,
            right: TroskySpacing.s8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: TroskySpacing.s8,
                  ),
                  child: Text(
                    unreachable
                        ? l10n.serverUnreachableBanner
                        : l10n.offlineBanner,
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                ),
              ),
              TroskyTextLink(
                prompt: '',
                action: l10n.offlineRetry,
                onPressed: () {
                  unawaited(ref.read(serverWakeProvider)?.retry());
                  ref.read(sessionControllerProvider.notifier).restore();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// [OfflineBanner] only when the app started offline or the server doesn't
/// answer (decision 9, decision 29); nothing otherwise. For screens that
/// keep showing what they last loaded.
class SessionOfflineBanner extends ConsumerWidget {
  const SessionOfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = switch (ref.watch(sessionControllerProvider).value) {
      SessionAuthenticated(:final offline) => offline,
      _ => false,
    };
    final unreachable =
        ref.watch(serverStatusProvider) == ServerState.unreachable;
    return offline || unreachable
        ? const OfflineBanner()
        : const SizedBox.shrink();
  }
}
