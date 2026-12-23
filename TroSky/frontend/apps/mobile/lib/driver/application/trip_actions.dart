// What the driver does during a trip (Start, Pause, Resume, Complete, Drop
// off, Not here, cash received or not), sent in order and kept until the server
// has it (decision 65).
//
// Accra has dead zones. An action that can't reach the server waits here,
// shows on screen as done with a notice that it still has to be sent, and
// goes out by itself when the connection is back, also after the app was
// killed. A resend after a timeout changes nothing while the trip is still
// in the state the first one left it in
// (backend/app/services/trip_service.py, alighting_service.py).
// Known gap: when the server paused the trip by itself in between, a
// resent Start resumes it and moves its departure time.
//
// Waiting actions are kept in an encrypted box, tagged with the driver's
// account: another account on the same phone never sends them. Never log
// them: a completed trip carries a position.

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive/hive.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../app/app_providers.dart';
import '../../app/encrypted_box.dart';
import '../../app/telemetry.dart';
import 'driver_money_providers.dart' show fromPesewas, toPesewas;
import 'driver_providers.dart';

enum TripActionKind {
  start,
  pause,
  resume,
  end,
  dropOff,
  noShow,
  cashReceived,
  cashNotReceived;

  /// The driver's answer about a booking's cash.
  bool get isCash => this == cashReceived || this == cashNotReceived;
}

/// One thing the driver did on a trip.
@immutable
class TripAction {
  const TripAction({
    required this.id,
    required this.kind,
    required this.tripId,
    required this.at,
    this.passengerId,
    this.bookingId,
    this.latitude,
    this.longitude,
  });

  final String id;
  final TripActionKind kind;
  final String tripId;

  /// When the driver did it.
  final DateTime at;

  /// [TripActionKind.dropOff] and [TripActionKind.noShow]: the
  /// `booking_passenger_id`.
  final String? passengerId;

  /// [TripActionKind.isCash]: whose cash.
  final String? bookingId;

  /// [TripActionKind.end]: where the trip ended, when known.
  final double? latitude;
  final double? longitude;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'trip_id': tripId,
    'at': at.toUtc().toIso8601String(),
    'passenger_id': ?passengerId,
    'booking_id': ?bookingId,
    'latitude': ?latitude,
    'longitude': ?longitude,
  };

  factory TripAction.fromJson(Map<String, dynamic> json) => TripAction(
    id: json['id'] as String,
    kind: TripActionKind.values.byName(json['kind'] as String),
    tripId: json['trip_id'] as String,
    at: DateTime.parse(json['at'] as String),
    passengerId: json['passenger_id'] as String?,
    bookingId: json['booking_id'] as String?,
    latitude: (json['latitude'] as num?)?.toDouble(),
    longitude: (json['longitude'] as num?)?.toDouble(),
  );
}

/// Where waiting actions are kept between runs of the app, per account.
abstract interface class TripActionStore {
  Future<List<TripAction>> read(String account);
  Future<void> write(String account, List<TripAction> actions);

  /// Forgets every account's actions from before [oldest]: another driver
  /// may never sign in on this phone again.
  Future<void> purge(DateTime oldest);
}

/// [TripActionStore] in an AES-encrypted Hive box (see [openEncryptedBox]).
class EncryptedTripActionStore implements TripActionStore {
  EncryptedTripActionStore({
    FlutterSecureStorage secureStorage = troskySecureStorage,
    Random? random,
  }) : _secure = secureStorage,
       _random = random ?? Random.secure();

  static const String boxName = 'driver_trip_actions_v1';
  static const String secureStorageKey = 'trosky.driver_trip_actions.hive_key';

  final FlutterSecureStorage _secure;
  final Random _random;
  Future<Box<String>>? _box;

  Future<Box<String>> _open() async {
    try {
      return await (_box ??= openEncryptedBox(
        name: boxName,
        keyName: secureStorageKey,
        secure: _secure,
        random: _random,
      ));
    } on Object {
      _box = null; // Try to open it again next time.
      rethrow;
    }
  }

  @override
  Future<List<TripAction>> read(String account) async {
    final raw = (await _open()).get(account);
    return raw == null ? const [] : _parse(raw);
  }

  /// The actions in [raw]; one that can't be read never takes the others
  /// with it.
  static List<TripAction> _parse(String raw) {
    final actions = <TripAction>[];
    try {
      for (final item in jsonDecode(raw) as List) {
        try {
          actions.add(
            TripAction.fromJson(Map<String, dynamic>.from(item as Map)),
          );
        } on Object {
          continue;
        }
      }
    } on Object {
      // Not a list at all: nothing to keep.
    }
    return actions;
  }

  @override
  Future<void> purge(DateTime oldest) async {
    final box = await _open();
    for (final account in box.keys.cast<String>().toList()) {
      final saved = _parse(box.get(account) ?? '');
      final kept = [
        for (final action in saved)
          if (action.at.isAfter(oldest)) action,
      ];
      if (kept.isEmpty || kept.length < saved.length) {
        await write(account, kept);
      }
    }
  }

  @override
  Future<void> write(String account, List<TripAction> actions) async {
    final box = await _open();
    if (actions.isEmpty) return box.delete(account);
    await box.put(
      account,
      jsonEncode([for (final action in actions) action.toJson()]),
    );
  }
}

final tripActionStoreProvider = Provider<TripActionStore>(
  (ref) => EncryptedTripActionStore(),
);

/// How [TripActions.submit] ended.
sealed class TripActionOutcome {
  const TripActionOutcome();
}

/// The server has it.
class TripActionSent extends TripActionOutcome {
  const TripActionSent();
}

/// No connection: it is kept and sent by itself later.
class TripActionWaiting extends TripActionOutcome {
  const TripActionWaiting();
}

/// The server said no. Nothing is kept.
class TripActionRefused extends TripActionOutcome {
  const TripActionRefused(this.failure);
  final AppFailure failure;
}

@immutable
class TripActionsState {
  const TripActionsState({
    this.waiting = const [],
    this.stuck = false,
    this.settled = const [],
    this.refused,
  });

  /// Not sent yet, oldest first.
  final List<TripAction> waiting;

  /// The last try found no connection: the driver should know that
  /// [waiting] is still on the phone only.
  final bool stuck;

  /// Sent, but today's trips haven't been fetched since: still shown as
  /// done, so the screen doesn't step back for a moment.
  final List<TripAction> settled;

  /// One the server refused after the driver had moved on; null once
  /// dismissed.
  final ({TripAction action, AppFailure failure})? refused;

  /// What the screens show as done on top of the server's data. An action
  /// on its first try isn't there yet: its button shows progress instead.
  List<TripAction> get done => stuck ? [...settled, ...waiting] : settled;

  TripActionsState _with({
    List<TripAction>? waiting,
    bool? stuck,
    List<TripAction>? settled,
  }) => TripActionsState(
    waiting: waiting ?? this.waiting,
    stuck: stuck ?? this.stuck,
    settled: settled ?? this.settled,
    refused: refused,
  );

  TripActionsState _refusing(
    ({TripAction action, AppFailure failure})? refused,
  ) => TripActionsState(
    waiting: waiting,
    stuck: stuck,
    settled: settled,
    refused: refused,
  );
}

class TripActions extends Notifier<TripActionsState> {
  /// Waits between tries while there is no connection.
  static const List<Duration> backOff = [
    Duration(seconds: 5),
    Duration(seconds: 10),
    Duration(seconds: 20),
    Duration(seconds: 40),
    Duration(minutes: 1),
  ];

  /// Older than this, an action is dropped: the server closes trips by
  /// itself long before.
  static const Duration maxAge = Duration(hours: 12);

  /// After this many server errors (500s) in a row an action counts as
  /// refused, so one the server chokes on can't hold up the rest forever.
  static const int maxServerErrors = 8;

  /// The longest a tap waits for the saved actions to be read.
  static const Duration _storageWait = Duration(seconds: 2);

  String? _account;
  Future<void>? _loading;
  Future<void>? _sending;
  Timer? _retry;
  int _tries = 0;
  int _serverErrors = 0;

  /// Actions whose [submit] call is still waiting for the answer: it tells
  /// the driver itself, so a refusal isn't also put in the state.
  final Map<String, AppFailure?> _watched = {};

  @override
  TripActionsState build() {
    final account = ref.watch(driverAccountProvider);
    _account = account;
    _tries = 0;
    _serverErrors = 0;
    _watched.clear();
    _sending = null;
    ref.onDispose(() => _retry?.cancel());
    final lifecycle = AppLifecycleListener(onResume: _tryNow);
    ref.onDispose(lifecycle.dispose);
    // The server answers something else again: don't wait for the timer.
    ref.listen(serverStatusProvider, (before, now) {
      if (before == ServerState.unreachable && now != before) _tryNow();
    });
    // Fresh trips from the server already say what was sent. A drop-off or
    // a completed trip can't be undone, and the last cash answer stands, so
    // those may stay.
    ref.listen(driverTodayTripsProvider, (_, next) {
      if (next.isLoading ||
          next.value?.valueOrNull == null ||
          state.settled.isEmpty ||
          ref.read(driverSavedCopyProvider).showing(todayTripsKey) != null) {
        return;
      }
      state = state._with(
        settled: [
          for (final action in state.settled)
            if (action.kind.isCash ||
                action.kind == TripActionKind.dropOff ||
                action.kind == TripActionKind.noShow ||
                action.kind == TripActionKind.end)
              action,
        ],
      );
    });
    _loading = account == null ? null : _load(account);
    return const TripActionsState();
  }

  bool _current(String account) => ref.mounted && _account == account;

  Future<void> _load(String account) async {
    await null; // [state] can't be read while [build] runs.
    if (!_current(account)) return;
    final store = ref.read(tripActionStoreProvider);
    final oldest = ref.read(clockProvider)().subtract(maxAge);
    List<TripAction> saved;
    try {
      await store.purge(oldest);
      saved = await store.read(account);
    } on Object {
      return; // Storage unavailable: carry on without it.
    }
    if (!_current(account) || saved.isEmpty) return;
    final known = {for (final action in state.waiting) action.id};
    _set(account, [
      for (final action in saved)
        if (action.at.isAfter(oldest) && !known.contains(action.id)) action,
      ...state.waiting,
    ]);
    unawaited(_send(account));
  }

  void _set(String account, List<TripAction> waiting) {
    state = state._with(waiting: waiting);
    unawaited(_save(account, waiting));
  }

  Future<void> _save(String account, List<TripAction> waiting) async {
    try {
      await ref.read(tripActionStoreProvider).write(account, waiting);
    } on Object {
      // Kept in memory only: still sent unless the app is killed first.
    }
  }

  /// Sends what the driver just did, after anything still waiting.
  Future<TripActionOutcome> submit(
    TripActionKind kind,
    String tripId, {
    String? passengerId,
    String? bookingId,
    double? latitude,
    double? longitude,
  }) async {
    final account = _account;
    if (account == null) {
      return const TripActionRefused(
        UnauthorizedFailure(code: 'UNAUTHORIZED', message: 'Signed out.'),
      );
    }
    try {
      await _loading?.timeout(_storageWait);
    } on TimeoutException {
      // Slow storage never holds up the trip.
    }
    if (!_current(account)) return const TripActionWaiting();
    final action = TripAction(
      id: uuidV4(),
      kind: kind,
      tripId: tripId,
      at: ref.read(clockProvider)(),
      passengerId: passengerId,
      bookingId: bookingId,
      latitude: latitude,
      longitude: longitude,
    );
    _watched[action.id] = null;
    _set(account, [...state.waiting, action]);
    // A send already running may have looked past the end of the list just
    // before this one joined it: then send once more.
    await _send(account);
    if (_current(account) && _isWaiting(action) && !state.stuck) {
      await _send(account);
    }
    final failure = _watched.remove(action.id);
    if (failure != null) return TripActionRefused(failure);
    return _current(account) && !_isWaiting(action)
        ? const TripActionSent()
        : const TripActionWaiting();
  }

  bool _isWaiting(TripAction action) =>
      state.waiting.any((waiting) => waiting.id == action.id);

  /// "Try now": sends what is waiting without waiting for the timer.
  Future<void> retry() async {
    final account = _account;
    if (account != null) await _send(account);
  }

  void _tryNow() {
    if (state.waiting.isNotEmpty) unawaited(retry());
  }

  /// The driver has read that the server refused an action.
  void dismissRefused() => state = state._refusing(null);

  Future<void> _send(String account) {
    if (_sending case final running?) return running;
    late final Future<void> run;
    run = _sendAll(account).whenComplete(() {
      // Another account may have started its own meanwhile.
      if (identical(_sending, run)) _sending = null;
    });
    return _sending = run;
  }

  Future<void> _sendAll(String account) async {
    _retry?.cancel();
    _retry = null;
    var sent = false;
    while (_current(account) && state.waiting.isNotEmpty) {
      // Opened without a connection, the app has no access token yet: a
      // request now would only be answered 401.
      final tokens = ref.read(tokenManagerProvider);
      if (tokens.accessToken == null) {
        Result<String> refreshed;
        try {
          refreshed = await tokens.refresh();
        } on Object {
          // Secure storage unavailable: keep the actions and try later.
          refreshed = const Err(NetworkFailure());
        }
        if (!_current(account)) return;
        if (refreshed.failureOrNull case final failure?) {
          _retryLater(account, failure);
          return;
        }
      }
      final action = state.waiting.first;
      Result<Object> result;
      try {
        result = await _request(action);
      } on Object {
        // An id that isn't one (a damaged entry): it can never be sent.
        result = const Err(
          UnknownFailure(code: 'INVALID', message: 'Not a trip action.'),
        );
      }
      // Signed out meanwhile: the saved list still holds it.
      if (!_current(account)) return;
      final failure = result.failureOrNull;
      if (failure is ServerFailure) {
        _serverErrors++;
      } else {
        _serverErrors = 0;
      }
      // The session is over or not ready (401, suspended): that says
      // nothing about the action, so it is kept for the next sign-in.
      if (failure != null &&
          (TokenManager.endsSession(failure) ||
              isConnectionFailure(failure) &&
                  _serverErrors < maxServerErrors)) {
        _retryLater(account, failure);
        return;
      }
      _tries = 0;
      _serverErrors = 0;
      final wasStuck = state.stuck;
      final watched = _watched.containsKey(action.id);
      if (failure == null) {
        // A later action that worked makes an earlier refusal old news:
        // "couldn't start" when the trip has since been completed. Not a
        // cash answer: the driver now owes for cash they never had.
        final refused = state.refused?.action;
        if (refused?.tripId == action.tripId && refused?.kind.isCash != true) {
          dismissRefused();
        }
      } else if (watched) {
        _watched[action.id] = failure;
      } else {
        state = state._refusing((action: action, failure: failure));
      }
      sent = true;
      if (!watched) {
        ref
            .read(telemetryProvider)
            .emit(
              TelemetryEvent('driver_trip_action_sent_later', {
                'step': action.kind.name,
                'ok': failure == null,
              }),
            );
      }
      state = state._with(
        // Once one gets through, so should the rest: until one doesn't,
        // they stay shown as done.
        stuck: wasStuck && state.waiting.length > 1,
        settled: failure == null ? [...state.settled, action] : null,
      );
      _set(account, [
        for (final waiting in state.waiting)
          if (waiting.id != action.id) waiting,
      ]);
    }
    if (!_current(account) || !sent) return;
    // The screens show the server's own state again.
    ref
      ..invalidate(driverTodayTripsProvider)
      ..invalidate(driverManifestProvider)
      ..invalidate(driverProfileProvider)
      ..invalidate(driverEarningsTodayProvider);
  }

  void _retryLater(String account, AppFailure failure) {
    final wait = switch (failure) {
      RateLimitedFailure(:final retryAfter?) => retryAfter,
      _ => backOff[min(_tries, backOff.length - 1)],
    };
    _tries++;
    state = state._with(stuck: true);
    _retry = Timer(wait, () {
      _retry = null;
      unawaited(_send(account));
    });
  }

  Future<Result<Object>> _request(TripAction action) {
    final trips = ref.read(driverTripRepositoryProvider);
    return switch (action.kind) {
      TripActionKind.start => trips.start(action.tripId),
      TripActionKind.pause => trips.pause(action.tripId),
      TripActionKind.resume => trips.resume(action.tripId),
      TripActionKind.end => trips.end(
        action.tripId,
        EndTripRequest(latitude: action.latitude, longitude: action.longitude),
      ),
      TripActionKind.dropOff => trips.alight(
        action.tripId,
        action.passengerId!,
      ),
      TripActionKind.noShow => trips.noShow(action.tripId, action.passengerId!),
      TripActionKind.cashReceived ||
      TripActionKind.cashNotReceived => trips.recordCash(
        action.tripId,
        action.bookingId!,
        received: action.kind == TripActionKind.cashReceived,
      ),
    };
  }
}

/// Kept alive by the driver interface (`TripLocationHost`): waiting actions
/// go out whatever tab the driver is on.
final tripActionsProvider =
    NotifierProvider.autoDispose<TripActions, TripActionsState>(
      TripActions.new,
    );

/// [trips] as the driver left them: the actions [done] on the phone too.
List<DriverTripSummary> withDriverActions(
  List<DriverTripSummary> trips,
  List<TripAction> done,
) => done.isEmpty
    ? trips
    : [
        for (final trip in trips)
          trip.copyWith(
            status: done
                .where((action) => action.tripId == trip.tripId)
                .fold(
                  trip.status,
                  (status, action) => switch (action.kind) {
                    TripActionKind.start ||
                    TripActionKind.resume => TripStatus.inProgress,
                    TripActionKind.pause => TripStatus.paused,
                    TripActionKind.end => TripStatus.completed,
                    TripActionKind.dropOff ||
                    TripActionKind.noShow ||
                    TripActionKind.cashReceived ||
                    TripActionKind.cashNotReceived => status,
                  },
                ),
          ),
      ];

/// [passengers] of [tripId] as the driver left them: those dropped
/// off on the phone are off, and those not there are gone, sent or not.
List<ManifestEntryResponse> withPassengerActions(
  List<ManifestEntryResponse> passengers,
  String tripId,
  List<TripAction> done,
) {
  final missed = {
    for (final action in done)
      if (action.tripId == tripId && action.kind == TripActionKind.noShow)
        action.passengerId,
  };
  if (missed.isNotEmpty) {
    final group = <String, int>{};
    final there = <String, int>{};
    for (final p in passengers) {
      final booking = p.bookingId;
      if (booking == null) continue;
      group[booking] = (group[booking] ?? 0) + 1;
      if (!missed.contains(p.bookingPassengerId)) {
        there[booking] = (there[booking] ?? 0) + 1;
      }
    }
    passengers = [
      for (final p in passengers)
        if (!missed.contains(p.bookingPassengerId))
          _payingForThoseThere(p, there: there, group: group),
    ];
  }
  final off = {
    for (final action in done)
      if (action.tripId == tripId && action.kind == TripActionKind.dropOff)
        action.passengerId: action.at,
  };
  return off.isEmpty
      ? passengers
      : [
          for (final p in passengers)
            p.alightedAt == null && off.containsKey(p.bookingPassengerId)
                ? p.copyWith(alightedAt: off[p.bookingPassengerId])
                : p,
        ];
}

/// [p] with only the cash of those of the booking who came, as the server
/// works it out once it hears who didn't. Cash already handed over stays.
ManifestEntryResponse _payingForThoseThere(
  ManifestEntryResponse p, {
  required Map<String, int> there,
  required Map<String, int> group,
}) {
  final amount = toPesewas(p.cashAmount ?? '');
  final of = group[p.bookingId] ?? 0;
  final came = there[p.bookingId] ?? 0;
  if (amount == null || of == came || p.cashStatus == CashStatus.received) {
    return p;
  }
  return p.copyWith(cashAmount: fromPesewas((amount * came / of).round()));
}

/// [passengers] of [tripId] with the driver's cash answers, sent or not: the
/// last one for a booking stands.
List<ManifestEntryResponse> withCashAnswers(
  List<ManifestEntryResponse> passengers,
  String tripId,
  List<TripAction> done,
) {
  final answers = {
    for (final action in done)
      if (action.tripId == tripId && action.kind.isCash)
        action.bookingId: action.kind == TripActionKind.cashReceived
            ? CashStatus.received
            : CashStatus.notReceived,
  };
  return answers.isEmpty
      ? passengers
      : [
          for (final p in passengers)
            p.cashAmount != null && answers.containsKey(p.bookingId)
                ? p.copyWith(cashStatus: answers[p.bookingId])
                : p,
        ];
}
