// Which Ghanaian network a mobile number's prefix belongs to, so the Add
// MoMo form can say "this looks like a Telecel number" before saving it
// as MTN (owner's phone test, 17 Dec 2026).
//
// Prefixes from the NCA numbering plan as listed on
// https://en.wikipedia.org/wiki/Telephone_numbers_in_Ghana (Dec 2026).
// Numbers can be ported between networks, so a mismatch is a warning the
// passenger can override, never a hard block.

enum MobileNetwork { mtn, telecel, airteltigo }

const Map<String, MobileNetwork> _prefixes = {
  '24': MobileNetwork.mtn,
  '25': MobileNetwork.mtn,
  '53': MobileNetwork.mtn,
  '54': MobileNetwork.mtn,
  '55': MobileNetwork.mtn,
  '59': MobileNetwork.mtn,
  '20': MobileNetwork.telecel,
  '50': MobileNetwork.telecel,
  '26': MobileNetwork.airteltigo,
  '27': MobileNetwork.airteltigo,
  '56': MobileNetwork.airteltigo,
  '57': MobileNetwork.airteltigo,
};

/// The network [e164] (`+233XXXXXXXXX`) was issued on, or null when the
/// prefix isn't a known mobile one.
MobileNetwork? networkOf(String e164) {
  if (!e164.startsWith('+233') || e164.length != 13) return null;
  return _prefixes[e164.substring(4, 6)];
}
