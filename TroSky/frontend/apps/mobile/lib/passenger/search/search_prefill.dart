import 'package:flutter/foundation.dart';
import 'package:trosky_api/trosky_api.dart';

/// A journey to search for, filled in before Search (P-02) opens: from a
/// favourite route chip on Home, a seat that came free on the waiting list, or a saved place (destination only, from
/// where the passenger is now).
@immutable
class SearchPrefill {
  const SearchPrefill({
    required String this.originStopId,
    required String this.originStopName,
    required this.destinationStopId,
    required this.destinationStopName,
    this.travelDate,
    this.passengers = 1,
  });

  SearchPrefill.fromFavourite(FavouriteRouteResponse route)
    : originStopId = route.originStopId,
      originStopName = route.originStopName,
      destinationStopId = route.destinationStopId,
      destinationStopName = route.destinationStopName,
      travelDate = null,
      passengers = 1;

  /// To [destinationStopName] from the current location (audit 04, P1
  /// #16: a saved place is a one-tap destination, as on Uber and Bolt).
  const SearchPrefill.to({
    required this.destinationStopId,
    required this.destinationStopName,
  }) : originStopId = null,
       originStopName = null,
       travelDate = null,
       passengers = 1;

  /// Null for "from my current location".
  final String? originStopId;
  final String? originStopName;
  final String destinationStopId;
  final String destinationStopName;

  /// The day to travel (a waiting-list seat); null, or a day already
  /// begun, searches from now.
  final DateTime? travelDate;
  final int passengers;
}
