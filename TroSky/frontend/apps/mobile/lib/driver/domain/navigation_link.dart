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
/// through the stops still ahead to the last one: the stops ahead start at
/// the one nearest the driver, or the one after it once that is within
/// [reachedStopM]. Without the driver's position, all stops are ahead.
///
/// Null when the route has no stops (backend before 0.14.0).
Uri? googleMapsDirections({
  required List<StopResponse> stops,
  required bool started,
  LatLng? driver,
}) {
  if (stops.isEmpty) return null;
  if (!started) return _directions(stops.first, const []);

  var ahead = 0;
  if (driver != null) {
    const distance = Distance();
    var nearest = 0;
    var nearestM = double.infinity;
    for (final (i, stop) in stops.indexed) {
      final m = distance(driver, LatLng(stop.latitude, stop.longitude));
      if (m < nearestM) {
        nearest = i;
        nearestM = m;
      }
    }
    ahead = nearestM <= reachedStopM ? nearest + 1 : nearest;
    // At the last stop: still lead there.
    if (ahead >= stops.length) ahead = stops.length - 1;
  }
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
