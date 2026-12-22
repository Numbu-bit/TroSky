import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../common/fleet_widgets.dart';
import '../l10n/app_localizations.dart';
import 'layout.dart';
import 'providers.dart';
import 'telemetry.dart';

/// Whether the last session ended because the page wasn't used, so the
/// sign-in page can say so. Cleared by the next sign-in.
class SignedOutForIdle extends Notifier<bool> {
  @override
  bool build() {
    ref.listen(sessionControllerProvider, (_, next) {
      if (next.value is SessionAuthenticated) state = false;
    });
    return false;
  }

  void mark() => state = true;
}

final signedOutForIdleProvider = NotifierProvider<SignedOutForIdle, bool>(
  SignedOutForIdle.new,
);

/// Signs the owner out of a page left open (audit 06, #11): after [limit]
/// without a click, a scroll or a key, with a warning [warnBefore] the end.
/// It sits above every page and dialog.
///
/// Time is read from the clock, not counted, so a laptop that slept
/// through the limit signs out as soon as it wakes.
class IdleSignOut extends ConsumerStatefulWidget {
  const IdleSignOut({super.key, required this.child});

  final Widget child;

  static const limit = Duration(minutes: 30);
  static const warnBefore = Duration(minutes: 2);
  static const checkEvery = Duration(seconds: 10);

  @override
  ConsumerState<IdleSignOut> createState() => _IdleSignOutState();
}

class _IdleSignOutState extends ConsumerState<IdleSignOut>
    with WidgetsBindingObserver {
  Timer? _timer;
  late DateTime _lastUsed = _now();
  bool _warning = false;

  DateTime _now() => ref.read(clockProvider)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    HardwareKeyboard.instance.addHandler(_onKey);
    ref.listenManual(sessionControllerProvider, (previous, next) {
      final signedIn = next.value is SessionAuthenticated;
      if (signedIn == (_timer != null)) return;
      _timer?.cancel();
      _timer = signedIn
          ? Timer.periodic(IdleSignOut.checkEvery, (_) => _check())
          : null;
      _lastUsed = _now();
      if (_warning) setState(() => _warning = false);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onKey);
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  void _onPointer(PointerEvent event) {
    // Once warned, only the button (or a key) answers.
    if (_warning) return;
    if (event is PointerDownEvent || event is PointerSignalEvent) _used();
  }

  bool _onKey(KeyEvent event) {
    if (_warning) {
      _stay();
    } else {
      _used();
    }
    return false;
  }

  /// A click after the limit passed (the tab was asleep) doesn't revive
  /// the session: it is checked first.
  void _used() {
    if (_timer != null && _now().difference(_lastUsed) >= IdleSignOut.limit) {
      _check();
      return;
    }
    _lastUsed = _now();
  }

  void _stay() {
    if (_now().difference(_lastUsed) >= IdleSignOut.limit) {
      _check();
      return;
    }
    _lastUsed = _now();
    setState(() => _warning = false);
  }

  void _check() {
    if (!mounted || _timer == null) return;
    final idle = _now().difference(_lastUsed);
    if (idle >= IdleSignOut.limit) {
      _timer?.cancel();
      _timer = null;
      ref.read(telemetryProvider).emit(TelemetryEvent('fleet_idle_signed_out'));
      ref.read(signedOutForIdleProvider.notifier).mark();
      // The warning stays over the page until the session has ended.
      setState(() => _warning = true);
      unawaited(
        ref.read(sessionControllerProvider.notifier).signOut().whenComplete(() {
          if (mounted) setState(() => _warning = false);
        }),
      );
    } else if (!_warning &&
        idle >= IdleSignOut.limit - IdleSignOut.warnBefore) {
      ref.read(telemetryProvider).emit(TelemetryEvent('fleet_idle_warned'));
      setState(() => _warning = true);
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      // The page keeps its place in the tree, so what was typed stays.
      // Nothing in it can be read out or pressed from the keyboard while
      // the warning covers it.
      ExcludeSemantics(
        excluding: _warning,
        child: ExcludeFocus(excluding: _warning, child: widget.child),
      ),
      if (_warning) ...[
        const Positioned.fill(
          child: ModalBarrier(dismissible: false, color: TroskyColors.blackA55),
        ),
        Positioned.fill(child: _Warning(onStay: _stay)),
      ],
    ],
  );
}

class _Warning extends StatelessWidget {
  const _Warning({required this.onStay});

  final VoidCallback onStay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(TroskySpacing.s16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: FleetLayout.formWidth),
          child: Material(
            color: TroskyColors.surface,
            borderRadius: BorderRadius.circular(TroskyRadii.r24),
            child: Padding(
              padding: const EdgeInsets.all(TroskySpacing.s28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(
                      l10n.idleTitle,
                      style: TroskyTypography.heading20ExtraBold.copyWith(
                        color: TroskyColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s8),
                  Text(
                    l10n.idleBody(IdleSignOut.warnBefore.inMinutes),
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s20),
                  FleetActionButton(label: l10n.idleStay, onPressed: onStay),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
