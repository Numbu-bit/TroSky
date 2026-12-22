import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/crash_reporting.dart';
import '../../app/push/push_service.dart';
import '../../app/routes.dart';
import '../../l10n/app_localizations.dart';
import '../application/booking_requests.dart';
import '../application/request_alert.dart';
import '../presentation/widgets/driver_widgets.dart';

/// The driver's tabs (D1's tab bar): Home, Trips, Earnings, Profile.
///
/// While the driver is online, a new booking request alerts them on any
/// tab, as other ride apps do: a buzz, a ringing notification
/// ([RequestAlert], decision 46), and the request screen opens (unless it
/// is open already). Requests expire within minutes, so a banner on Home
/// alone is easy to miss.
class DriverShell extends ConsumerStatefulWidget {
  const DriverShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const int homeIndex = 0;

  @override
  ConsumerState<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends ConsumerState<DriverShell> {
  /// Requests the driver has already been alerted to.
  final Set<String> _alerted = {};

  @override
  void initState() {
    super.initState();
    // The notification channel, and Android 13's permission prompt, now
    // rather than over the first request. A driver needs notifications to
    // work, so they're asked here; then push registers (sign-in itself no
    // longer prompts, audit 01 #11).
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (bookingRequestsEnabled) {
        await ref.read(requestAlertProvider).prepare();
      }
      if (!mounted) return;
      final push = ref.read(pushServiceProvider);
      if (push != null) {
        unawaited(
          push.askPermission().then<void>(
            (_) {},
            onError: (Object error, StackTrace stack) =>
                reportError(error, stack),
          ),
        );
      }
    });
  }

  void _onRequests(List<PendingRequest> requests) {
    final fresh = newRequestIds(_alerted, requests);
    final hadAlerted = _alerted.isNotEmpty;
    // Forget answered or expired ones, so the set stays small.
    _alerted
      ..retainAll({for (final p in requests) p.request.bookingId})
      ..addAll(fresh);
    if (requests.isEmpty && hadAlerted) {
      unawaited(ref.read(requestAlertProvider).cancel());
    }
    if (fresh.isEmpty || !mounted) return;
    HapticFeedback.vibrate();
    final l10n = AppLocalizations.of(context);
    unawaited(
      ref
          .read(requestAlertProvider)
          .ring(
            title: l10n.driverRequestsWaiting(requests.length),
            body: l10n.driverRequestAlertBody,
          ),
    );
    if (!RequestScreenTracker.isOpen) {
      context.pushNamed(AppRoute.driverRequests.name);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (bookingRequestsEnabled) {
      ref.listen(bookingRequestsProvider, (_, next) {
        if (next.value case final requests?) _onRequests(requests);
      });
    }
    final l10n = AppLocalizations.of(context);
    final shell = widget.shell;
    final onHome = shell.currentIndex == DriverShell.homeIndex;
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(DriverShell.homeIndex);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: AnnotatedRegion<SystemUiOverlayStyle>(
          value: TroskySystemUi.darkIcons,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const DriverOfflineBanner(),
              TroskyTabBar(
                items: [
                  TroskyTabItem(
                    icon: (color) => TroskyIcons.house(color: color),
                    label: l10n.tabHome,
                  ),
                  TroskyTabItem(
                    icon: (color) => TroskyIcons.map(color: color),
                    label: l10n.tabTrips,
                  ),
                  TroskyTabItem(
                    icon: (color) =>
                        TroskyIcons.banknote(color: color, size: 24),
                    label: l10n.driverTabEarnings,
                  ),
                  TroskyTabItem(
                    icon: (color) => TroskyIcons.userRound(color: color),
                    label: l10n.tabProfile,
                  ),
                ],
                currentIndex: shell.currentIndex,
                onSelected: (index) => shell.goBranch(
                  index,
                  initialLocation: index == shell.currentIndex,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
