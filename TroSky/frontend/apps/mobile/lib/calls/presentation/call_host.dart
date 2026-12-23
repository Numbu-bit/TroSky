import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../application/call_controller.dart';
import '../application/call_listener.dart';
import 'call_screen.dart';

/// Shows the call over whatever screen is open, or as a bar at the top while
/// the person uses the app, and keeps the phone listening for calls.
///
/// It sits at the app root, above the router: a call outlives any screen.
class CallHost extends ConsumerStatefulWidget {
  const CallHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<CallHost> createState() => _CallHostState();
}

class _CallHostState extends ConsumerState<CallHost>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Before the router's own (it is built under this), so Android back
    // reaches the call first.
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Whether the screens under the call have something to go back to, as
  /// they last said.
  bool _screensHandleBack = false;

  /// On a first screen, such as Home, Android closes the app on back without
  /// asking Flutter, and the call with it: say that back is handled here
  /// while the call covers the app.
  void _claimBack(bool covered) => unawaited(
    SystemNavigator.setFrameworkHandlesBack(covered || _screensHandleBack),
  );

  bool _onNavigation(NavigationNotification notification) {
    _screensHandleBack = notification.canHandlePop;
    final call = ref.read(callControllerProvider);
    // Under a call it would undo [_claimBack].
    return call != null && !call.minimised;
  }

  /// Back leaves the call going behind the app, and closes one that is over.
  @override
  Future<bool> didPopRoute() async {
    final call = ref.read(callControllerProvider);
    if (call == null || call.minimised) return false;
    final calls = ref.read(callControllerProvider.notifier);
    call.live ? calls.minimise(true) : calls.dismiss();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref
      ..watch(callListenerProvider)
      ..listen(callControllerProvider, (before, now) {
        // A keyboard would lie over the buttons.
        if (before == null && now != null) {
          FocusManager.instance.primaryFocus?.unfocus();
        }
        final covered = now != null && !now.minimised;
        if (covered != (before != null && !before.minimised)) {
          _claimBack(covered);
        }
      });
    ref.read(callControllerProvider.notifier).words = (
      driverCalling: l10n.callNotifyDriver,
      passengerCalling: l10n.callNotifyPassenger,
      tapToAnswer: l10n.callNotifyBody,
      onCall: l10n.callNotifyOngoing,
      tapToReturn: l10n.callNotifyReturn,
    );
    final call = ref.watch(callControllerProvider);
    final bar = call != null && call.minimised;
    final covered = call != null && !call.minimised;
    return Stack(
      children: [
        // As the app lock does: the screens stay as they were, but aren't
        // painted, tapped or read out under the call.
        Visibility(
          visible: !covered,
          maintainState: true,
          child: Column(
            children: [
              if (bar) _CallBar(call: call),
              Expanded(
                child: MediaQuery.removePadding(
                  context: context,
                  removeTop: bar,
                  child: NotificationListener<NavigationNotification>(
                    onNotification: _onNavigation,
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (covered) Positioned.fill(child: CallScreen(call: call)),
      ],
    );
  }
}

/// "On a call with Kofi. Tap to return." in green under the status bar.
class _CallBar extends ConsumerWidget {
  const _CallBar({required this.call});

  final CallState call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final style = TroskyTypography.body13SemiBold.copyWith(
      color: TroskyColors.white,
    );
    final name = callName(l10n, call);
    return Material(
      color: TroskyColors.greenDark,
      child: InkWell(
        key: const Key('callBar'),
        onTap: () => ref.read(callControllerProvider.notifier).minimise(false),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s16,
                vertical: TroskySpacing.s8,
              ),
              child: Row(
                children: [
                  const Icon(Icons.phone, size: 16, color: TroskyColors.white),
                  const SizedBox(width: TroskySpacing.s8),
                  Expanded(
                    child: Text(switch (call.phase) {
                      CallPhase.incoming => l10n.callReturnIncoming(name),
                      CallPhase.over => l10n.callEnded,
                      _ => l10n.callReturn(name),
                    }, style: style),
                  ),
                  if (call.phase == CallPhase.talking &&
                      call.talkingSince != null)
                    ExcludeSemantics(
                      child: CallTimer(since: call.talkingSince!, style: style),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
