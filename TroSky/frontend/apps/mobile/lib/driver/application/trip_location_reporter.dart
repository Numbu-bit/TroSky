import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import '../../app/signed_in_user.dart';
import '../../app/telemetry.dart';
import '../../passenger/home/application/home_providers.dart';
import '../../passenger/home/data/location_service.dart';
import 'driver_providers.dart';
import 'trip_actions.dart';

/// One GPS fix from the driver's phone.
@immutable
class DriverFix {
  const DriverFix({
    required this.latitude,
    required this.longitude,
    required this.recordedAt,
    this.speedKmh,
    this.headingDegrees,
    this.accuracyMeters,
    this.isMocked = false,
  });

  final double latitude;
  final double longitude;
  final DateTime recordedAt;
  final double? speedKmh;
  final double? headingDegrees;
  final double? accuracyMeters;

  /// Made up by a mock-location app, not read from the GPS (Android, and
  /// iOS 15 and later).
  final bool isMocked;
}

/// Whether made-up positions are kept from the server: in production
/// builds. Test builds may drive a trip with a mock-location app; set
/// `REFUSE_FAKE_GPS` to choose for one build (decision 69).
const bool refuseFakeGps = bool.fromEnvironment(
  'REFUSE_FAKE_GPS',
  defaultValue: String.fromEnvironment('DEPLOY_ENV') == 'prod',
);

final refuseFakeGpsProvider = Provider<bool>((ref) => refuseFakeGps);

/// The phone's position, as a stream that keeps running while the driver
/// is in another app (Google Maps for directions): on Android through a
/// foreground service with its own notification, on iOS through the
/// "location" background mode with the blue status-bar pill.
abstract interface class DriverPositionSource {
  /// [notificationTitle] and [notificationText] are the Android
  /// foreground-service notification's words.
  Stream<DriverFix> watch({
    required String notificationTitle,
    required String notificationText,
  });
}

/// [DriverPositionSource] on the geolocator plugin.
class GeolocatorDriverPositionSource implements DriverPositionSource {
  const GeolocatorDriverPositionSource();

  @override
  Stream<DriverFix> watch({
    required String notificationTitle,
    required String notificationText,
  }) {
    final LocationSettings settings = switch (defaultTargetPlatform) {
      TargetPlatform.android => AndroidSettings(
        accuracy: LocationAccuracy.high,
        intervalDuration: TripLocationReporter.sendEvery,
        foregroundNotificationConfig: ForegroundNotificationConfig(
          notificationTitle: notificationTitle,
          notificationText: notificationText,
          notificationChannelName: notificationTitle,
          // Keeps the CPU awake between fixes so each one is sent.
          enableWakeLock: true,
          setOngoing: true,
        ),
      ),
      TargetPlatform.iOS => AppleSettings(
        accuracy: LocationAccuracy.high,
        activityType: ActivityType.automotiveNavigation,
        allowBackgroundLocationUpdates: true,
        showBackgroundLocationIndicator: true,
      ),
      _ => const LocationSettings(accuracy: LocationAccuracy.high),
    };
    return Geolocator.getPositionStream(locationSettings: settings).map(
      (p) => DriverFix(
        latitude: p.latitude,
        longitude: p.longitude,
        recordedAt: p.timestamp.toUtc(),
        // Negative values mean "unknown" on both platforms.
        speedKmh: p.speed >= 0 ? p.speed * 3.6 : null,
        headingDegrees: p.heading >= 0 && p.heading <= 360 ? p.heading : null,
        accuracyMeters: p.accuracy >= 0 ? p.accuracy : null,
        isMocked: p.isMocked,
      ),
    );
  }
}

final driverPositionSourceProvider = Provider<DriverPositionSource>(
  (ref) => const GeolocatorDriverPositionSource(),
);

/// Whether the app is in front. The GPS stream may only start then:
/// Android 12+ refuses to start a foreground service from the background,
/// and iOS doesn't start "while using" updates there, both without an
/// error reaching Dart.
final appInForegroundProvider = Provider<bool Function()>(
  (ref) => () {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  },
);

/// What the reporter is doing, for the trip screen's notice.
sealed class TripLocationState {
  const TripLocationState();
}

/// No trip needs the driver's position now.
class TripLocationIdle extends TripLocationState {
  const TripLocationIdle();
}

/// Sending [tripId]'s position. [lastSentAt] is null until the server
/// has taken one.
class TripLocationSending extends TripLocationState {
  const TripLocationSending(this.tripId, {this.lastSentAt});

  final String tripId;
  final DateTime? lastSentAt;
}

/// [tripId] needs the position but the app can't read it: the phone's
/// location is off, or the driver refused the permission ([forever]: only
/// the phone's settings can change it).
class TripLocationBlocked extends TripLocationState {
  const TripLocationBlocked(
    this.tripId, {
    required this.gpsOff,
    this.forever = false,
  });

  final String tripId;
  final bool gpsOff;
  final bool forever;
}

/// [tripId] needs the position, but the phone's comes from a mock-location
/// app. Nothing is sent until a real one arrives.
class TripLocationFake extends TripLocationState {
  const TripLocationFake(this.tripId);

  final String tripId;
}

/// Sends the driver's GPS to `POST /driver-trips/{id}/location` while a
/// trip needs it: from [startBefore] the departure of the next accepted
/// trip, and while it is boarding, under way or paused. The server moves
/// the trip along from these positions (boarding, start, arrive), drops
/// passengers off at their stops, checks boarding scans against the
/// vehicle's position, and shows passengers the bus live.
///
/// One position every [sendEvery] (the server takes 30 a minute). The
/// newest fix wins: a fix that can't be sent is replaced by the next one,
/// never queued, so a weak signal doesn't end in a burst of old points.
class TripLocationReporter extends Notifier<TripLocationState> {
  /// The server takes positions from 30 minutes before departure
  /// (TRIP_AUTO_WINDOW_MINUTES); starting a little later avoids refusals.
  static const Duration startBefore = Duration(minutes: 25);
  static const Duration sendEvery = Duration(seconds: 5);

  /// How long to wait after the server refuses (too many, not yet open).
  static const Duration backOff = Duration(minutes: 1);

  /// Fixes worse than this tell the server nothing useful.
  static const double worstAccuracyMeters = 150;

  /// A stream this long without a fix is started again when the driver
  /// comes back to the app.
  static const Duration quietFor = Duration(seconds: 30);

  StreamSubscription<DriverFix>? _fixes;
  Timer? _tick;
  String? _tripId;
  DriverFix? _pending;
  DateTime? _lastSent;
  DateTime? _pausedUntil;
  bool _sending = false;

  DriverFix? _latest;

  /// The newest fix, when it is at most [within] old: where the vehicle
  /// is now, for completing the trip.
  DriverFix? freshFix({Duration within = const Duration(minutes: 1)}) {
    final fix = _latest;
    if (fix == null || _now().difference(fix.recordedAt) > within) return null;
    return fix;
  }

  /// Counts [_check] runs: a run that finds a newer one started after any
  /// await stops there, so two runs never both open a stream.
  int _run = 0;

  /// When the stream started, and when its last fix came.
  DateTime? _streamStartedAt;
  DateTime? _lastFixAt;

  /// Trips the server says aren't this driver's (any more).
  final Set<String> _refused = {};
  String? _notificationTitle;
  String? _notificationText;

  DateTime _now() => ref.read(clockProvider)();

  @override
  TripLocationState build() {
    ref.onDispose(_stop);
    // A timer re-checks the departure window; a change in today's
    // trips (started, ended, accepted) re-checks at once.
    final timer = Timer.periodic(const Duration(seconds: 30), (_) => _check());
    ref.onDispose(timer.cancel);
    ref.listen(driverTodayTripsProvider, (_, _) => _check());
    // Completed without a connection (decision 65): stop sharing at once.
    ref.listen(tripActionsProvider.select((s) => s.done), (_, _) => _check());
    final lifecycle = AppLifecycleListener(onResume: resumed);
    ref.onDispose(lifecycle.dispose);
    scheduleMicrotask(_check);
    return const TripLocationIdle();
  }

  /// The words on Android's "sharing your location" notification, in the
  /// app's language. Set by the app before the first trip.
  void setNotification({required String title, required String text}) {
    _notificationTitle = title;
    _notificationText = text;
  }

  /// The trip whose position the server wants now, if any.
  String? _tripToReport() {
    final trips = ref.read(driverTodayTripsProvider).value?.valueOrNull?.items;
    if (trips == null) return null;
    final trip = currentTrip(
      withDriverActions(trips, ref.read(tripActionsProvider).done),
    );
    if (trip == null || _refused.contains(trip.tripId)) return null;
    return switch (trip.status) {
      TripStatus.boarding ||
      TripStatus.inProgress ||
      TripStatus.paused => trip.tripId,
      TripStatus.scheduled
          when !_now().isBefore(
            trip.scheduledDepartureAt.subtract(startBefore),
          ) =>
        trip.tripId,
      _ => null,
    };
  }

  /// The app is in front again: back from the phone's settings or the
  /// permission dialog (look again, without asking), from a trip that
  /// came due while the app was in the background (start it now), or from
  /// a stream that went quiet (start it again).
  @visibleForTesting
  void resumed() {
    final current = state;
    final quietSince = _lastFixAt ?? _streamStartedAt;
    final quiet =
        (current is TripLocationSending || current is TripLocationFake) &&
        quietSince != null &&
        _now().difference(quietSince) > quietFor;
    unawaited(_check(force: current is TripLocationBlocked || quiet));
  }

  /// Called after the driver taps "Turn on": asks for the permission
  /// again where the phone still can.
  Future<void> retry() => _check(force: true, request: true);

  /// [force] starts over even for the same trip; [request] shows the
  /// phone's permission dialog when the app may still ask. It asks on its
  /// own only when a new trip starts, never on a timer, so a driver who
  /// said no isn't asked again every half minute.
  Future<void> _check({bool force = false, bool request = false}) async {
    if (!ref.mounted) return;
    final tripId = _tripToReport();
    if (tripId == _tripId && !force) return;
    final isNewTrip = tripId != _tripId;
    final run = ++_run;
    _stop();
    if (tripId == null) {
      state = const TripLocationIdle();
      return;
    }
    // In the background the stream can't start (and no dialog should
    // show): the trip stays unclaimed, and [resumed] starts it.
    if (!ref.read(appInForegroundProvider)()) {
      state = const TripLocationIdle();
      return;
    }
    _tripId = tripId;
    // A refusal from a send in flight (_stop) also ends this run.
    bool current() => ref.mounted && run == _run && _tripId == tripId;
    final location = ref.read(locationServiceProvider);
    if (!await location.serviceEnabled()) {
      if (current()) state = TripLocationBlocked(tripId, gpsOff: true);
      return;
    }
    if (!current()) return;
    var permission = await location.checkPermission();
    if (current() &&
        permission == LocationPermissionStatus.denied &&
        (request || isNewTrip)) {
      permission = await location.requestPermission();
    }
    if (!current()) return;
    if (permission != LocationPermissionStatus.granted) {
      state = TripLocationBlocked(
        tripId,
        gpsOff: false,
        forever: permission == LocationPermissionStatus.deniedForever,
      );
      return;
    }
    state = TripLocationSending(tripId);
    _emit('driver_gps_started');
    _streamStartedAt = _now();
    _fixes = ref
        .read(driverPositionSourceProvider)
        .watch(
          notificationTitle: _notificationTitle ?? 'TroSky',
          notificationText:
              _notificationText ?? 'Sharing your location with passengers',
        )
        .listen(
          (fix) {
            _lastFixAt = _now();
            if (fix.isMocked && ref.read(refuseFakeGpsProvider)) {
              _pending = null;
              _latest = null;
              if (state is! TripLocationFake) {
                state = TripLocationFake(tripId);
                _emit('driver_gps_fake');
              }
              return;
            }
            if (state is TripLocationFake) {
              state = TripLocationSending(tripId);
            }
            _pending = fix;
            _latest = fix;
            // As for the server: a very rough fix would only make the map jump.
            final accuracy = fix.accuracyMeters;
            if (accuracy == null || accuracy <= worstAccuracyMeters) {
              ref
                  .read(driverMapFixProvider.notifier)
                  .show(LatLng(fix.latitude, fix.longitude), at: _now());
            }
            unawaited(_send());
          },
          onError: (Object error) {
            // Location switched off mid-trip, or the permission taken away.
            if (!current()) return;
            _stop();
            _tripId = tripId;
            state = TripLocationBlocked(
              tripId,
              gpsOff: error is LocationServiceDisabledException,
            );
          },
        );
    // Fixes can arrive faster than the server takes them; the tick sends
    // the newest one held back.
    _tick = Timer.periodic(sendEvery, (_) => unawaited(_send()));
  }

  Future<void> _send() async {
    final tripId = _tripId;
    final fix = _pending;
    if (tripId == null || fix == null || _sending) return;
    final now = _now();
    if (_pausedUntil != null && now.isBefore(_pausedUntil!)) return;
    if (_lastSent != null && now.difference(_lastSent!) < sendEvery) return;
    final accuracy = fix.accuracyMeters;
    if (accuracy != null && accuracy > worstAccuracyMeters) return;
    _pending = null;
    _sending = true;
    _lastSent = now;
    final result = await ref
        .read(driverTripRepositoryProvider)
        .reportLocation(
          tripId,
          LocationPingRequest(
            latitude: fix.latitude,
            longitude: fix.longitude,
            speedKmh: fix.speedKmh,
            headingDegrees: fix.headingDegrees,
            accuracyMeters: fix.accuracyMeters,
            recordedAt: fix.recordedAt,
          ),
        );
    _sending = false;
    if (!ref.mounted || _tripId != tripId) return;
    switch (result) {
      case Ok(:final value):
        _pausedUntil = null;
        // A made-up fix may have come while this one was on its way.
        if (state is! TripLocationFake) {
          state = TripLocationSending(tripId, lastSentAt: now);
        }
        // The server moved the trip along (boarding, under way, arrived):
        // the screens show the new status.
        final known = ref
            .read(driverTodayTripsProvider)
            .value
            ?.valueOrNull
            ?.items
            .where((t) => t.tripId == tripId)
            .firstOrNull
            ?.status;
        if (value.tripStatus != null && value.tripStatus != known) {
          ref.invalidate(driverTodayTripsProvider);
        }
      case Err(:final failure):
        switch (failure.code) {
          // Not open yet, or over: today's trips say what's next.
          case 'TRIP_NOT_IN_PROGRESS':
            _pausedUntil = now.add(backOff);
            ref.invalidate(driverTodayTripsProvider);
          case 'RATE_LIMIT_EXCEEDED':
            _pausedUntil = now.add(backOff);
          // Someone else drives it now.
          case 'FORBIDDEN' || 'NOT_FOUND':
            _refused.add(tripId);
            _stop();
            state = const TripLocationIdle();
            ref.invalidate(driverTodayTripsProvider);
          // A jump the server doesn't believe, a dropped connection: the
          // next fix tries again.
          default:
            break;
        }
        _emit('driver_gps_refused', {'code': failure.code});
    }
  }

  void _emit(String name, [Map<String, Object?> data = const {}]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, data));

  void _stop() {
    unawaited(_fixes?.cancel());
    _fixes = null;
    _tick?.cancel();
    _tick = null;
    _tripId = null;
    _pending = null;
    _lastSent = null;
    _pausedUntil = null;
    _streamStartedAt = null;
    _lastFixAt = null;
  }
}

/// Where the trip's GPS last saw the vehicle, for the driver's own map.
///
/// The map reads the fixes the trip already gets and never opens a stream
/// of its own: the geolocator plugin has one stream per app, so the map's
/// would take the place of the one above, without its foreground service,
/// and passengers would lose the bus once the driver opens another app.
///
/// It stays after the trip, with its time, so the map can tell when the
/// phone has answered since.
class DriverMapFix extends Notifier<MapFix?> {
  @override
  MapFix? build() {
    // The next driver on this phone never sees the last one's trip.
    ref.watch(signedInUserIdProvider);
    return null;
  }

  void show(LatLng position, {required DateTime at}) =>
      state = (position: position, at: at);
}

typedef MapFix = ({LatLng position, DateTime at});

final driverMapFixProvider = NotifierProvider<DriverMapFix, MapFix?>(
  DriverMapFix.new,
);

/// Kept alive by the driver interface (decision 47): the position keeps
/// going while the driver is on another tab or in another app.
final tripLocationReporterProvider =
    NotifierProvider.autoDispose<TripLocationReporter, TripLocationState>(
      TripLocationReporter.new,
    );
