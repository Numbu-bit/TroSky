import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';

/// A stop this close to the driver counts as reached: navigation starts
/// from the one after it.
const double reachedStopM = 250;

/// Google Maps on a phone takes at most this many stops between here and
/// the destination.
const int maxWaypoints = 3;

/// Turn-by-turn directions for a trip, in the Google Maps app (or the
/// browser where it is missing), with a Google Maps URL
/// (developers.google.com/maps/documentation/urls): no API key, no cost.
///
/// Before the trip starts it leads to the first stop. Under way it leads
/// through the stops still ahead to the last one. The first stop ahead is
/// the one after the nearest stop when the driver is within [reachedStopM]
/// of it or already on the road from it to the next one (closer to the
/// next stop than the nearest stop is), else the nearest stop itself. So a
/// driver who has just left a stop is never sent back to it.
///
/// Under way without the driver's position, it leads straight to the last
/// stop: any stop could be behind the bus, and turning it round is worse
/// than skipping a waypoint.
///
/// Null when the route has no stops (backend before 0.14.0).
Uri? googleMapsDirections({
  required List<StopResponse> stops,
  required bool started,
  LatLng? driver,
}) {
  if (stops.isEmpty) return null;
  if (!started) return _directions(stops.first, const []);

  if (driver == null) return _directions(stops.last, const []);

  const distance = Distance();
  LatLng at(StopResponse stop) => LatLng(stop.latitude, stop.longitude);
  var nearest = 0;
  var nearestM = double.infinity;
  for (final (i, stop) in stops.indexed) {
    final m = distance(driver, at(stop));
    if (m < nearestM) {
      nearest = i;
      nearestM = m;
    }
  }
  final hasNext = nearest + 1 < stops.length;
  final pastNearest =
      nearestM <= reachedStopM ||
      (hasNext &&
          distance(driver, at(stops[nearest + 1])) <
              distance(at(stops[nearest]), at(stops[nearest + 1])));
  // At (or past) the last stop: still lead there.
  final ahead = pastNearest && hasNext ? nearest + 1 : nearest;
  final remaining = stops.sublist(ahead);
  final between = remaining.sublist(0, remaining.length - 1);
  return _directions(
    remaining.last,
    between.length <= maxWaypoints ? between : between.sublist(0, maxWaypoints),
  );
}

Uri _directions(StopResponse destination, List<StopResponse> via) =>
    Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': _point(destination),
      if (via.isNotEmpty) 'waypoints': via.map(_point).join('|'),
      'travelmode': 'driving',
      'dir_action': 'navigate',
    });

String _point(StopResponse stop) =>
    '${stop.latitude.toStringAsFixed(6)},${stop.longitude.toStringAsFixed(6)}';
