import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/app_providers.dart';
import '../../../app/map_compass.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../../passenger/home/application/home_providers.dart';
import '../../../passenger/home/presentation/widgets/locate_problem.dart';
import '../../application/trip_location_reporter.dart';
import 'driver_map_panel.dart';

/// The map on the driver's screens (D1 to D3): OpenStreetMap tiles around
/// the driver, or Accra until the phone has a position. It moves, zooms
/// and turns like the passenger's, and keeps the driver in the middle
/// until they move it.
///
/// It fills its parent, a [DriverMapPanel], whose panel covers the bottom
/// [DriverMapPanel.overlap].
class DriverMap extends ConsumerStatefulWidget {
  const DriverMap({super.key, this.overlay, this.corner});

  /// Drawn over the map's bottom centre: the Online/Offline button.
  final Widget? overlay;

  /// Drawn at the map's bottom right: the SOS button.
  final Widget? corner;

  /// Streets, not neighbourhoods: the driver is looking for the next turn.
  static const double zoom = 15;

  @override
  ConsumerState<DriverMap> createState() => _DriverMapState();
}

class _DriverMapState extends ConsumerState<DriverMap> {
  final MapController _map = MapController();
  late final TileProvider _tiles = ref.read(mapTileProviderFactoryProvider)();
  bool _ready = false;

  /// Whether the camera keeps the driver in the middle. Moving the map by
  /// hand turns it off, my-location turns it back on.
  bool _following = true;

  /// Where the driver is drawn: see [_newest].
  LatLng? _shown;

  @override
  void initState() {
    super.initState();
    _shown = _newest();
  }

  /// The newer of the trip's GPS and the phone's own answer.
  LatLng? _newest() {
    final fix = ref.read(driverMapFixProvider);
    final phone = ref.read(locationControllerProvider).position;
    if (fix == null) return phone;
    final phoneAt = ref.read(locationControllerProvider.notifier).positionAt;
    return phone != null && phoneAt != null && phoneAt.isAfter(fix.at)
        ? phone
        : fix.position;
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _onPosition() {
    final next = _newest();
    if (next == null) return;
    final first = _shown == null;
    setState(() => _shown = next);
    if (_following) _centre(zoom: first ? DriverMap.zoom : null);
  }

  void _centre({double? zoom}) {
    final position = _shown;
    if (position != null && _ready) {
      _map.move(position, zoom ?? _map.camera.zoom);
    }
  }

  void _onMapEvent(MapEvent event) {
    if (_following && movedByHand(event)) setState(() => _following = false);
  }

  Future<void> _locate() async {
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('driver_map_locate_tapped'));
    setState(() => _following = true);
    _centre();
    // The trip's GPS already says where the driver is.
    final fix = ref.read(driverMapFixProvider);
    if (fix != null &&
        ref.read(tripLocationReporterProvider) is TripLocationSending &&
        ref.read(clockProvider)().difference(fix.at) <
            const Duration(minutes: 1)) {
      return;
    }
    final outcome = await ref
        .read(locationControllerProvider.notifier)
        .locate();
    if (!mounted) return;
    if (outcome == LocateOutcome.located) _onPosition();
    showLocateProblem(context, ref, outcome);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final env = ref.watch(envProvider);
    ref
      ..listen(driverMapFixProvider, (_, _) => _onPosition())
      ..listen(
        locationControllerProvider.select((s) => s.position),
        (_, _) => _onPosition(),
      );
    final position = _shown;
    const bottom = DriverMapPanel.overlap + TroskySpacing.s12;
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                initialCenter: position ?? accra,
                initialZoom: position == null ? homeMapZoom : DriverMap.zoom,
                minZoom: 6,
                maxZoom: 18,
                backgroundColor: TroskyColors.background,
                interactionOptions: const InteractionOptions(
                  flags: mapGestures,
                ),
                onMapEvent: _onMapEvent,
                onMapReady: () => _ready = true,
              ),
              children: [
                TroskyMapStyle.muted(
                  TileLayer(
                    urlTemplate: env.mapTileUrl,
                    userAgentPackageName: 'com.trosky.app',
                    tileProvider: _tiles,
                  ),
                ),
                if (position != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: position,
                        width: TroskyLocationDot.size.width,
                        height: TroskyLocationDot.size.height,
                        child: TroskyLocationDot(
                          semanticsLabel: l10n.homeYouAreHere,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const Positioned(left: 8, top: 8, child: _Attribution()),
        Positioned(
          right: TroskySpacing.s10,
          top: TroskySpacing.s8,
          child: MapCompass(controller: _map, map: 'driver'),
        ),
        if (widget.overlay case final overlay?)
          Positioned(
            left: 0,
            right: 0,
            bottom: bottom,
            child: Center(child: overlay),
          ),
        Positioned(
          right: TroskySpacing.s10,
          bottom: bottom,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TroskyMyLocationButton(
                semanticsLabel: l10n.homeMyLocation,
                following: _following,
                onPressed: _locate,
              ),
              ?widget.corner,
            ],
          ),
        ),
      ],
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution();

  static const String text = '© OpenStreetMap contributors';

  static void _open() => unawaited(
    launchUrl(
      Uri.parse('https://www.openstreetmap.org/copyright'),
      mode: LaunchMode.externalApplication,
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    label: text,
    onTap: _open,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: _open,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s4,
          vertical: TroskySpacing.s1,
        ),
        decoration: BoxDecoration(
          color: TroskyColors.whiteA85,
          borderRadius: BorderRadius.circular(TroskyRadii.r4),
        ),
        child: Text(
          text,
          style: TroskyTypography.body10Regular.copyWith(
            color: TroskyColors.textOnWhite,
          ),
        ),
      ),
    ),
  );
}
