import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../earnings/earnings_screen.dart' show refreshOwnerTotals;
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../fleet/owner_providers.dart';
import '../l10n/app_localizations.dart';
import 'security_card.dart';

/// V7 (Figma "Owner Profile & Settings"): the company and its check, the
/// person signed in, the fleets in numbers, and Sign out. Editing the
/// company waits for a backend endpoint (decision 43).
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final owner = ref.watch(fleetOwnerProvider);
    final user = switch (ref.watch(sessionControllerProvider).value) {
      SessionAuthenticated(:final user) => user,
      _ => null,
    };
    return FleetPage(
      children: [
        FleetPageTitle(title: l10n.accountTitle),
        switch (owner) {
          AsyncData(:final value) => _Company(
            name: value.businessName,
            registration: value.businessRegistrationNumber,
            status: FleetStatusChip.approval(l10n, value.status),
            since: date(value.createdAt.toLocal()),
          ),
          AsyncError(:final error) => FleetCard(
            child: FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () {
                ref
                    .read(telemetryProvider)
                    .emit(TelemetryEvent('fleet_retry', {'screen': 'account'}));
                ref.invalidate(fleetOwnerProvider);
              },
            ),
          ),
          _ => const FleetCard(child: FleetLoadingRows(rows: 2)),
        },
        if (user != null)
          FleetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FleetCardTitle(l10n.accountYou),
                _Line(l10n.accountName, user.profile?.fullName ?? l10n.dash),
                _Line(l10n.accountPhone, user.phoneNumber),
                _Line(l10n.accountEmail, user.email ?? l10n.dash),
              ],
            ),
          ),
        const _FleetsInNumbers(),
        const SecurityCard(),
        Align(
          alignment: Alignment.centerLeft,
          child: FleetActionButton(
            label: l10n.signOut,
            onPressed: () {
              ref
                  .read(telemetryProvider)
                  .emit(TelemetryEvent('fleet_signed_out'));
              ref.read(sessionControllerProvider.notifier).signOut();
            },
          ),
        ),
      ],
    );
  }
}

/// V7's navy header as a card: the company, its registration and its
/// check by TroSky.
class _Company extends StatelessWidget {
  const _Company({
    required this.name,
    required this.registration,
    required this.status,
    required this.since,
  });

  final String name;
  final String? registration;
  final Widget status;
  final String since;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [TroskyColors.navy, TroskyColors.navyHeaderEnd],
        ),
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        boxShadow: TroskyShadows.adminCard,
      ),
      child: Row(
        children: [
          Container(
            width: FleetLayout.avatar,
            height: FleetLayout.avatar,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: TroskyColors.whiteA10,
              shape: BoxShape.circle,
              border: Border.all(
                color: TroskyColors.whiteA15,
                width: FleetLayout.avatarRing,
              ),
            ),
            child: TroskyIcons.vehicle(color: TroskyColors.white),
          ),
          const SizedBox(width: TroskySpacing.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    name,
                    style: TroskyTypography.heading18ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Text(
                  registration == null
                      ? l10n.accountSince(since)
                      : l10n.accountRegistrationSince(registration!, since),
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.whiteA70,
                  ),
                ),
                const SizedBox(height: TroskySpacing.s8),
                // The chip carries its own white ground.
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: TroskyColors.surface,
                    borderRadius: BorderRadius.circular(TroskyRadii.full),
                  ),
                  child: status,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: FleetLayout.labelColumn,
          child: Text(
            label,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TroskyTypography.body13SemiBold.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
        ),
      ],
    ),
  );
}

/// V7's "Fleet summary": fleets, vehicles, trips and revenue.
class _FleetsInNumbers extends ConsumerWidget {
  const _FleetsInNumbers();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final totals = ref.watch(ownerTotalsProvider);
    return FleetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FleetCardTitle(l10n.accountSummary),
          switch (totals) {
            AsyncData(:final value) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Line(l10n.accountFleets, count(value.length)),
                _Line(
                  l10n.kpiVehicles,
                  count(value.fold(0, (s, f) => s + f.summary.vehicleCount)),
                ),
                _Line(
                  l10n.earningsTrips,
                  count(value.fold(0, (s, f) => s + f.summary.completedTrips)),
                ),
                _Line(
                  l10n.kpiRevenue,
                  cedis(
                    l10n,
                    fromPesewas(value.fold(0, (s, f) => s + f.revenue)),
                  ),
                ),
              ],
            ),
            AsyncError(:final error) => FleetMessage(
              title: failureCopy(l10n, error),
              actionLabel: l10n.retry,
              onAction: () {
                ref
                    .read(telemetryProvider)
                    .emit(
                      TelemetryEvent('fleet_retry', {
                        'screen': 'account_totals',
                      }),
                    );
                refreshOwnerTotals(ref);
              },
            ),
            _ => const FleetLoadingRows(rows: 2),
          },
        ],
      ),
    );
  }
}
