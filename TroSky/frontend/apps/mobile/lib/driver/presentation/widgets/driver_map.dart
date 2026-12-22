import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../l10n/app_localizations.dart';
import '../../../passenger/home/application/home_providers.dart';

/// The map on Driver Home (D1): OpenStreetMap tiles around the driver, or
/// Accra until the phone has a position. It only shows where the driver
/// is, so it doesn't take touches (the design's `pointerEvents: none`).
class DriverMap extends ConsumerStatefulWidget {
  const DriverMap({
    super.key,
    this.overlay,
    this.corner,
    this.height = DriverMap.homeHeight,
  });

  /// D1's map; D3's is 180.
  static const double homeHeight = 220;

  final double height;

  /// Drawn over the map's bottom centre: the Online/Offline button.
  final Widget? overlay;

  /// Drawn at the map's bottom right: the SOS button.
  final Widget? corner;

  @override
  ConsumerState<DriverMap> createState() => _DriverMapState();
}

class _DriverMapState extends ConsumerState<DriverMap> {
  final MapController _map = MapController();
  late final TileProvider _tiles = ref.read(mapTileProviderFactoryProvider)();
  bool _ready = false;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final env = ref.watch(envProvider);
    final position = ref.watch(
      locationControllerProvider.select((s) => s.position),
    );
    ref.listen(locationControllerProvider.select((s) => s.position), (_, next) {
      if (next != null && _ready) _map.move(next, _map.camera.zoom);
    });
    return SizedBox(
      height: widget.height,
      child: Stack(
        children: [
          Positioned.fill(
            child: ExcludeSemantics(
              child: FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: position ?? accra,
                  initialZoom: homeMapZoom,
                  backgroundColor: TroskyColors.background,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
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
          if (widget.overlay case final overlay?)
            Positioned(
              left: 0,
              right: 0,
              bottom: TroskySpacing.s12,
              child: Center(child: overlay),
            ),
          if (widget.corner case final corner?)
            Positioned(
              right: TroskySpacing.s10,
              bottom: TroskySpacing.s12,
              child: corner,
            ),
        ],
      ),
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
            color: TroskyColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}
