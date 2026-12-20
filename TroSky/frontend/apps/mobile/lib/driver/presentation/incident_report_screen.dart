import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/home/application/home_providers.dart';
import '../../passenger/home/data/location_service.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_widgets.dart';

/// Report incident (Figma D8): the driver tells operations about an
/// accident, a breakdown, a passenger issue or a road hazard on this
/// trip, with the phone's position when it can be read
/// (`POST /trips/{trip_id}/incidents`). Severity is left to the backend,
/// which sets it from the type.
///
/// Not built from D8: "Attach photo" (the app has no photo picker yet)
/// and the street name under the location (no reverse geocoding).
class IncidentReportScreen extends ConsumerStatefulWidget {
  const IncidentReportScreen({super.key, required this.tripId});

  final String tripId;

  /// Shortest description accepted: enough for operations to act on.
  static const int minDescription = 10;

  /// The backend's limit.
  static const int maxDescription = 2000;

  @override
  ConsumerState<IncidentReportScreen> createState() =>
      _IncidentReportScreenState();
}

/// The four types D8 offers, in its order.
const List<IncidentType> driverIncidentTypes = [
  IncidentType.accident,
  IncidentType.breakdown,
  IncidentType.passengerIssue,
  IncidentType.roadHazard,
];

enum _Location { finding, found, unavailable }

class _IncidentReportScreenState extends ConsumerState<IncidentReportScreen> {
  final _description = TextEditingController();
  IncidentType? _type;
  LatLng? _position;
  _Location _location = _Location.finding;
  bool _sending = false;
  bool _tried = false;

  /// One key per report, kept across retries so a retried send files it
  /// once.
  final String _key = uuidV4();

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_incident_opened'));
    unawaited(_locate());
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  /// Reads the position if the driver already allowed it (driving needs
  /// it); never blocks the report.
  Future<void> _locate() async {
    final service = ref.read(locationServiceProvider);
    LatLng? position;
    try {
      if (await service.serviceEnabled() &&
          await service.checkPermission() == LocationPermissionStatus.granted) {
        position = await service.currentPosition().timeout(
          const Duration(seconds: 8),
          onTimeout: service.lastKnownPosition,
        );
      }
    } on Object {
      position = null;
    }
    if (!mounted) return;
    setState(() {
      _position = position;
      _location = position == null ? _Location.unavailable : _Location.found;
    });
  }

  String? get _descriptionError {
    final l10n = AppLocalizations.of(context);
    final text = _description.text.trim();
    if (text.length < IncidentReportScreen.minDescription) {
      return l10n.driverIncidentDescribeMore;
    }
    return null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _tried = true);
    final type = _type;
    if (type == null || _descriptionError != null) return;
    setState(() => _sending = true);
    final position = _position;
    final result = await ref
        .read(safetyRepositoryProvider)
        .reportIncident(
          widget.tripId,
          ReportIncidentRequest(
            incidentType: type,
            description: _description.text.trim(),
            latitude: position?.latitude,
            longitude: position?.longitude,
          ),
          idempotencyKey: _key,
        );
    if (!mounted) return;
    setState(() => _sending = false);
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_incident_submitted', {
            'type': type.name,
            'ok': result.failureOrNull == null,
            'has_location': position != null,
            if (result.failureOrNull case final failure?)
              'reason': failure.code,
          }),
        );
    final messenger = ScaffoldMessenger.of(context);
    switch (result) {
      case Ok():
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.driverIncidentSent)));
        context.pop();
      case Err(:final failure):
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(driverFailureMessage(context, failure))),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aboard = ref
        .watch(driverManifestProvider(widget.tripId))
        .value
        ?.valueOrNull
        ?.where((p) => p.boarded && p.alightedAt == null)
        .length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(),
            const DriverOfflineBanner(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s16,
                  TroskySpacing.s16,
                  TroskySpacing.s16,
                  TroskySpacing.s24,
                ),
                children: [
                  _FieldLabel(l10n.driverIncidentType),
                  const SizedBox(height: TroskySpacing.s10),
                  _TypeGrid(
                    selected: _type,
                    onSelected: (type) => setState(() => _type = type),
                  ),
                  if (_tried && _type == null) ...[
                    const SizedBox(height: TroskySpacing.s6),
                    Text(
                      l10n.driverIncidentPickType,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.red,
                      ),
                    ),
                  ],
                  const SizedBox(height: TroskySpacing.s18),
                  _FieldLabel(l10n.driverIncidentLocation),
                  const SizedBox(height: TroskySpacing.s8),
                  _LocationCard(state: _location),
                  const SizedBox(height: TroskySpacing.s16),
                  _FieldLabel(l10n.driverIncidentDescription),
                  const SizedBox(height: TroskySpacing.s8),
                  TextField(
                    controller: _description,
                    minLines: 3,
                    maxLines: 6,
                    maxLength: IncidentReportScreen.maxDescription,
                    textCapitalization: TextCapitalization.sentences,
                    onChanged: (_) {
                      if (_tried) setState(() {});
                    },
                    decoration: InputDecoration(
                      hintText: l10n.driverIncidentDescriptionHint,
                      errorText: _tried ? _descriptionError : null,
                      filled: true,
                      fillColor: TroskyColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(TroskyRadii.r14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (aboard != null && aboard > 0) ...[
                    const SizedBox(height: TroskySpacing.s8),
                    _AboardNote(count: aboard),
                  ],
                  const SizedBox(height: TroskySpacing.s16),
                  TroskyButton(
                    label: l10n.driverIncidentSubmit,
                    variant: TroskyButtonVariant.danger,
                    loading: _sending,
                    onPressed: _sending ? null : _submit,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(gradient: TroskyGradients.incidentHeader),
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s4,
        MediaQuery.paddingOf(context).top + TroskySpacing.s4,
        TroskySpacing.s20,
        TroskySpacing.s20,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
            icon: TroskyIcons.back(color: TroskyColors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.driverReportIncident,
                    style: TroskyTypography.heading20ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Text(
                  l10n.driverIncidentSubtitle,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.whiteA75,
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

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: TroskyTypography.body11BoldLs5.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

/// D8's 2×2 grid: the picked type takes its colour.
class _TypeGrid extends StatelessWidget {
  const _TypeGrid({required this.selected, required this.onSelected});

  final IncidentType? selected;
  final ValueChanged<IncidentType> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(IncidentType type) {
      final (label, icon, color, tint) = switch (type) {
        IncidentType.accident => (
          l10n.driverIncidentAccident,
          TroskyIcons.info(color: TroskyColors.red, size: 24),
          TroskyColors.red,
          TroskyColors.redA10,
        ),
        IncidentType.breakdown => (
          l10n.driverIncidentBreakdown,
          TroskyIcons.vehicle(color: TroskyColors.amber),
          TroskyColors.amber,
          TroskyColors.amberA10,
        ),
        IncidentType.passengerIssue => (
          l10n.driverIncidentPassenger,
          TroskyIcons.user(color: TroskyColors.blue, size: 24),
          TroskyColors.blue,
          TroskyColors.blueA10,
        ),
        _ => (
          l10n.driverIncidentRoadHazard,
          TroskyIcons.map(color: TroskyColors.amber),
          TroskyColors.amber,
          TroskyColors.amberA10,
        ),
      };
      final on = selected == type;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: on ? tint : TroskyColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            side: BorderSide(
              color: on ? color : TroskyColors.border,
              width: TroskyBorders.w1p5,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            onTap: () => onSelected(type),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TroskySpacing.s12,
                  vertical: TroskySpacing.s14,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    icon,
                    const SizedBox(height: TroskySpacing.s6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.body12SemiBold.copyWith(
                        // Amber text on its own tint fails AA contrast; the deep amber
                        // passes.
                        color: !on
                            ? TroskyColors.textPrimary
                            : color == TroskyColors.amber
                            ? TroskyColors.amberTextDeep
                            : color,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (var row = 0; row < driverIncidentTypes.length; row += 2) ...[
          if (row > 0) const SizedBox(height: TroskySpacing.s10),
          Row(
            children: [
              Expanded(child: tile(driverIncidentTypes[row])),
              const SizedBox(width: TroskySpacing.s10),
              Expanded(child: tile(driverIncidentTypes[row + 1])),
            ],
          ),
        ],
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.state});

  final _Location state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, subtitle) = switch (state) {
      _Location.finding => (l10n.driverIncidentLocating, null),
      _Location.found => (
        l10n.driverIncidentLocationAttached,
        l10n.driverIncidentGps,
      ),
      _Location.unavailable => (
        l10n.driverIncidentNoLocation,
        l10n.driverIncidentNoLocationHint,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s14,
          vertical: TroskySpacing.s12,
        ),
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r14),
        ),
        child: Row(
          children: [
            TroskyIcons.pinSmall(
              color: state == _Location.unavailable
                  ? TroskyColors.textSecondary
                  : TroskyColors.green,
            ),
            const SizedBox(width: TroskySpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TroskyTypography.body10Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// D8's amber note: who is on board while this happens.
class _AboardNote extends StatelessWidget {
  const _AboardNote({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s14,
        vertical: TroskySpacing.s12,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.amberA10,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
        border: Border.all(color: TroskyColors.amberA30),
      ),
      child: Row(
        children: [
          TroskyIcons.userRound(color: TroskyColors.amberTextDeep),
          const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.driverIncidentAboard(count),
                  style: TroskyTypography.body13SemiBold.copyWith(
                    color: TroskyColors.amberTextDeep,
                  ),
                ),
                Text(
                  l10n.driverIncidentAboardHint,
                  style: TroskyTypography.body11Regular.copyWith(
                    color: TroskyColors.amberTextMid,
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
