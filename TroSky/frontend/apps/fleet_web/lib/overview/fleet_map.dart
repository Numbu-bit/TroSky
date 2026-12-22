import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/layout.dart';
import '../app/providers.dart';
import '../common/format.dart';
import '../common/status_copy.dart';
import '../l10n/app_localizations.dart';

/// Makes the tile source for one map (a [TileLayer] disposes its own).
/// The browser keeps the tiles; tests swap in a flat one.
final fleetTilesProvider = Provider<TileProvider Function()>(
  (ref) => NetworkTileProvider.new,
);

/// F-04, where the vehicles on the road are: a pin with the registration
/// number, green while its phone reports and grey once it has gone quiet.
/// Vehicles that sent no position are in the table only.
///
/// The camera shows every vehicle until the owner moves the map; "Show all"
/// goes back to that. The mouse wheel scrolls the page, not the map.
class FleetMap extends ConsumerStatefulWidget {
  const FleetMap({super.key, required this.trips, this.outOfDate = false});

  final List<LiveTripResponse> trips;

  /// The last refresh failed: no pin may look as if it reports now.
  final bool outOfDate;

  static final Uri osmCopyright = Uri.parse(
    'https://www.openstreetmap.org/copyright',
  );

  /// One vehicle alone isn't shown closer than this.
  static const double closest = 15;

  /// The trips that can be drawn.
  static List<LiveTripResponse> placed(List<LiveTripResponse> trips) => [
    for (final t in trips)
      if (t.latitude != null && t.longitude != null) t,
  ];

  @override
  ConsumerState<FleetMap> createState() => _FleetMapState();
}

class _FleetMapState extends ConsumerState<FleetMap> {
  final MapController _map = MapController();
  late final TileProvider _tiles = ref.read(fleetTilesProvider)();
  bool _ready = false;
  bool _moved = false;

  List<LatLng> get _points => [
    for (final t in FleetMap.placed(widget.trips))
      LatLng(t.latitude!, t.longitude!),
  ];

  CameraFit get _all => CameraFit.coordinates(
    coordinates: _points,
    // Half a pin, so none is cut off.
    padding: EdgeInsets.all(_Pin.size.width / 2),
    maxZoom: FleetMap.closest,
  );

  @override
  void didUpdateWidget(FleetMap old) {
    super.didUpdateWidget(old);
    if (_ready && !_moved) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _points.isNotEmpty) _map.fitCamera(_all);
      });
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _zoom(double by) {
    _map.move(_map.camera.center, _map.camera.zoom + by);
    setState(() => _moved = true);
  }

  void _showAll() {
    _map.fitCamera(_all);
    setState(() => _moved = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = ref.watch(clockProvider)();
    return ClipRRect(
      borderRadius: BorderRadius.circular(TroskyRadii.r12),
      child: SizedBox(
        height: FleetLayout.mapHeight,
        child: Stack(
          children: [
            Positioned.fill(
              child: FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCameraFit: _all,
                  minZoom: 6,
                  maxZoom: 18,
                  backgroundColor: TroskyColors.background,
                  interactionOptions: const InteractionOptions(
                    flags:
                        InteractiveFlag.drag |
                        InteractiveFlag.pinchZoom |
                        InteractiveFlag.doubleTapZoom,
                  ),
                  onMapReady: () => _ready = true,
                  onPositionChanged: (_, byHand) {
                    if (byHand && !_moved) setState(() => _moved = true);
                  },
                ),
                children: [
                  TroskyMapStyle.muted(
                    TileLayer(
                      urlTemplate: ref.watch(envProvider).mapTileUrl,
                      userAgentPackageName: 'com.trosky.fleet',
                      tileProvider: _tiles,
                    ),
                  ),
                  MarkerLayer(
                    markers: [
                      for (final trip in FleetMap.placed(widget.trips))
                        Marker(
                          key: ValueKey(trip.tripId),
                          point: LatLng(trip.latitude!, trip.longitude!),
                          width: _Pin.size.width,
                          height: _Pin.size.height,
                          child: _Pin(
                            plate: trip.vehicleRegistrationNumber ?? l10n.dash,
                            stale: widget.outOfDate || (trip.isStale ?? false),
                            label: l10n.mapPin(
                              trip.vehicleRegistrationNumber ?? l10n.dash,
                              widget.outOfDate || (trip.isStale ?? false)
                                  ? l10n.tripNoSignal
                                  : tripStatusLabel(l10n, trip.status),
                              trip.updatedAt == null
                                  ? l10n.dash
                                  : when(l10n, trip.updatedAt!, now: now),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const Positioned(
              left: TroskySpacing.s8,
              bottom: TroskySpacing.s8,
              child: _Attribution(),
            ),
            Positioned(
              right: TroskySpacing.s12,
              top: TroskySpacing.s12,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _MapButton(
                    text: '+',
                    label: l10n.mapZoomIn,
                    onPressed: () => _zoom(1),
                  ),
                  const SizedBox(height: TroskySpacing.s8),
                  _MapButton(
                    text: '−',
                    label: l10n.mapZoomOut,
                    onPressed: () => _zoom(-1),
                  ),
                  if (_moved) ...[
                    const SizedBox(height: TroskySpacing.s8),
                    _MapButton(
                      text: l10n.mapShowAll,
                      label: l10n.mapShowAll,
                      onPressed: _showAll,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A disc with the bus, centred on the vehicle, and its registration number
/// under it.
class _Pin extends StatelessWidget {
  const _Pin({required this.plate, required this.stale, required this.label});

  final String plate;
  final bool stale;
  final String label;

  static const Size size = Size(112, 88);
  static const double _disc = 36;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: label,
    excludeSemantics: true,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: _disc,
          height: _disc,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: stale ? TroskyColors.textSecondary : TroskyColors.greenDark,
            shape: BoxShape.circle,
            border: Border.all(
              color: TroskyColors.white,
              width: TroskyBorders.w2,
            ),
            boxShadow: TroskyShadows.mapFab,
          ),
          child: TroskyIcons.vehicle(color: TroskyColors.white),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: TroskySpacing.s6),
            decoration: BoxDecoration(
              color: TroskyColors.white,
              borderRadius: BorderRadius.circular(TroskyRadii.r4),
              boxShadow: TroskyShadows.mapFab,
            ),
            child: Text(
              plate,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              // A map label: the pin has room for one size.
              textScaler: TextScaler.noScaling,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.ink,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _MapButton extends StatelessWidget {
  const _MapButton({
    required this.text,
    required this.label,
    required this.onPressed,
  });

  final String text;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: TroskyColors.surface,
      borderRadius: BorderRadius.circular(TroskyRadii.r12),
      boxShadow: TroskyShadows.mapFab,
    ),
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: TroskyColors.ink,
        minimumSize: const Size(48, 48),
        textStyle: TroskyTypography.body13SemiBold,
      ),
      child: Text(text, semanticsLabel: label),
    ),
  );
}

/// "© OpenStreetMap contributors", required on every map using its data
/// (decision 13). Opens the copyright page.
class _Attribution extends StatelessWidget {
  const _Attribution();

  static const String _text = '© OpenStreetMap contributors';

  static void _open() => unawaited(
    launchUrl(FleetMap.osmCopyright, mode: LaunchMode.externalApplication),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    link: true,
    label: _text,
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
          _text,
          style: TroskyTypography.body10Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}
