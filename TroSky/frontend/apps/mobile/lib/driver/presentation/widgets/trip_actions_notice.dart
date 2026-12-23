import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../application/trip_actions.dart';
import 'driver_widgets.dart';

/// Says that something the driver did is still on the phone only (with
/// "Try now"), or that the server refused it afterwards (with "OK"). On
/// Driver Home and the trip screen; nothing when all is sent.
class TripActionsNotice extends ConsumerWidget {
  const TripActionsNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(tripActionsProvider);
    final actions = ref.read(tripActionsProvider.notifier);
    if (state.refused case (:final action, :final failure)) {
      return _Bar(
        color: TroskyColors.redA10,
        textColor: TroskyColors.textRedOnTint,
        text: l10n.driverActionRefused(
          _name(l10n, action.kind),
          driverFailureMessage(context, failure),
        ),
        action: MaterialLocalizations.of(context).okButtonLabel,
        onAction: actions.dismissRefused,
      );
    }
    if (!state.stuck || state.waiting.isEmpty) return const SizedBox.shrink();
    return _Bar(
      color: TroskyColors.amberA10,
      textColor: TroskyColors.textAmber,
      text: state.waiting.length == 1
          ? l10n.driverActionWaiting(_name(l10n, state.waiting.single.kind))
          : l10n.driverActionsWaiting(state.waiting.length),
      action: l10n.driverActionTryNow,
      onAction: () => unawaited(actions.retry()),
    );
  }

  static String _name(AppLocalizations l10n, TripActionKind kind) =>
      switch (kind) {
        TripActionKind.start => l10n.driverStartTrip,
        TripActionKind.pause => l10n.driverPauseTrip,
        TripActionKind.resume => l10n.driverResumeTrip,
        TripActionKind.end => l10n.driverCompleteTrip,
        TripActionKind.dropOff => l10n.driverDropOff,
        TripActionKind.noShow => l10n.driverNoShow,
        TripActionKind.cashReceived => l10n.driverCashReceived,
        TripActionKind.cashNotReceived => l10n.driverCashNotPaid,
      };
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.color,
    required this.textColor,
    required this.text,
    required this.action,
    required this.onAction,
  });

  final Color color;
  final Color textColor;
  final String text;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => Container(
    color: color,
    padding: const EdgeInsets.only(left: TroskySpacing.s16),
    child: Row(
      children: [
        Expanded(
          child: Semantics(
            liveRegion: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s10),
              child: Text(
                text,
                style: TroskyTypography.body12SemiBold.copyWith(
                  color: textColor,
                ),
              ),
            ),
          ),
        ),
        TextButton(
          onPressed: onAction,
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: textColor,
          ),
          child: Text(action),
        ),
      ],
    ),
  );
}
