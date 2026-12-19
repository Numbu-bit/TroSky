import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../app/layout.dart';
import '../app/routes.dart';
import '../app/telemetry.dart';
import '../common/failure_copy.dart';
import '../common/fleet_widgets.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../fleet/fleet_page.dart';
import '../fleet/fleet_providers.dart';
import '../fleet/owner_providers.dart';
import '../l10n/app_localizations.dart';

/// V6 (Figma "Maintenance & Alerts"), from what the backend knows: each
/// vehicle's papers, missing, expired, rejected, expiring within
/// [expiresSoonWithin] or waiting for TroSky's check. V6's mileage, fuel
/// and service dates have no source yet (decision 42).
class AlertsScreen extends StatelessWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context) => FleetGate(
    screen: 'alerts',
    builder: (context, fleet) => _Alerts(key: ValueKey(fleet.id), fleet: fleet),
  );
}

class _Alerts extends ConsumerStatefulWidget {
  const _Alerts({super.key, required this.fleet});

  final FleetResponse fleet;

  @override
  ConsumerState<_Alerts> createState() => _AlertsState();
}

class _AlertsState extends ConsumerState<_Alerts> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fleet = widget.fleet;
    // Once per fleet shown: its first answer, not each refresh.
    ref.listen(fleetAlertsProvider(fleet.id), (previous, next) {
      if (previous?.hasValue ?? false) return;
      if (next case AsyncData(:final value)) {
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('fleet_alerts_opened', {
                'count': value.length,
                'urgent': value.where((a) => a.level == AlertLevel.high).length,
              }),
            );
      }
    });
    final alerts = ref.watch(fleetAlertsProvider(fleet.id));
    final urgent = alerts.value
        ?.where((a) => a.level == AlertLevel.high)
        .length;
    return FleetPage(
      children: [
        FleetPageTitle(
          title: l10n.alertsTitle,
          subtitle: urgent == null
              ? fleet.name
              : urgent == 0
              ? l10n.alertsNoneUrgent
              : l10n.alertsUrgent(urgent),
        ),
        FleetCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FleetCardTitle(
                l10n.alertsPapers,
                trailing: FleetTextButton(
                  label: l10n.refresh,
                  onPressed: () {
                    ref
                        .read(telemetryProvider)
                        .emit(TelemetryEvent('fleet_alerts_refreshed'));
                    _refresh(fleet.id);
                  },
                ),
              ),
              switch (alerts) {
                AsyncData(:final value) when value.isEmpty => FleetMessage(
                  title: l10n.alertsEmpty,
                  body: l10n.alertsEmptyBody,
                ),
                AsyncData(:final value) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, alert) in value.indexed)
                      _AlertRow(alert: alert, first: i == 0),
                  ],
                ),
                AsyncError(:final error) => FleetMessage(
                  title: failureCopy(l10n, error),
                  actionLabel: l10n.retry,
                  onAction: () {
                    ref
                        .read(telemetryProvider)
                        .emit(
                          TelemetryEvent('fleet_retry', {'screen': 'alerts'}),
                        );
                    _refresh(fleet.id);
                  },
                ),
                _ => const FleetLoadingRows(),
              },
            ],
          ),
        ),
        FleetCard(
          child: FleetMessage(
            title: l10n.alertsMoreSoon,
            body: l10n.alertsMoreSoonBody,
          ),
        ),
      ],
    );
  }

  void _refresh(String fleetId) {
    // The documents too: a paper uploaded since must count.
    for (final v
        in ref.read(fleetVehiclesProvider(fleetId)).value ??
            const <VehicleResponse>[]) {
      ref.invalidate(vehicleDocumentsProvider(v.id));
    }
    ref
      ..invalidate(fleetVehiclesProvider(fleetId))
      ..invalidate(fleetAlertsProvider(fleetId));
  }
}

/// One alert: a severity dot, the vehicle, what is wrong, and a link to
/// the vehicle's page, where the paper is uploaded.
class _AlertRow extends ConsumerWidget {
  const _AlertRow({required this.alert, required this.first});

  final FleetAlert alert;
  final bool first;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (tone, levelLabel) = switch (alert.level) {
      AlertLevel.high => (TroskyTagTone.red, l10n.alertsLevelHigh),
      AlertLevel.medium => (TroskyTagTone.amber, l10n.alertsLevelMedium),
      AlertLevel.low => (TroskyTagTone.gray, l10n.alertsLevelLow),
    };
    final (title, detail) = switch (alert) {
      MissingDocuments(:final types) => (
        l10n.alertsMissingTitle,
        l10n.alertsMissing(
          types.map((t) => documentTypeLabel(l10n, t)).join(', '),
        ),
      ),
      PapersUnavailable() => (
        l10n.alertsUnavailableTitle,
        l10n.alertsUnavailable,
      ),
      DocumentAlert(:final document, :final kind) => (
        documentTypeLabel(l10n, document.documentType),
        switch (kind) {
          DocumentAlertKind.expired =>
            document.expiryDate == null
                ? l10n.alertsExpiredNoDate
                : l10n.alertsExpired(date(document.expiryDate!)),
          DocumentAlertKind.rejected =>
            document.rejectionReason == null
                ? l10n.alertsRejectedNoReason
                : l10n.alertsRejected(document.rejectionReason!),
          DocumentAlertKind.expiresSoon => l10n.alertsExpiresSoon(
            date(document.expiryDate!),
          ),
          DocumentAlertKind.inReview => l10n.alertsInReview,
        },
      ),
    };
    final plate = alert.vehicle.registrationNumber;
    return Semantics(
      button: true,
      label: '$levelLabel. $plate, $title: $detail',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          ref
              .read(telemetryProvider)
              .emit(
                TelemetryEvent('fleet_alert_opened', {
                  'level': alert.level.name,
                }),
              );
          context.go(
            FleetRoute.vehicle.path.replaceFirst(
              ':vehicleId',
              Uri.encodeComponent(alert.vehicle.id),
            ),
          );
        },
        child: Container(
          constraints: const BoxConstraints(minHeight: FleetLayout.alertRow),
          padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
          decoration: BoxDecoration(
            border: first
                ? null
                : const Border(top: BorderSide(color: TroskyColors.border)),
          ),
          child: Row(
            children: [
              FleetStatusChip(label: levelLabel, tone: tone),
              const SizedBox(width: TroskySpacing.s14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.alertsRowTitle(plate, title),
                      style: TroskyTypography.body13SemiBold.copyWith(
                        color: TroskyColors.ink,
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s2),
                    Text(
                      detail,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: TroskySpacing.s8),
              Text(
                l10n.alertsOpen,
                style: TroskyTypography.body12SemiBold.copyWith(
                  color: TroskyColors.greenDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
