import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/offline_banner.dart';
import '../../../../app/routes.dart';
import '../../../../app/telemetry.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../safety/domain/safety_args.dart';
import '../../application/home_providers.dart';

/// A vehicle with this many free seats or fewer has the amber pin, as the
/// design's 2-seat one does.
const int fewSeats = 2;

/// The map on Home (P5), 220 px tall: OpenStreetMap tiles (decision 13),
/// the passenger's dot, vehicle pins (decision 14), my-location and SOS.
///
/// It never waits for location: without a position it shows Accra. When
/// the map, location or vehicles fail, the rest of Home carries on.
class HomeMap extends ConsumerStatefulWidget {
  const HomeMap({super.key});

  static const double height = 220;

  /// Vehicles move, so their pins are fetched again this often while Home
  /// is on screen.
  static const Duration refreshEvery = Duration(seconds: 30);

  /// How long the passenger's dot takes to glide to a new fix.
  static const Duration glide = Duration(milliseconds: 900);

  /// A fix further than this from the dot is a jump, not a move: no glide.
  static const double snapBeyondM = 500;

  /// Nearby vehicles are asked for again once the passenger is this far
  /// from where they were last asked for (the 30 s refresh covers the rest).
  static const double vehiclesRequeryM = 1000;

  static final Uri osmCopyright = Uri.parse(
    'https://www.openstreetmap.org/copyright',
  );

  @override
  ConsumerState<HomeMap> createState() => _HomeMapState();
}

class _HomeMapState extends ConsumerState<HomeMap>
    with SingleTickerProviderStateMixin {
  final MapController _map = MapController();
  late final TileProvider _tiles = ref.read(mapTileProviderFactoryProvider)();
  bool _ready = false;
  Timer? _refresh;
  ValueListenable<TickerModeData>? _onScreen;
  AppLifecycleListener? _lifecycle;

  /// Kept for dispose, where `ref` can no longer be used.
  late final LocationController _location = ref.read(
    locationControllerProvider.notifier,
  );

  /// Whether the camera keeps the passenger in the middle as they move,
  /// as in Bolt, Uber and Yango. On by default; dragging the map turns it
  /// off, my-location turns it back on.
  bool _following = true;

  /// Where the dot is drawn: it glides from fix to fix instead of jumping.
  LatLng? _shown;
  LatLng? _from;
  LatLng? _to;
  late final AnimationController _glide;

  /// Where nearby vehicles were last asked for. It moves only once the
  /// passenger is [HomeMap.vehiclesRequeryM] away, so live fixes don't each
  /// cause a request.
  LatLng? _vehiclesCentre;

  /// The last vehicles, shown while the ones around a new centre load.
  List<NearbyVehicleResponse> _vehicles = const [];

  @override
  void initState() {
    super.initState();
    _refresh = Timer.periodic(HomeMap.refreshEvery, (_) => _refreshVehicles());
    _lifecycle = AppLifecycleListener(
      onResume: _syncFollowing,
      onPause: _syncFollowing,
      onHide: _syncFollowing,
      onShow: _syncFollowing,
    );
    _shown = ref.read(locationControllerProvider).position;
    _location; // Read now: dispose can't.
    _glide = AnimationController(vsync: this, duration: HomeMap.glide)
      ..addListener(_onGlide);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncFollowing());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while another tab is showing.
    _onScreen?.removeListener(_syncFollowing);
    _onScreen = TickerMode.getValuesNotifier(context)
      ..addListener(_syncFollowing);
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _lifecycle?.dispose();
    _onScreen?.removeListener(_syncFollowing);
    _location.stopFollowing();
    _glide.dispose();
    _map.dispose();
    super.dispose();
  }

  bool get _visible {
    if (!(_onScreen?.value.enabled ?? true)) return false;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  /// Live GPS only while this map is on screen and the app is in front.
  void _syncFollowing() {
    if (!mounted) return;
    if (_visible) {
      _location.startFollowing();
    } else {
      _location.stopFollowing();
    }
  }

  void _refreshVehicles() {
    if (!mounted || !_visible) return;
    // Follows again once the phone's location is back on; does nothing while
    // a stream is open.
    _syncFollowing();
    final location = ref.read(locationControllerProvider);
    if (!location.settled) return;
    ref.invalidate(nearbyVehiclesProvider(_vehiclesCentre ?? accra));
  }

  /// A new fix: glide the dot there, and the camera with it while
  /// following. Big jumps (a first fix, GPS catching up) snap instead.
  void _onPosition(LatLng? next) {
    if (next == null) return;
    final from = _shown;
    if (from == null ||
        MediaQuery.disableAnimationsOf(context) ||
        const Distance()(from, next) > HomeMap.snapBeyondM) {
      _glide.stop();
      setState(() => _shown = next);
      if (_following) _moveTo(next);
      return;
    }
    _from = from;
    _to = next;
    _glide.forward(from: 0);
  }

  void _onGlide() {
    final from = _from;
    final to = _to;
    if (from == null || to == null) return;
    final t = Curves.easeInOut.transform(_glide.value);
    final point = LatLng(
      from.latitude + (to.latitude - from.latitude) * t,
      from.longitude + (to.longitude - from.longitude) * t,
    );
    setState(() => _shown = point);
    if (_following) _moveTo(point);
  }

  void _moveTo(LatLng? position) {
    if (position != null && _ready) _map.move(position, _map.camera.zoom);
  }

  /// The passenger moved the map by hand: stop pulling it back.
  void _onMapEvent(MapEvent event) {
    final byHand = switch (event.source) {
      MapEventSource.dragStart ||
      MapEventSource.onDrag ||
      MapEventSource.multiFingerGestureStart ||
      MapEventSource.onMultiFinger ||
      MapEventSource.doubleTap ||
      MapEventSource.doubleTapZoomAnimationController => true,
      _ => false,
    };
    if (byHand && _following) setState(() => _following = false);
  }

  Future<void> _locate() async {
    setState(() => _following = true);
    _moveTo(_shown);
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(locationControllerProvider.notifier);
    final outcome = await controller.locate();
    if (!mounted) return;
    _syncFollowing();
    final service = ref.read(locationServiceProvider);
    final (message, action) = switch (outcome) {
      LocateOutcome.located => (null, null),
      // The passenger just said no to the phone's dialog: nothing to add.
      LocateOutcome.denied => (null, null),
      LocateOutcome.notFound => (l10n.homeLocationNotFound, null),
      LocateOutcome.blocked => (
        l10n.homeLocationBlocked,
        service.openAppSettings,
      ),
      LocateOutcome.serviceOff => (
        l10n.homeLocationServiceOff,
        service.openLocationSettings,
      ),
    };
    if (outcome == LocateOutcome.located) {
      // The header still has no stop, maybe after a failed request: this tap
      // is the passenger asking again.
      final stop = ref.read(nearestStopProvider);
      if (!stop.isLoading && stop.value == null) {
        ref.invalidate(nearestStopProvider);
      }
      _moveTo(ref.read(locationControllerProvider).position);
    }
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: action == null
              ? null
              : SnackBarAction(
                  label: l10n.homeOpenSettings,
                  onPressed: () => unawaited(action()),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final env = ref.watch(envProvider);
    final location = ref.watch(locationControllerProvider);
    final offline = ref.watch(
      sessionControllerProvider.select(
        (s) =>
            s.value is SessionAuthenticated &&
            (s.value! as SessionAuthenticated).offline,
      ),
    );
    ref.listen(
      locationControllerProvider.select((s) => s.position),
      (_, next) => _onPosition(next),
    );
    final centre = location.position ?? accra;
    final asked = _vehiclesCentre;
    if (asked == null ||
        const Distance()(asked, centre) > HomeMap.vehiclesRequeryM) {
      _vehiclesCentre = centre;
    }
    final vehiclesCentre = _vehiclesCentre!;
    // Wait for the position before asking, so one request does.
    final vehicles = location.settled
        ? ref.watch(nearbyVehiclesProvider(vehiclesCentre))
        : null;
    _vehicles = vehicles?.value ?? _vehicles;

    // The parent sizes us (fixed 220 px by default; grows up to full
    // stack when the Home sheet drags down past its rest point).
    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: centre,
              initialZoom: homeMapZoom,
              minZoom: 6,
              maxZoom: 18,
              backgroundColor: TroskyColors.background,
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.drag |
                    InteractiveFlag.pinchZoom |
                    InteractiveFlag.doubleTapZoom,
              ),
              onMapEvent: _onMapEvent,
              onMapReady: () {
                _ready = true;
                final position = ref.read(locationControllerProvider).position;
                if (position != null && position != centre) {
                  _moveTo(position);
                }
              },
            ),
            children: [
              TroskyMapStyle.muted(
                TileLayer(
                  urlTemplate: env.mapTileUrl,
                  userAgentPackageName: 'com.trosky.app',
                  tileProvider: _tiles,
                ),
              ),
              MarkerLayer(
                markers: [
                  for (final vehicle in _vehicles)
                    _vehicleMarker(l10n, vehicle),
                  if (_shown ?? location.position case final position?)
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
        // The sheet covers the bottom 8 px of the map.
        const Positioned(left: 8, bottom: 12, child: _Attribution()),
        Positioned(
          right: 6,
          bottom: 58,
          child: TroskyMyLocationButton(
            semanticsLabel: l10n.homeMyLocation,
            following: _following,
            onPressed: _locate,
          ),
        ),
        Positioned(
          right: 10,
          bottom: 10,
          child: TroskySosButton(
            label: l10n.homeSos,
            semanticsLabel: l10n.homeSosLabel,
            onPressed: () {
              ref
                  .read(telemetryProvider)
                  .emit(TelemetryEvent('home_sos_tapped'));
              context.pushNamed(AppRoute.sosAlert.name, extra: const SosArgs());
            },
          ),
        ),
        Positioned(
          top: TroskySpacing.s8,
          left: TroskySpacing.s12,
          right: TroskySpacing.s12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (offline)
                const OfflineBanner(floating: true)
              else if (vehicles?.hasError ?? false)
                _VehiclesError(
                  message: l10n.homeVehiclesError,
                  retry: l10n.offlineRetry,
                  onRetry: () =>
                      ref.invalidate(nearbyVehiclesProvider(vehiclesCentre)),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Marker _vehicleMarker(AppLocalizations l10n, NearbyVehicleResponse vehicle) {
    final seats = vehicle.availableSeats;
    return Marker(
      key: ValueKey(vehicle.tripId),
      point: LatLng(vehicle.latitude, vehicle.longitude),
      width: TroskyBusPin.size.width,
      height: TroskyBusPin.size.height,
      child: TroskyBusPin(
        seats: seats,
        amber: seats <= fewSeats,
        heading: vehicle.heading,
        semanticsLabel: l10n.homeVehicle(vehicle.routeName, seats),
      ),
    );
  }
}

/// "© OpenStreetMap contributors", required on every map using its data
/// (decision 13). Opens the copyright page.
class _Attribution extends StatelessWidget {
  const _Attribution();

  static const String text = '© OpenStreetMap contributors';

  static void _open() => unawaited(
    launchUrl(HomeMap.osmCopyright, mode: LaunchMode.externalApplication),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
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
}

/// A small card over the map when vehicles could not be loaded, with Retry.
class _VehiclesError extends StatelessWidget {
  const _VehiclesError({
    required this.message,
    required this.retry,
    required this.onRetry,
  });

  final String message;
  final String retry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.only(left: TroskySpacing.s12),
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r12),
          boxShadow: TroskyShadows.mapFab,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                message,
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textPrimary,
                ),
              ),
            ),
            TroskyTextLink(prompt: '', action: retry, onPressed: onRetry),
          ],
        ),
      ),
    );
  }
}
