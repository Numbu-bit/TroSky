// The mock's stand-in for the backend's signed boarding code
// (backend/app/utilities/boarding_code.py): same 30-second windows, same
// "this window or the one before" rule, but unsigned, so only the mock
// accepts it. Sample data only.

/// Seconds each code lasts before the next one (the backend's
/// `BOARDING_CODE_ROTATE_SECONDS` default).
const int mockBoardingRotateSeconds = 30;

const String _prefix = 'mock-board';

int mockBoardingWindow(DateTime now) =>
    now.toUtc().millisecondsSinceEpoch ~/ 1000 ~/ mockBoardingRotateSeconds;

/// The code the mock driver shows for [tripId] at [now].
String mockBoardingCode(String tripId, DateTime now) =>
    '$_prefix.$tripId.${mockBoardingWindow(now)}';

/// The trip in [code] if it is a mock boarding code still current at
/// [now]; `(null, false)` when it isn't one; `(trip, false)` when expired.
({String? tripId, bool current}) readMockBoardingCode(
  String code,
  DateTime now,
) {
  final parts = code.split('.');
  if (parts.length != 3 || parts[0] != _prefix) {
    return (tripId: null, current: false);
  }
  final window = int.tryParse(parts[2]);
  if (window == null) return (tripId: null, current: false);
  final age = mockBoardingWindow(now) - window;
  return (tripId: parts[1], current: age >= 0 && age <= 1);
}
