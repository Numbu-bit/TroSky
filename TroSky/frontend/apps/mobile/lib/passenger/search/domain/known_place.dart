import 'package:flutter/foundation.dart';

import 'known_places_data.dart';

/// Names where [knownPlaces] come from under About > Open-source licenses:
/// both licences ask for a credit people can see. Called once, in main.
void registerKnownPlacesCredit() => LicenseRegistry.addLicense(
  () => Stream.value(
    const LicenseEntryWithLineBreaks(
      ['Accra places'],
      'Positions of areas and junctions in and around Accra, adapted from:\n\n'
      '"Accra, Ghana - General Transit Feed Specification", World Bank '
      '(2015 survey), CC BY 4.0: '
      'https://creativecommons.org/licenses/by/4.0/\n\n'
      '© OpenStreetMap contributors, Open Database License (ODbL): '
      'https://www.openstreetmap.org/copyright',
    ),
  ),
);

/// An area or junction in and around Accra the app can find by name, so a
/// search for one TroSky doesn't stop at can offer the nearest stops.
///
/// It is not a stop: it has no backend id and can't be booked to.
@immutable
class KnownPlace {
  const KnownPlace(
    this.name,
    this.latitude,
    this.longitude, [
    this.otherNames = const [],
  ]);

  final String name;
  final double latitude;
  final double longitude;

  /// Other spellings and names people type ("Bortiano").
  final List<String> otherNames;
}

/// The place [query] names, or null. An exact name wins, then one that
/// starts with the text, then one with a word that does. Below 3 letters
/// ("La", "37") only an exact name counts.
KnownPlace? findKnownPlace(
  String query, {
  List<KnownPlace> places = knownPlaces,
}) {
  final q = _plain(query);
  if (q.isEmpty) return null;
  KnownPlace? best;
  var bestRank = q.length < 3 ? 1 : 3;
  for (final place in places) {
    for (final name in [place.name, ...place.otherNames]) {
      final n = _plain(name);
      final rank = n == q
          ? 0
          : n.startsWith(q)
          ? 1
          : n.contains(' $q')
          ? 2
          : 3;
      if (rank < bestRank) {
        best = place;
        bestRank = rank;
      }
    }
  }
  return best;
}

/// Lower case, letters and digits only, single spaces, without the "Accra"
/// or "Ghana" people add to a place's name.
String _plain(String text) {
  final words = text
      .toLowerCase()
      .replaceAll(RegExp("['’]"), '')
      .split(RegExp('[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  while (words.length > 1 && (words.last == 'accra' || words.last == 'ghana')) {
    words.removeLast();
  }
  return words.join(' ');
}
