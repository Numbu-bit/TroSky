// "Navigate in Google Maps" on the active trip (audit P1, decision 55).
//
// TroSky doesn't do turn-by-turn itself: the driver's trip opens in the
// Google Maps app (or the browser without it) with the stops still ahead as
// waypoints and the last stop as the destination. Google Maps starts from
// the phone's own position, so the app never puts the driver's position in
// the link: only the stops' coordinates, which are public.

import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/app_providers.dart';
import 'driver_providers.dart';

/// Google Maps' links take at most 9 waypoints on phones.
const int maxGoogleWaypoints = 9;

/// Within this distance of a stop, the driver is at it: navigation starts
/// from the stop after.
const double atStopMeters = 150;

/// The trip's ordered stops (origin first) from `GET /trips/{id}`.
final driverTripStopsProvider = FutureProvider.autoDispose
    .family<Result<List<StopResponse>>, String>((ref, tripId) async {
      ref.watch(driverAccountProvider);
      final result = await ref.read(routeRepositoryProvider).trip(tripId);
      return switch (result) {
        Ok(:final value) => Ok(value.stops),
        Err(:final failure) => Err(failure),
      };
    }, retry: noRetry);

/// The phone's last known position, or null (no permission, no fix yet).
/// Never sent anywhere: it only picks which stops are still ahead.
typedef LastPosition = Future<({double lat, double lng})?> Function();

final driverLastPositionProvider = Provider<LastPosition>(
  (ref) => () async {
    try {
      final p = await Geolocator.getLastKnownPosition().timeout(
        const Duration(seconds: 2),
      );
      return p == null ? null : (lat: p.latitude, lng: p.longitude);
    } on Object {
      return null;
    }
  },
);

/// Opens [url] outside the app (Google Maps, else the browser). True when
/// something opened it. A seam for tests.
final externalUrlLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) =>
      (url) => launchUrl(url, mode: LaunchMode.externalApplication),
);

/// The stops still ahead. Before the trip starts the driver heads for the
/// origin, so every stop is ahead. Under way without a position, every
/// stop after the origin. With a position, the stops after the stretch of
/// route the driver is nearest to, plus that stretch's end; a stop within
/// [atStopMeters] counts as reached.
List<StopResponse> stopsAhead(
  List<StopResponse> stops, {
  required bool started,
  ({double lat, double lng})? position,
}) {
  if (stops.isEmpty) return const [];
  if (!started) return stops;
  if (stops.length == 1) return stops;
  if (position == null) return stops.sublist(1);

  // Which stretch (stop k to stop k+1) is the driver on?
  var best = 0;
  var bestMeters = double.infinity;
  for (var k = 0; k < stops.length - 1; k++) {
    final d = _metersToSegment(position, stops[k], stops[k + 1]);
    if (d < bestMeters) {
      bestMeters = d;
      best = k;
    }
  }
  var next = best + 1;
  // Already at the stretch's end: head for the one after (unless it's the
  // last stop, which stays the destination).
  if (next < stops.length - 1 &&
      _meters(position, stops[next]) <= atStopMeters) {
    next++;
  }
  return stops.sublist(next);
}

/// The Google Maps directions link for [ahead]: the last stop is the
/// destination, the ones before it waypoints (the nearest
/// [maxGoogleWaypoints]), driving, starting navigation at once.
Uri googleMapsDirections(List<StopResponse> ahead) {
  assert(ahead.isNotEmpty, 'nothing to navigate to');
  final destination = ahead.last;
  final waypoints = ahead
      .sublist(0, ahead.length - 1)
      .take(maxGoogleWaypoints)
      .map(_coords)
      .join('|');
  return Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': _coords(destination),
    if (waypoints.isNotEmpty) 'waypoints': waypoints,
    'travelmode': 'driving',
    'dir_action': 'navigate',
  });
}

/// A Google Maps search for the stop's name, when the trip's stops can't be
/// loaded: the driver still gets there.
Uri googleMapsSearch(String stopName) => Uri.https(
  'www.google.com',
  '/maps/search/',
  {'api': '1', 'query': '$stopName, Ghana'},
);

String _coords(StopResponse s) =>
    '${s.latitude.toStringAsFixed(6)},${s.longitude.toStringAsFixed(6)}';

const double _earthMeters = 6371000;

/// Distance in metres on a local flat projection: fine across a city.
double _meters(({double lat, double lng}) p, StopResponse s) {
  final (x, y) = _project(p.lat, p.lng, s.latitude, s.longitude, p.lat);
  return math.sqrt(x * x + y * y);
}

double _metersToSegment(
  ({double lat, double lng}) p,
  StopResponse a,
  StopResponse b,
) {
  final (ax, ay) = _project(a.latitude, a.longitude, p.lat, p.lng, p.lat);
  final (bx, by) = _project(b.latitude, b.longitude, p.lat, p.lng, p.lat);
  // The driver is at the origin (0, 0).
  final dx = bx - ax;
  final dy = by - ay;
  final len2 = dx * dx + dy * dy;
  final t = len2 == 0 ? 0.0 : ((-ax * dx - ay * dy) / len2).clamp(0.0, 1.0);
  final cx = ax + t * dx;
  final cy = ay + t * dy;
  return math.sqrt(cx * cx + cy * cy);
}

(double, double) _project(
  double lat,
  double lng,
  double originLat,
  double originLng,
  double refLat,
) {
  final rad = math.pi / 180;
  final x = (lng - originLng) * rad * math.cos(refLat * rad) * _earthMeters;
  final y = (lat - originLat) * rad * _earthMeters;
  return (x, y);
}
