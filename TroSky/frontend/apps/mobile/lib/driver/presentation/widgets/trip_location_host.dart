import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../../../l10n/app_localizations.dart';
import '../../application/trip_location_reporter.dart';

/// Keeps [tripLocationReporterProvider] running while a driver is signed
/// in to the driver interface, on any tab and while the app is in the
/// background. Nothing to see: the trip screen shows the reporter's state.
class TripLocationHost extends ConsumerWidget {
  const TripLocationHost({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final driver = ref.watch(appModeControllerProvider).value == AppMode.driver;
    final signedIn = switch (ref.watch(sessionControllerProvider).value) {
      final SessionAuthenticated session => sessionAllowsMode(
        session,
        AppMode.driver,
      ),
      _ => false,
    };
    if (driver && signedIn) {
      ref.watch(tripLocationReporterProvider);
      final l10n = AppLocalizations.of(context);
      ref
          .read(tripLocationReporterProvider.notifier)
          .setNotification(
            title: l10n.driverGpsNotificationTitle,
            text: l10n.driverGpsNotificationText,
          );
    }
    return child;
  }
}
