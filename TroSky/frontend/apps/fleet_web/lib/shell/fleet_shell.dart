import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/routes.dart';
import '../app/telemetry.dart';
import '../fleet/fleet_providers.dart';
import '../fleet/new_fleet_dialog.dart';
import '../l10n/app_localizations.dart';

/// The fleet console's frame (derived from A:Shell): the navy sidebar with
/// the fleet picker, the pages and the company; on a narrow window, a top
/// bar and D1's tab bar instead.
class FleetShell extends ConsumerWidget {
  const FleetShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  static const _pages = [
    FleetRoute.overview,
    FleetRoute.vehicles,
    FleetRoute.drivers,
    FleetRoute.earnings,
    FleetRoute.alerts,
  ];

  /// The selected page; -1 on Account, which isn't a tab.
  int get _current {
    if (location.startsWith(FleetRoute.vehicles.path)) return 1;
    if (location.startsWith(FleetRoute.drivers.path)) return 2;
    if (location.startsWith(FleetRoute.earnings.path)) return 3;
    if (location.startsWith(FleetRoute.alerts.path)) return 4;
    if (location.startsWith(FleetRoute.account.path)) return -1;
    return 0;
  }

  static String _label(AppLocalizations l10n, FleetRoute page) =>
      switch (page) {
        FleetRoute.vehicles => l10n.navVehicles,
        FleetRoute.drivers => l10n.navDrivers,
        FleetRoute.earnings => l10n.navEarnings,
        FleetRoute.alerts => l10n.navAlerts,
        _ => l10n.navOverview,
      };

  static Widget _icon(FleetRoute page, Color color) => switch (page) {
    FleetRoute.vehicles => TroskyIcons.vehicle(color: color),
    FleetRoute.drivers => TroskyIcons.userRound(
      color: color,
      size: FleetLayout.iconSize,
    ),
    FleetRoute.earnings => TroskyIcons.wallet(
      color: color,
      size: FleetLayout.iconSize,
    ),
    FleetRoute.alerts => TroskyIcons.bell(
      color: color,
      size: FleetLayout.iconSize,
    ),
    _ => TroskyIcons.house(color: color, size: FleetLayout.iconSize),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= FleetLayout.tabBarBelow) {
          return Scaffold(
            backgroundColor: TroskyColors.background,
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Sidebar(current: _current),
                Expanded(child: child),
              ],
            ),
          );
        }
        return Scaffold(
          backgroundColor: TroskyColors.background,
          body: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _TopBar(),
                Expanded(child: child),
              ],
            ),
          ),
          bottomNavigationBar: TroskyTabBar(
            items: [
              for (final page in _pages)
                TroskyTabItem(
                  icon: (color) => _icon(page, color),
                  label: _label(l10n, page),
                ),
            ],
            // -1 on Account (not a tab): no tab is lit.
            currentIndex: _current,
            onSelected: (i) => context.go(_pages[i].path),
          ),
        );
      },
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({required this.current});

  final int current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      width: FleetLayout.sidebarWidth,
      child: ColoredBox(
        color: TroskyColors.navy,
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _Brand(),
              const Padding(
                padding: EdgeInsets.fromLTRB(
                  TroskySpacing.s10,
                  TroskySpacing.s12,
                  TroskySpacing.s10,
                  TroskySpacing.s8,
                ),
                child: FleetPicker(onNavy: true),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s10,
                    vertical: TroskySpacing.s4,
                  ),
                  children: [
                    for (final (i, page) in FleetShell._pages.indexed)
                      _NavItem(
                        label: FleetShell._label(l10n, page),
                        icon: (color) => FleetShell._icon(page, color),
                        selected: i == current,
                        onTap: () => context.go(page.path),
                      ),
                  ],
                ),
              ),
              const _Company(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s20,
        TroskySpacing.s20,
        TroskySpacing.s20,
        TroskySpacing.s16,
      ),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: TroskyColors.whiteA06)),
      ),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: TroskyColors.surface,
              borderRadius: BorderRadius.circular(TroskyRadii.r10),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: TroskySpacing.s8,
                vertical: TroskySpacing.s4,
              ),
              child: TroskyLogo.bright(width: FleetLayout.sidebarLogoWidth),
            ),
          ),
          const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.brand,
                  style: TroskyTypography.heading14ExtraBoldH100.copyWith(
                    color: TroskyColors.white,
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Text(
                  l10n.consoleLabel.toUpperCase(),
                  style: TroskyTypography.body11Regular.copyWith(
                    // A:Shell's 35 % white is under 4.5:1 on navy.
                    color: TroskyColors.whiteA70,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Widget Function(Color color) icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // A:Shell's unselected 50 % white is under 4.5:1 on navy; 70 % isn't.
    final color = selected ? TroskyColors.white : TroskyColors.whiteA70;
    return Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s2),
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        excludeSemantics: true,
        onTap: onTap,
        child: Material(
          color: selected ? TroskyColors.whiteA10 : TroskyColors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TroskyRadii.r12),
            side: BorderSide(
              color: selected
                  ? TroskyColors.whiteA06
                  : TroskyColors.transparent,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(TroskyRadii.r12),
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TroskySpacing.s14,
                  vertical: TroskySpacing.s11,
                ),
                child: Row(
                  children: [
                    icon(color),
                    const SizedBox(width: TroskySpacing.s12),
                    Expanded(
                      child: Text(
                        label,
                        style: TroskyTypography.body13Medium.copyWith(
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The company at the foot of the sidebar, and Sign out.
class _Company extends ConsumerWidget {
  const _Company();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(fleetOwnerProvider).value;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s20,
        TroskySpacing.s12,
        TroskySpacing.s10,
        TroskySpacing.s12,
      ),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: TroskyColors.whiteA06)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label:
                  '${owner?.businessName ?? ''}, '
                  '${AppLocalizations.of(context).navAccount}',
              excludeSemantics: true,
              onTap: () => openAccount(context, ref, from: 'sidebar'),
              child: InkWell(
                borderRadius: BorderRadius.circular(TroskyRadii.r10),
                onTap: () => openAccount(context, ref, from: 'sidebar'),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      owner?.businessName ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.body13SemiBold.copyWith(
                        color: TroskyColors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const _SignOut(onNavy: true),
        ],
      ),
    );
  }
}

class _SignOut extends ConsumerWidget {
  const _SignOut({required this.onNavy});

  final bool onNavy;

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
    onPressed: () {
      ref.read(telemetryProvider).emit(TelemetryEvent('fleet_signed_out'));
      ref.read(sessionControllerProvider.notifier).signOut();
    },
    style: TextButton.styleFrom(
      foregroundColor: onNavy
          ? TroskyColors.whiteA70
          : TroskyColors.textGreenOnTint,
      minimumSize: const Size(48, 48),
      textStyle: TroskyTypography.body12SemiBold,
    ),
    child: Text(AppLocalizations.of(context).signOut),
  );
}

/// Goes to Account (V7), saying where it was opened from.
void openAccount(BuildContext context, WidgetRef ref, {required String from}) {
  ref
      .read(telemetryProvider)
      .emit(TelemetryEvent('fleet_account_opened', {'from': from}));
  context.go(FleetRoute.account.path);
}

/// A narrow window's top bar: the fleet picker, Account and Sign out.
class _TopBar extends ConsumerWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.fromLTRB(
      TroskySpacing.s12,
      TroskySpacing.s4,
      TroskySpacing.s4,
      TroskySpacing.s4,
    ),
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      border: Border(bottom: BorderSide(color: TroskyColors.border)),
    ),
    child: Row(
      children: [
        const Expanded(child: FleetPicker(onNavy: false)),
        IconButton(
          tooltip: AppLocalizations.of(context).navAccount,
          onPressed: () => openAccount(context, ref, from: 'top_bar'),
          icon: TroskyIcons.userRound(
            color: TroskyColors.iconNavy,
            size: FleetLayout.iconSize,
          ),
        ),
        const _SignOut(onNavy: false),
      ],
    ),
  );
}

/// The fleet every page shows, and a menu to switch fleets or add one.
class FleetPicker extends ConsumerWidget {
  const FleetPicker({super.key, required this.onNavy});

  final bool onNavy;

  static const _newFleet = '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fleets = ref.watch(fleetsProvider).value ?? const <FleetResponse>[];
    final current = ref.watch(currentFleetProvider).value;
    final text = onNavy ? TroskyColors.white : TroskyColors.ink;
    final muted = onNavy ? TroskyColors.whiteA70 : TroskyColors.textSecondary;
    return PopupMenuButton<String>(
      tooltip: l10n.fleetPickerHint,
      position: PopupMenuPosition.under,
      onSelected: (id) async {
        if (id == _newFleet) {
          await showNewFleetDialog(context);
          return;
        }
        ref.read(telemetryProvider).emit(TelemetryEvent('fleet_switched'));
        ref.read(selectedFleetIdProvider.notifier).select(id);
      },
      itemBuilder: (context) => [
        for (final fleet in fleets)
          CheckedPopupMenuItem(
            value: fleet.id,
            checked: fleet.id == current?.id,
            child: Text(fleet.name, overflow: TextOverflow.ellipsis),
          ),
        if (fleets.isNotEmpty) const PopupMenuDivider(),
        PopupMenuItem(value: _newFleet, child: Text(l10n.fleetNew)),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.fleetLabel.toUpperCase(),
                      style: TroskyTypography.body11Regular.copyWith(
                        color: muted,
                      ),
                    ),
                    Text(
                      current?.name ?? l10n.fleetNone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TroskyTypography.body13SemiBold.copyWith(
                        color: text,
                      ),
                    ),
                  ],
                ),
              ),
              TroskyIcons.chevronDown(color: muted),
            ],
          ),
        ),
      ),
    );
  }
}
