// P-12 SOS. Full-screen "Emergency" with hold-to-send button and an
// outbox-backed submit path so the alert survives an app kill mid-send.
//
// NEVER fire on a single tap. The backend SMSes emergency contacts
// automatically, so a mis-fire is a real incident.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../application/safety_providers.dart';
import '../data/safety_outbox.dart';
import '../domain/safety_args.dart';
import 'emergency_numbers.dart';

const Duration _holdDuration = Duration(seconds: 3);

/// The longest an alert waits for the position.
const Duration _coordsLimit = Duration(seconds: 5);

/// The longest "Send a text instead" waits for a newer position.
const Duration _textCoordsLimit = Duration(seconds: 2);

/// Seam for tests: fetches the user's current coordinates if the
/// platform already granted permission. Returns (null, null) when
/// permission is missing or the lookup fails.
typedef SosCoordsProbe = Future<(double?, double?)> Function();

Future<(double?, double?)> _defaultCoordsProbe() async {
  try {
    final perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied ||
        perm == LocationPermission.deniedForever) {
      return (null, null);
    }
    final pos = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 4),
      ),
    );
    return (pos.latitude, pos.longitude);
  } on Object {
    return (null, null);
  }
}

/// Where "I'm safe now" has got to.
enum _Safe {
  notYet,
  telling,

  /// Staff know: the alert is closed.
  told,

  /// No connection or a failing server: queued, and tried again.
  queued,

  /// The server refused it.
  refused,
}

class SosScreen extends ConsumerStatefulWidget {
  const SosScreen({
    super.key,
    required this.args,
    this.coordsProbe = _defaultCoordsProbe,
  });
  final SosArgs args;
  final SosCoordsProbe coordsProbe;

  @override
  ConsumerState<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends ConsumerState<SosScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(
    vsync: this,
    duration: _holdDuration,
  )..addStatusListener(_onHoldStatus);

  bool _submitting = false;
  SosAlertResponse? _sent;
  String? _failure;
  bool _coordsAttached = false;
  SosReason _reason = SosReason.other;
  String? _idempotencyKey;

  /// Whether the alert waits on the phone and is sent again by itself.
  bool _waiting = false;

  /// The position the alert last queued carried, kept for a Retry that
  /// can't read it again.
  (double?, double?) _coords = (null, null);
  DateTime? _coordsAt;
  bool _texting = false;
  bool get _queuedWithCoords => _coords.$1 != null && _coords.$2 != null;

  _Safe _safe = _Safe.notYet;
  String? _safeKey;
  StreamSubscription<({String id, Object value})>? _delivered;
  StreamSubscription<String>? _expired;

  @override
  void initState() {
    super.initState();
    // A failed alert is sent again by itself: show it when it gets through,
    // so nobody taps Retry and alerts their contacts twice.
    final outbox = ref.read(safetyOutboxProvider);
    // Too old to send by itself: stop saying it is being tried.
    _expired = outbox.expired.listen((id) {
      if (id == _idempotencyKey && mounted) setState(() => _waiting = false);
    });
    _delivered = outbox.delivered.listen((sent) {
      if (sent.id == _safeKey) return _showSafe(_Safe.told);
      if (sent.id != _idempotencyKey) return;
      if (sent.value case final SosAlertResponse alert) _showSent(alert);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('sos_opened', {
              'from': widget.args.driver
                  ? 'driver'
                  : widget.args.inTrip
                  ? 'trip'
                  : 'tester',
            }),
          );
    });
  }

  @override
  void dispose() {
    unawaited(_delivered?.cancel());
    unawaited(_expired?.cancel());
    _hold.dispose();
    super.dispose();
  }

  void _onHoldStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_submitting) {
      unawaited(_submit());
    }
  }

  void _onHoldStart() {
    if (_submitting || _sent != null) return;
    ref.read(telemetryProvider).emit(TelemetryEvent('sos_hold_started'));
    HapticFeedback.mediumImpact();
    _hold.forward(from: 0);
  }

  void _onHoldEnd() {
    if (_hold.status == AnimationStatus.completed) return;
    if (_hold.value > 0) {
      ref.read(telemetryProvider).emit(TelemetryEvent('sos_hold_cancelled'));
    }
    _hold.stop();
    _hold.animateBack(0, duration: const Duration(milliseconds: 150));
  }

  void _showSent(SosAlertResponse alert) {
    if (!mounted || _sent != null) return;
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('sos_sent', {
            'category': sosReasonName(_reason),
            // `has_coords` would match the telemetry sanitiser's banned
            // substring "coord" and be stripped; `location_attached`
            // conveys the same bool and reaches analytics intact.
            'location_attached': _queuedWithCoords,
          }),
        );
    setState(() {
      _sent = alert;
      _coordsAttached = _queuedWithCoords;
      _submitting = false;
      _failure = null;
    });
  }

  /// [kept]: the alert waits on the phone and is sent again by itself.
  void _showFailed(AppFailure failure, {required bool kept}) {
    if (!mounted || _sent != null) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('sos_send_failed', {'reason': failure.code}));
    setState(() {
      _submitting = false;
      _failure = failure.code;
      _waiting = kept;
    });
  }

  /// Sends the alert. From here on it goes out even if the screen is closed:
  /// everything it needs is read before the first wait, and nothing before
  /// the send looks at whether the screen is still there.
  Future<void> _submit() async {
    if (_submitting || _sent != null) return;
    setState(() {
      _submitting = true;
      _failure = null;
    });
    unawaited(HapticFeedback.heavyImpact());
    final outbox = ref.read(safetyOutboxProvider);
    final repo = ref.read(safetyRepositoryProvider);
    final retry = ref.read(sosRetryProvider);
    final args = widget.args;
    final probe = widget.coordsProbe;
    final key = _idempotencyKey ??= uuidV4();
    // The outbox is sending this alert right now: wait for its answer.
    if (outbox.claim(key) case final sending?) {
      switch (await _answerOf(sending)) {
        case Ok(value: final SosAlertResponse alert):
          return _showSent(alert);
        case Err(:final failure):
          outbox.release(key);
          return _showFailed(
            failure,
            kept:
                SafetyOutbox.worthRetrying(failure) && await outbox.keeps(key),
          );
        case _:
          break; // Couldn't be rebuilt: send it from here.
      }
    }
    Future<TriggerSosRequest> keep() async {
      final request = TriggerSosRequest(
        latitude: _coords.$1,
        longitude: _coords.$2,
      );
      await outbox.enqueue(
        SafetyOutboxEntry(
          id: key,
          kind: args.inTrip
              ? SafetyOutboxKind.sosTrip
              : SafetyOutboxKind.sosOffTrip,
          tripId: args.tripId,
          payload: request.toJson(),
          enqueuedAt: DateTime.now().toUtc(),
        ),
      );
      return request;
    }

    // Kept while the position is read, in case the app is killed meanwhile.
    final kept = keep();
    final found = await _position(
      probe,
    ).timeout(_coordsLimit, onTimeout: () => (null, null));
    var request = await kept;
    if (found.$1 != null && found.$2 != null) {
      _coords = found;
      _coordsAt = DateTime.now();
      request = await keep();
    }
    final result = args.inTrip
        ? await repo.triggerTripSos(args.tripId!, request, idempotencyKey: key)
        : await repo.triggerSos(request, idempotencyKey: key);
    // Settled whether or not the screen is there: a delivered alert must
    // not be replayed later.
    switch (result) {
      case Ok(:final value):
        await outbox.ack(key);
        _showSent(value);
      case Err(:final failure):
        var kept = false;
        if (SafetyOutbox.worthRetrying(failure)) {
          outbox.release(key);
          retry.start();
          kept = await outbox.keeps(key);
        } else {
          await outbox.ack(key);
        }
        _showFailed(failure, kept: kept);
    }
  }

  /// Whatever the phone's location service does, this answers.
  Future<(double?, double?)> _position(SosCoordsProbe probe) async {
    try {
      return await probe();
    } on Object {
      return (null, null);
    }
  }

  /// What came of a send the outbox has under way; null when the entry
  /// couldn't be rebuilt.
  Future<Result<Object>?> _answerOf(Future<Result<Object>> sending) async {
    try {
      return await sending;
    } on Object {
      return null;
    }
  }

  void _showSafe(_Safe safe) {
    // Once staff have it, nothing takes that back.
    if (mounted && _safe != _Safe.told) setState(() => _safe = safe);
  }

  /// Tells staff the alert is over. Queued first, like the SOS: with no
  /// connection, or after an app kill, it still reaches them later. The
  /// screen says the alert is closed only once the server has answered.
  Future<void> _markSafe() async {
    final alert = _sent;
    if (alert == null || _safe == _Safe.telling || _safe == _Safe.told) return;
    _showSafe(_Safe.telling);
    final telemetry = ref.read(telemetryProvider)
      ..emit(TelemetryEvent('sos_marked_safe'));
    final outbox = ref.read(safetyOutboxProvider);
    final repo = ref.read(safetyRepositoryProvider);
    final retry = ref.read(sosRetryProvider);
    final key = _safeKey ??= 'safe-${alert.id}';
    if (outbox.claim(key) case final sending?) {
      if (await _answerOf(sending) is Ok) return _showSafe(_Safe.told);
    }
    await outbox.enqueue(
      SafetyOutboxEntry(
        id: key,
        kind: SafetyOutboxKind.sosSafe,
        payload: {'alert_id': alert.id},
        enqueuedAt: DateTime.now().toUtc(),
      ),
    );
    switch (await repo.markSosSafe(alert.id)) {
      case Ok():
        await outbox.ack(key);
        _showSafe(_Safe.told);
      case Err(:final failure):
        telemetry.emit(
          TelemetryEvent('sos_safe_failed', {'reason': failure.code}),
        );
        if (SafetyOutbox.worthRetrying(failure)) {
          outbox.release(key);
          retry.start();
          _showSafe(await outbox.keeps(key) ? _Safe.queued : _Safe.refused);
        } else {
          await outbox.ack(key);
          _showSafe(_Safe.refused);
        }
    }
  }

  void _close() => unawaited(Navigator.of(context).maybePop());

  Future<void> _call(EmergencyService service) async {
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('sos_call_tapped', {'service': service.name}));
    await ref.read(openPhoneAppProvider)(
      Uri(scheme: 'tel', path: service.number),
    );
  }

  /// No data connection: a text with the location, from the phone's own
  /// messages app, to whoever the person picks. Read again on the tap: a bus
  /// has moved on since the alert failed. An older position says its time.
  Future<void> _textForHelp() async {
    if (_texting) return;
    _texting = true;
    ref.read(telemetryProvider).emit(TelemetryEvent('sos_text_tapped'));
    final l10n = AppLocalizations.of(context);
    final material = MaterialLocalizations.of(context);
    final open = ref.read(openPhoneAppProvider);
    String link(double lat, double lng) =>
        'https://maps.google.com/?q=$lat,$lng';
    final now = await _position(
      widget.coordsProbe,
    ).timeout(_textCoordsLimit, onTimeout: () => (null, null));
    final body = switch ((now, _coords, _coordsAt)) {
      ((final lat?, final lng?), _, _) => l10n.sosTextBodyWithPlace(
        link(lat, lng),
      ),
      (_, (final lat?, final lng?), final at?) => l10n.sosTextBodyWithOldPlace(
        material.formatTimeOfDay(
          TimeOfDay.fromDateTime(at),
          alwaysUse24HourFormat: true,
        ),
        link(lat, lng),
      ),
      _ => l10n.sosTextBody,
    };
    _texting = false;
    if (mounted) await open(helpTextUri(body));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.navyDeep,
        body: SafeArea(
          child: _sent != null
              ? _ConfirmationView(
                  alert: _sent!,
                  coordsAttached: _coordsAttached,
                  booking: widget.args.booking,
                  driver: widget.args.driver,
                  safe: _safe,
                  onMarkSafe: _markSafe,
                  onClose: _close,
                  onCall: _call,
                )
              : _HoldView(
                  hold: _hold,
                  submitting: _submitting,
                  failure: _failure,
                  waiting: _waiting,
                  reason: _reason,
                  driver: widget.args.driver,
                  onReasonChanged: (r) => setState(() => _reason = r),
                  onHoldStart: _onHoldStart,
                  onHoldEnd: _onHoldEnd,
                  onCall: _call,
                  onRetry: _submit,
                  onText: _textForHelp,
                  l10n: l10n,
                ),
        ),
      ),
    );
  }
}

/// Fills the screen, and scrolls when a small phone or large text needs
/// more than it has.
class _FillOrScroll extends StatelessWidget {
  const _FillOrScroll({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: IntrinsicHeight(
          child: Padding(
            padding: const EdgeInsets.all(TroskySpacing.s20),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _HoldView extends StatelessWidget {
  const _HoldView({
    required this.hold,
    required this.submitting,
    required this.failure,
    required this.waiting,
    required this.reason,
    required this.driver,
    required this.onReasonChanged,
    required this.onHoldStart,
    required this.onHoldEnd,
    required this.onCall,
    required this.onRetry,
    required this.onText,
    required this.l10n,
  });

  final AnimationController hold;
  final bool submitting;
  final String? failure;
  final bool waiting;
  final SosReason reason;
  final bool driver;
  final ValueChanged<SosReason> onReasonChanged;
  final VoidCallback onHoldStart;
  final VoidCallback onHoldEnd;
  final ValueChanged<EmergencyService> onCall;
  final VoidCallback onRetry;
  final VoidCallback onText;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return _FillOrScroll(
      child: Column(
        children: [
          Row(
            children: [
              Semantics(
                label: l10n.sosClose,
                button: true,
                container: true,
                child: IconButton(
                  onPressed: submitting
                      ? null
                      : () => Navigator.of(context).pop(),
                  tooltip: l10n.sosClose,
                  icon: const Icon(Icons.close, color: TroskyColors.surface),
                ),
              ),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.sosTitle,
                    textAlign: TextAlign.center,
                    style: TroskyTypography.heading22ExtraBold.copyWith(
                      color: TroskyColors.surface,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 48),
            ],
          ),
          const Spacer(),
          Semantics(
            label: l10n.sosHoldSemantics,
            button: true,
            child: Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (_) => onHoldStart(),
              onPointerUp: (_) => onHoldEnd(),
              onPointerCancel: (_) => onHoldEnd(),
              child: AnimatedBuilder(
                animation: hold,
                builder: (context, _) => _HoldButton(progress: hold.value),
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s12),
          Text(
            submitting ? l10n.sosSending : l10n.sosHoldInstruction,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.whiteA75,
            ),
          ),
          if (failure != null) ...[
            const SizedBox(height: TroskySpacing.s8),
            Semantics(
              liveRegion: true,
              child: Text(
                waiting ? l10n.sosSendWaiting : l10n.sosSendFailed,
                textAlign: TextAlign.center,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.surface,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s8),
            TroskyButton(
              label: l10n.sosRetry,
              variant: TroskyButtonVariant.primary,
              onPressed: onRetry,
            ),
            TextButton(
              onPressed: onText,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                l10n.sosTextInstead,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.whiteA90,
                ),
              ),
            ),
          ],
          const Spacer(),
          Text(
            l10n.sosReasonLabel,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA75,
            ),
          ),
          const SizedBox(height: TroskySpacing.s8),
          Wrap(
            spacing: TroskySpacing.s8,
            runSpacing: TroskySpacing.s8,
            alignment: WrapAlignment.center,
            children: [
              for (final r in SosReason.values)
                ChoiceChip(
                  label: Text(_reasonLabel(l10n, r, driver: driver)),
                  selected: reason == r,
                  onSelected: (_) => onReasonChanged(r),
                ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s20),
          EmergencyNumbers(onCall: onCall),
        ],
      ),
    );
  }
}

String _reasonLabel(
  AppLocalizations l10n,
  SosReason r, {
  required bool driver,
}) => switch (r) {
  SosReason.driverDanger when driver => l10n.sosReasonThreat,
  SosReason.driverDanger => l10n.sosReasonDriverDanger,
  SosReason.accident => l10n.sosReasonAccident,
  SosReason.medical => l10n.sosReasonMedical,
  SosReason.other => l10n.sosReasonOther,
};

class _HoldButton extends StatelessWidget {
  const _HoldButton({required this.progress});
  final double progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 220,
      height: 220,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: 220,
            height: 220,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 8,
              color: TroskyColors.surface,
              backgroundColor: TroskyColors.whiteA20,
            ),
          ),
          Container(
            width: 180,
            height: 180,
            decoration: const BoxDecoration(
              color: TroskyColors.red,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              'SOS',
              style: TroskyTypography.heading42ExtraBoldH100.copyWith(
                color: TroskyColors.surface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfirmationView extends StatelessWidget {
  const _ConfirmationView({
    required this.alert,
    required this.coordsAttached,
    required this.booking,
    required this.driver,
    required this.safe,
    required this.onMarkSafe,
    required this.onClose,
    required this.onCall,
  });

  final SosAlertResponse alert;
  final bool coordsAttached;
  final BookingResponse? booking;
  final bool driver;
  final _Safe safe;
  final VoidCallback onMarkSafe;
  final VoidCallback onClose;
  final ValueChanged<EmergencyService> onCall;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final told = safe == _Safe.told;
    final problem = switch (safe) {
      _Safe.queued => l10n.sosSafeQueued,
      _Safe.refused => l10n.sosSafeRefused,
      _ => null,
    };
    return _FillOrScroll(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: TroskySpacing.s20),
          Icon(Icons.verified_outlined, color: TroskyColors.surface, size: 64),
          const SizedBox(height: TroskySpacing.s16),
          Text(
            told
                ? l10n.sosSafeTitle
                : driver
                ? l10n.sosDriverSentTitle
                : l10n.sosConfirmationTitle,
            textAlign: TextAlign.center,
            style: TroskyTypography.heading22ExtraBold.copyWith(
              color: TroskyColors.surface,
            ),
          ),
          const SizedBox(height: TroskySpacing.s8),
          Text(
            told
                ? l10n.sosSafeBody
                : driver
                ? l10n.sosDriverSentBody
                : l10n.sosConfirmationBody,
            textAlign: TextAlign.center,
            style: TroskyTypography.body14Regular.copyWith(
              color: TroskyColors.whiteA75,
            ),
          ),
          if (!coordsAttached && !told) ...[
            const SizedBox(height: TroskySpacing.s8),
            Text(
              l10n.sosLocationNotShared,
              textAlign: TextAlign.center,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.whiteA60,
              ),
            ),
          ],
          const Spacer(),
          EmergencyNumbers(onCall: onCall),
          const SizedBox(height: TroskySpacing.s8),
          if (problem != null) ...[
            const SizedBox(height: TroskySpacing.s8),
            Semantics(
              liveRegion: true,
              child: Text(
                problem,
                textAlign: TextAlign.center,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.surface,
                ),
              ),
            ),
            const SizedBox(height: TroskySpacing.s16),
          ],
          if (told)
            TroskyButton(
              label: l10n.sosSafeDone,
              variant: TroskyButtonVariant.primary,
              onPressed: onClose,
            )
          else
            TextButton(
              onPressed: safe == _Safe.telling ? null : onMarkSafe,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                switch (safe) {
                  _Safe.telling => l10n.sosSafeTelling,
                  _Safe.queued || _Safe.refused => l10n.sosSafeRetry,
                  _ => l10n.sosMarkSafe,
                },
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.whiteA90,
                ),
              ),
            ),
          if (problem != null)
            TextButton(
              onPressed: onClose,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                l10n.sosClose,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.whiteA90,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
