import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/app_providers.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/home/application/home_providers.dart';
import '../application/call_controller.dart';

/// Who the other person is: their first name, else their part in the trip.
String callName(AppLocalizations l10n, CallState call) =>
    call.name ??
    (call.withDriver ? l10n.callYourDriver : l10n.callYourPassenger);

String _status(AppLocalizations l10n, CallState call) => switch (call.phase) {
  CallPhase.starting => l10n.callCalling,
  CallPhase.ringing => l10n.callRinging,
  CallPhase.incoming => l10n.callIncoming,
  CallPhase.connecting || CallPhase.talking => l10n.callConnecting,
  CallPhase.reconnecting => l10n.callReconnecting,
  CallPhase.over => switch (call.end) {
    CallEnd.hungUp || null => l10n.callEnded,
    CallEnd.declined => l10n.callDeclined,
    CallEnd.noAnswer => l10n.callNoAnswer,
    CallEnd.callerGaveUp => l10n.callGaveUp,
    CallEnd.answeredElsewhere => l10n.callElsewhere,
    CallEnd.busy => l10n.callBusy,
    CallEnd.closed => l10n.callClosed,
    CallEnd.unavailable => l10n.callUnavailable,
    CallEnd.noMicrophone => l10n.callNoMicrophone,
    CallEnd.offline => l10n.callOffline,
    CallEnd.tooMany => l10n.callTooMany,
    CallEnd.lost => l10n.callLost,
    CallEnd.failed => l10n.callFailed,
  },
};

/// A call with the driver or a passenger, from ringing to hanging up. No
/// Figma frame: the navy header's gradient, the driver's initial and the
/// round buttons of live tracking (P-11), larger.
class CallScreen extends ConsumerWidget {
  const CallScreen({super.key, required this.call});

  final CallState call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final calls = ref.read(callControllerProvider.notifier);
    final name = callName(l10n, call);
    final statusStyle = TroskyTypography.body16Regular.copyWith(
      color: TroskyColors.whiteA85,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        key: const Key('callScreen'),
        backgroundColor: TroskyColors.navy,
        body: DecoratedBox(
          decoration: BoxDecoration(gradient: TroskyGradients.navyHeader),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(TroskySpacing.s24),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: CircleAvatar(
                                radius: 48,
                                backgroundColor: TroskyColors.whiteA10,
                                child: Text(
                                  name.characters.first.toUpperCase(),
                                  textScaler: TextScaler.noScaling,
                                  style: TroskyTypography.heading38ExtraBold
                                      .copyWith(color: TroskyColors.white),
                                ),
                              ),
                            ),
                            const SizedBox(height: TroskySpacing.s20),
                            Semantics(
                              header: true,
                              child: Text(
                                name,
                                textAlign: TextAlign.center,
                                style: TroskyTypography.heading24ExtraBold
                                    .copyWith(color: TroskyColors.white),
                              ),
                            ),
                            if (call.name != null) ...[
                              const SizedBox(height: TroskySpacing.s4),
                              Text(
                                call.withDriver
                                    ? l10n.callYourDriver
                                    : l10n.callYourPassenger,
                                style: TroskyTypography.body14Regular.copyWith(
                                  color: TroskyColors.whiteA75,
                                ),
                              ),
                            ],
                            const SizedBox(height: TroskySpacing.s16),
                            if (call.phase == CallPhase.talking &&
                                call.talkingSince != null)
                              CallTimer(
                                since: call.talkingSince!,
                                style: statusStyle,
                              )
                            else
                              Semantics(
                                liveRegion: true,
                                child: Text(
                                  _status(l10n, call),
                                  key: const Key('callStatus'),
                                  textAlign: TextAlign.center,
                                  style: statusStyle,
                                ),
                              ),
                            if (call.live) ...[
                              const SizedBox(height: TroskySpacing.s8),
                              Text(
                                l10n.callNumbersHidden,
                                textAlign: TextAlign.center,
                                style: TroskyTypography.body13Regular.copyWith(
                                  color: TroskyColors.whiteA75,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s16),
                  switch (call.phase) {
                    CallPhase.incoming => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RoundButton(
                          key: const Key('callDecline'),
                          icon: Icons.call_end,
                          label: l10n.callDecline,
                          fill: TroskyColors.redDark,
                          onTap: calls.hangUp,
                        ),
                        _RoundButton(
                          key: const Key('callAnswer'),
                          icon: Icons.phone,
                          label: l10n.callAnswer,
                          fill: TroskyColors.greenDark,
                          onTap: () => unawaited(calls.answer()),
                        ),
                      ],
                    ),
                    CallPhase.over => _After(call: call),
                    _ => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RoundButton(
                          key: const Key('callMute'),
                          icon: call.muted ? Icons.mic_off : Icons.mic,
                          label: l10n.callMute,
                          on: call.muted,
                          onTap: calls.toggleMute,
                        ),
                        _RoundButton(
                          key: const Key('callHangUp'),
                          icon: Icons.call_end,
                          label: l10n.callHangUp,
                          fill: TroskyColors.redDark,
                          onTap: calls.hangUp,
                        ),
                        _RoundButton(
                          key: const Key('callSpeaker'),
                          icon: Icons.volume_up,
                          label: l10n.callSpeaker,
                          on: call.speaker,
                          onTap: calls.toggleSpeaker,
                        ),
                      ],
                    ),
                  },
                  // The map and SOS stay within reach during a call.
                  if (call.live) ...[
                    const SizedBox(height: TroskySpacing.s16),
                    TextButton(
                      key: const Key('callMinimise'),
                      onPressed: () => calls.minimise(true),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        foregroundColor: TroskyColors.white,
                      ),
                      child: Text(
                        l10n.callMinimise,
                        style: TroskyTypography.body14SemiBold,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// What can be done once a call is over; nothing when it closes by itself.
class _After extends ConsumerWidget {
  const _After({required this.call});

  final CallState call;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final calls = ref.read(callControllerProvider.notifier);
    final end = call.end;
    if (end == null || end.closesItself) return const SizedBox(height: 64);
    final again = end.canRetry && call.bookingId != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (end == CallEnd.noMicrophone) ...[
          TroskyButton(
            label: l10n.callOpenSettings,
            variant: TroskyButtonVariant.primary,
            onPressed: () =>
                ref.read(locationServiceProvider).openAppSettings(),
          ),
          const SizedBox(height: TroskySpacing.s12),
        ] else if (again) ...[
          TroskyButton(
            label: l10n.callAgain,
            variant: TroskyButtonVariant.primary,
            onPressed: calls.retry,
          ),
          const SizedBox(height: TroskySpacing.s12),
        ],
        TroskyButton(
          label: l10n.callClose,
          variant: TroskyButtonVariant.outlinePill,
          onPressed: () async => calls.dismiss(),
        ),
      ],
    );
  }
}

/// How long the two have talked, as 0:42.
class CallTimer extends ConsumerStatefulWidget {
  const CallTimer({super.key, required this.since, required this.style});

  final DateTime since;
  final TextStyle style;

  @override
  ConsumerState<CallTimer> createState() => _CallTimerState();
}

class _CallTimerState extends ConsumerState<CallTimer> {
  late final Timer _tick = Timer.periodic(
    const Duration(seconds: 1),
    (_) => setState(() {}),
  );

  @override
  void initState() {
    super.initState();
    _tick;
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = ref
        .read(clockProvider)()
        .difference(widget.since)
        .inSeconds
        .clamp(0, 24 * 60 * 60);
    return Text(
      '${seconds ~/ 60}:${'${seconds % 60}'.padLeft(2, '0')}',
      style: widget.style.copyWith(
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.fill,
    this.on,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Null: a toggle, white while [on].
  final Color? fill;
  final bool? on;

  @override
  Widget build(BuildContext context) {
    final lit = on ?? false;
    return Expanded(
      child: Semantics(
        button: true,
        toggled: on,
        label: label,
        onTap: onTap,
        excludeSemantics: true,
        child: TroskyPressable(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      fill ??
                      (lit ? TroskyColors.white : TroskyColors.whiteA10),
                ),
                child: Icon(
                  icon,
                  size: 28,
                  color: lit ? TroskyColors.navy : TroskyColors.white,
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TroskyTypography.body13Medium.copyWith(
                  color: TroskyColors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
