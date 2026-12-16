import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../l10n/app_localizations.dart';
import 'fleet_providers.dart';
import 'new_fleet_dialog.dart';

/// A page of the console: A:Overview's padding and 24 px between its
/// parts, scrolling as one.
class FleetPage extends StatelessWidget {
  const FleetPage({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= FleetLayout.tabBarBelow;
      return ListView.separated(
        padding: wide
            ? const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s36,
                vertical: TroskySpacing.s32,
              )
            : const EdgeInsets.all(TroskySpacing.s16),
        itemCount: children.length,
        separatorBuilder: (_, _) => const SizedBox(height: TroskySpacing.s24),
        itemBuilder: (_, i) => children[i],
      );
    },
  );
}

/// Shows [builder] with the fleet the pages are on; meanwhile its loading,
/// its error with Retry, or, with no fleet yet, the first fleet to create.
class FleetGate extends ConsumerWidget {
  const FleetGate({super.key, required this.screen, required this.builder});

  /// For Retry's telemetry: "overview", "vehicles", "drivers".
  final String screen;
  final Widget Function(BuildContext context, FleetResponse fleet) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final fleet = ref.watch(currentFleetProvider);
    return switch (fleet) {
      AsyncData(value: final fleet?) => builder(context, fleet),
      AsyncData() => FleetPage(
        children: [
          FleetPageTitle(title: l10n.fleetFirstTitle),
          FleetCard(
            child: FleetMessage(
              title: l10n.fleetFirstBody,
              actionLabel: l10n.fleetNew,
              onAction: () => showNewFleetDialog(context),
            ),
          ),
        ],
      ),
      AsyncError(:final error) => FleetPage(
        children: [
          FleetCard(
            child: FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () {
                ref
                    .read(telemetryProvider)
                    .emit(TelemetryEvent('fleet_retry', {'screen': screen}));
                ref.invalidate(fleetsProvider);
              },
            ),
          ),
        ],
      ),
      _ => const FleetPage(children: [FleetCard(child: FleetLoadingRows())]),
    };
  }
}
