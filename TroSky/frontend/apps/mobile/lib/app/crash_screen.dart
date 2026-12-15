// "Something went wrong" instead of a broken screen.
//
// Two ways in:
//   - A widget fails to build in a release build. Flutter would leave a grey
//     box where it was; [installCrashScreen] makes it ask [CrashBoundary] for
//     the crash screen instead. Debug builds keep Flutter's red error screen.
//   - The app fails to start (main.dart calls [CrashBoundary.failedToStart]).
// "Try again" rebuilds the whole app from scratch, like opening it again:
// the session comes back from secure storage, as it does after a restart.
// Errors still reach crash reporting (crash_reporting.dart) as they did.
//
// No Figma frame: the screen reuses the ticket screen's offline state
// (title heading20Bold, subline body14Regular in textSecondary, an outline
// retry button) so it looks like the app's other error states.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../l10n/app_localizations.dart';
import 'telemetry.dart';

/// Shows the crash screen instead of Flutter's grey box when a widget fails
/// to build. Release and profile builds only, unless [always].
void installCrashScreen({bool always = false}) {
  if (kDebugMode && !always) return;
  ErrorWidget.builder = (details) {
    CrashBoundary._showWhenIdle();
    return const SizedBox.shrink();
  };
}

/// Holds the app, or the crash screen once something has broken.
class CrashBoundary extends StatefulWidget {
  const CrashBoundary({
    required this.child,
    this.onRetry,
    this.telemetry = const ConsoleTelemetryService(),
    super.key,
  }) : _failedToStart = false;

  /// The crash screen straight away: the app couldn't start. "Try again"
  /// calls [onRetry], which starts the app again.
  const CrashBoundary.failedToStart({
    required VoidCallback this.onRetry,
    this.telemetry = const ConsoleTelemetryService(),
    super.key,
  }) : child = const SizedBox.shrink(),
       _failedToStart = true;

  /// The app. Built again from scratch after "Try again".
  final Widget child;

  /// Replaces the default "Try again" (rebuilding [child]).
  final VoidCallback? onRetry;

  /// Outside the app's ProviderScope, so it can't use the provider.
  final TelemetryService telemetry;

  final bool _failedToStart;

  static _CrashBoundaryState? _current;

  /// Shows the crash screen after the current frame: a widget's build is
  /// not the moment to rebuild the app.
  static void _showWhenIdle() {
    final boundary = _current;
    if (boundary == null || boundary._crashed) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (boundary.mounted) boundary._crash('build');
    });
  }

  @override
  State<CrashBoundary> createState() => _CrashBoundaryState();
}

class _CrashBoundaryState extends State<CrashBoundary> {
  bool _crashed = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    CrashBoundary._current = this;
    if (widget._failedToStart) {
      _crashed = true;
      _shown('start');
    }
  }

  @override
  void dispose() {
    if (CrashBoundary._current == this) CrashBoundary._current = null;
    super.dispose();
  }

  void _crash(String cause) {
    if (_crashed) return;
    setState(() => _crashed = true);
    _shown(cause);
  }

  void _shown(String cause) => widget.telemetry.emit(
    TelemetryEvent('crash_screen_shown', {'cause': cause}),
  );

  void _retry() {
    widget.telemetry.emit(TelemetryEvent('crash_screen_retry_tapped'));
    if (widget.onRetry case final retry?) {
      retry();
      return;
    }
    setState(() {
      _crashed = false;
      _generation++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_crashed) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: TroskyTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: CrashScreen(onRetry: _retry),
      );
    }
    // A new key throws the old app away, providers and all.
    return KeyedSubtree(key: ValueKey(_generation), child: widget.child);
  }
}

/// "Something went wrong" and "Try again".
class CrashScreen extends StatelessWidget {
  const CrashScreen({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(TroskySpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.crashTitle,
                    textAlign: TextAlign.center,
                    style: TroskyTypography.heading20Bold.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: TroskySpacing.s8),
                Text(
                  l10n.crashSubline,
                  textAlign: TextAlign.center,
                  style: TroskyTypography.body14Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
                const SizedBox(height: TroskySpacing.s16),
                TroskyButton(
                  label: l10n.crashTryAgain,
                  variant: TroskyButtonVariant.outline,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
