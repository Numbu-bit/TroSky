// The app lock's screen and its setting (decision 53).
//
// [AppLockGate] sits at the app root, above the router's Navigator. While
// the lock is on and locked it hides the app (not painted, no taps, nothing
// for a screen reader) behind [AppLockScreen], and asks for the phone's
// fingerprint, face or PIN once on its own. SOS stays one tap away: it opens
// the SOS screen in the lock's own Navigator, over the lock screen, so the
// app underneath is never painted (not during the transition, not during a
// back swipe). Closing it shows the lock screen again.
//
// No Figma frame: the lock screen reuses the crash screen's layout (centred
// heading20Bold title, body14Regular subline in textSecondary) with the
// existing lucide lock icon, a primary Unlock button, the danger button for
// SOS and a text Sign out. The setting is a row with the switch the
// notification settings already use.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';
import '../passenger/safety/domain/safety_args.dart';
import '../passenger/safety/presentation/sos_screen.dart';
import 'app_lock.dart';
import 'routes.dart';
import 'telemetry.dart';

Widget _defaultSosScreen(BuildContext context) =>
    const SosScreen(args: SosArgs());

class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    super.key,
    required this.child,
    this.sos = sosEnabled,
    this.sosScreen = _defaultSosScreen,
  });

  /// The SOS screen shown over the lock. A seam for tests.
  final WidgetBuilder sosScreen;

  final Widget child;

  /// Whether SOS is offered on the lock screen (builds with SOS).
  final bool sos;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  final _lockNavigator = GlobalKey<NavigatorState>();
  late final AppLifecycleListener _lifecycle;
  GoRouter? _router;

  /// The lock asked on its own since it last locked; later asks wait for
  /// the Unlock button, so a cancelled prompt doesn't come straight back.
  bool _autoPrompted = false;

  /// SOS is open over the lock screen (in the lock's own Navigator).
  bool _sosOverLock = false;
  bool _splashOnTop = false;

  static const _lockPageKey = ValueKey('appLockPage');
  static const _sosPageKey = ValueKey('appLockSosPage');

  @override
  void initState() {
    super.initState();
    // Added before the router's back button dispatcher (the router is built
    // under this widget), so Android back reaches the lock first.
    WidgetsBinding.instance.addObserver(this);
    _lifecycle = AppLifecycleListener(
      onHide: () => ref.read(appLockProvider.notifier).noteBackgrounded(),
      onResume: () {
        if (ref.read(appLockProvider.notifier).noteResumed()) {
          _emit('app_lock_shown', {'cause': 'resume'});
        }
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _lifecycle.dispose();
    _router?.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  void _watchRouter(GoRouter router) {
    if (identical(router, _router)) return;
    _router?.routerDelegate.removeListener(_onRoute);
    _router = router..routerDelegate.addListener(_onRoute);
    _splashOnTop = _topIs(router, AppRoute.splash);
  }

  void _onRoute() {
    // The router can change during a build (its first route): look after
    // the frame instead of rebuilding mid-build.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _onRoute());
      return;
    }
    final router = _router;
    if (router == null || !mounted) return;
    final splash = _topIs(router, AppRoute.splash);
    if (splash != _splashOnTop && mounted) {
      setState(() => _splashOnTop = splash);
    }
  }

  /// Android back while the lock covers the app: closes SOS if it's open
  /// over the lock, and otherwise does nothing. It never reaches the hidden
  /// app's routes.
  @override
  Future<bool> didPopRoute() async {
    if (ref.read(appLockProvider) != AppLockState.locked) return false;
    if (_sosOverLock) await _lockNavigator.currentState?.maybePop();
    return true;
  }

  static bool _topIs(GoRouter router, AppRoute route) {
    final config = router.routerDelegate.currentConfiguration;
    if (config.isEmpty) return false;
    return config.last.matchedLocation == route.path;
  }

  void _emit(String name, [Map<String, Object> props = const {}]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, props));

  Future<void> _unlock({required bool auto}) async {
    final l10n = AppLocalizations.of(context);
    if (auto) _autoPrompted = true;
    final lock = ref.read(appLockProvider.notifier);
    // A second tap while the prompt is up isn't a failed unlock.
    if (lock.prompting) return;
    final ok = await lock.unlock(l10n.appLockPromptUnlock);
    if (!mounted) return;
    _emit(ok ? 'app_lock_unlocked' : 'app_lock_unlock_failed', {'auto': auto});
  }

  void _sos() {
    _emit('app_lock_sos_tapped');
    setState(() => _sosOverLock = true);
  }

  Future<void> _signOut() async {
    _emit('app_lock_sign_out_tapped');
    await ref.read(sessionControllerProvider.notifier).signOut();
  }

  @override
  Widget build(BuildContext context) {
    _watchRouter(ref.watch(routerProvider));
    ref.listen<AppLockState>(appLockProvider, (prev, next) {
      if (next != AppLockState.locked) {
        _autoPrompted = false;
        _sosOverLock = false;
      } else if (prev == AppLockState.checking) {
        _emit('app_lock_shown', {'cause': 'start'});
      }
    });
    final lock = ref.watch(appLockProvider);
    // While the setting is read, the splash (nothing private on it) stays
    // in view: no white flash on every start. Anything else is covered.
    final covered = switch (lock) {
      AppLockState.checking => !_splashOnTop,
      AppLockState.locked => true,
      _ => false,
    };
    if (covered && lock == AppLockState.locked && !_autoPrompted) {
      _autoPrompted = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_unlock(auto: true));
      });
    }
    return Stack(
      children: [
        // Kept alive (navigation and screens stay as they were) but not
        // painted, tappable or read out while covered.
        Visibility(visible: !covered, maintainState: true, child: widget.child),
        if (covered)
          Positioned.fill(
            child: lock == AppLockState.checking
                ? const ColoredBox(color: TroskyColors.surface)
                // Its own messenger (no snackbars from the app's work land
                // on the lock) and Navigator (SOS opens over the lock
                // screen, never over the app).
                : ScaffoldMessenger(
                    child: Navigator(
                      key: _lockNavigator,
                      pages: [
                        MaterialPage<void>(
                          key: _lockPageKey,
                          child: AppLockScreen(
                            onUnlock: () => unawaited(_unlock(auto: false)),
                            onSos: widget.sos ? _sos : null,
                            onSignOut: () => unawaited(_signOut()),
                          ),
                        ),
                        if (widget.sos && _sosOverLock)
                          MaterialPage<void>(
                            key: _sosPageKey,
                            child: Builder(builder: widget.sosScreen),
                          ),
                      ],
                      onDidRemovePage: (page) {
                        if (page.key == _sosPageKey && mounted) {
                          setState(() => _sosOverLock = false);
                        }
                      },
                    ),
                  ),
          ),
      ],
    );
  }
}

/// "TroSky is locked", Unlock, SOS and Sign out.
class AppLockScreen extends StatelessWidget {
  const AppLockScreen({
    super.key,
    required this.onUnlock,
    required this.onSos,
    required this.onSignOut,
  });

  final VoidCallback onUnlock;

  /// Null hides SOS (builds without it).
  final VoidCallback? onSos;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        key: const Key('appLockScreen'),
        backgroundColor: TroskyColors.surface,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(TroskySpacing.s24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: TroskyIcons.lock(
                            color: TroskyColors.green,
                            size: 48,
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s16),
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.appLockTitle,
                            textAlign: TextAlign.center,
                            style: TroskyTypography.heading20Bold.copyWith(
                              color: TroskyColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s8),
                        Text(
                          l10n.appLockSubline,
                          textAlign: TextAlign.center,
                          style: TroskyTypography.body14Regular.copyWith(
                            color: TroskyColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: TroskySpacing.s24),
                        SizedBox(
                          width: double.infinity,
                          child: TroskyButton(
                            key: const Key('appLockUnlock'),
                            label: l10n.appLockUnlock,
                            variant: TroskyButtonVariant.primary,
                            onPressed: onUnlock,
                          ),
                        ),
                        TextButton(
                          key: const Key('appLockSignOut'),
                          onPressed: onSignOut,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          child: Text(
                            l10n.appLockSignOut,
                            style: TroskyTypography.body14SemiBold.copyWith(
                              color: TroskyColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (onSos case final sos?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TroskySpacing.s24,
                    0,
                    TroskySpacing.s24,
                    TroskySpacing.s16,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: TroskyButton(
                      key: const Key('appLockSos'),
                      label: l10n.appLockSos,
                      variant: TroskyButtonVariant.danger,
                      onPressed: sos,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The "App lock" row with its switch: Profile → Privacy & security, and
/// the driver Profile. Turning it either way asks for the fingerprint, face
/// or PIN first. Greyed out, with a reason, when the phone has no screen
/// lock.
class AppLockSwitchTile extends ConsumerStatefulWidget {
  const AppLockSwitchTile({super.key, this.from = 'profile'});

  /// For telemetry: `profile` or `driver_profile`.
  final String from;

  @override
  ConsumerState<AppLockSwitchTile> createState() => _AppLockSwitchTileState();
}

class _AppLockSwitchTileState extends ConsumerState<AppLockSwitchTile> {
  bool? _supported;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_checkSupport());
  }

  Future<void> _checkSupport() async {
    final ok = await ref.read(appLockProvider.notifier).supported();
    if (mounted) setState(() => _supported = ok);
  }

  Future<void> _toggle(bool on) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);
    setState(() => _busy = true);
    final lock = ref.read(appLockProvider.notifier);
    final result = on
        ? await lock.enable(l10n.appLockPromptEnable)
        : await lock.disable(l10n.appLockPromptDisable);
    if (!mounted) return;
    setState(() => _busy = false);
    final props = {'enabled': on, 'from': widget.from};
    final telemetry = ref.read(telemetryProvider);
    switch (result) {
      case AppLockAuthResult.matched:
        telemetry.emit(TelemetryEvent('app_lock_toggled', props));
        messenger?.showSnackBar(
          SnackBar(
            content: Text(on ? l10n.appLockTurnedOn : l10n.appLockTurnedOff),
          ),
        );
      case AppLockAuthResult.cancelled:
        // The person said no: nothing to tell them.
        telemetry.emit(TelemetryEvent('app_lock_toggle_cancelled', props));
      case AppLockAuthResult.unavailable:
        telemetry.emit(TelemetryEvent('app_lock_toggle_unavailable', props));
        messenger?.showSnackBar(
          SnackBar(content: Text(l10n.appLockUnavailable)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(appLockProvider);
    final on = state == AppLockState.locked || state == AppLockState.unlocked;
    final supported = _supported;
    final canToggle = supported == true && !_busy;
    final description = supported == false
        ? l10n.appLockUnsupported
        : l10n.appLockDescription;
    return MergeSemantics(
      // The whole row toggles, as a settings row does, not only the switch
      // (found in the 21 Dec phone test).
      child: InkWell(
        key: const Key('appLockRow'),
        onTap: canToggle ? () => unawaited(_toggle(!on)) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s14,
              vertical: TroskySpacing.s8,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Icon(
                    Icons.fingerprint,
                    size: 20,
                    color: TroskyColors.navySlate,
                  ),
                ),
                const SizedBox(width: TroskySpacing.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.appLockSetting,
                        style: TroskyTypography.body13Regular.copyWith(
                          color: TroskyColors.textPrimary,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: TroskySpacing.s2),
                        child: Text(
                          description,
                          style: TroskyTypography.body12Regular.copyWith(
                            color: TroskyColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Switch(
                  key: const Key('appLockSwitch'),
                  value: on,
                  onChanged: canToggle ? (v) => unawaited(_toggle(v)) : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
