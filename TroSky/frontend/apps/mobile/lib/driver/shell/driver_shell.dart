import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../l10n/app_localizations.dart';
import '../presentation/widgets/driver_widgets.dart';

/// The driver's tabs (D1's tab bar): Home, Trips, Earnings, Profile.
class DriverShell extends StatelessWidget {
  const DriverShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  static const int homeIndex = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onHome = shell.currentIndex == homeIndex;
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(homeIndex);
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
