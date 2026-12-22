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
/// starts with the text, then one with a word that does, then one a single
/// letter away ("Kassoa"). Null when several fit equally ("barrier"): the
/// app doesn't guess. Below 3 letters ("La", "37") only an exact name counts.
KnownPlace? findKnownPlace(
  String query, {
  List<KnownPlace> places = knownPlaces,
}) {
  final q = _plain(query);
  if (q.isEmpty) return null;
  // The best matches so far, each with the name that matched.
  var bestRank = q.length < 3 ? 0 : 3;
  final best = <KnownPlace, String>{};
  for (final place in places) {
    for (final name in [place.name, ...place.otherNames]) {
      final n = _plain(name);
      final rank = n == q
          ? 0
          : n.startsWith(q)
          ? 1
          : n.contains(' $q')
          ? 2
          : q.length >= 5 && _oneLetterApart(n, q)
          ? 3
          : 4;
      if (rank > bestRank) continue;
      if (rank < bestRank) best.clear();
      bestRank = rank;
      final seen = best[place];
      if (seen == null || n.length < seen.length) best[place] = n;
    }
  }
  if (best.length < 2) return best.keys.firstOrNull;
  // "aden" is Adenta, not Adenta Barrier: the name the others only add to.
  for (final MapEntry(key: place, value: name) in best.entries) {
    if (bestRank == 1 && best.values.every((n) => n.startsWith(name))) {
      return place;
    }
  }
  return null;
}

/// Lower case, letters and digits only, single spaces, without the "Accra"
/// or "Ghana" people add before or after a place's name.
String _plain(String text) {
  const extra = {'accra', 'ghana'};
  final words = text
      .toLowerCase()
      .replaceAll(RegExp("['’]"), '')
      .split(RegExp('[^a-z0-9]+'))
      .where((w) => w.isNotEmpty)
      .toList();
  while (words.length > 1 && extra.contains(words.last)) {
    words.removeLast();
  }
  while (words.length > 1 && extra.contains(words.first)) {
    words.removeAt(0);
  }
  return words.join(' ');
}

/// Whether one letter added, left out or changed turns [a] into [b].
bool _oneLetterApart(String a, String b) {
  final (short, long) = a.length <= b.length ? (a, b) : (b, a);
  if (long.length - short.length > 1) return false;
  var i = 0;
  while (i < short.length && short[i] == long[i]) {
    i++;
  }
  if (i == long.length) return false;
  final rest = short.length == long.length ? i + 1 : i;
  return short.substring(rest) == long.substring(i + 1);
}
