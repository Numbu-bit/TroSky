import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/application/home_providers.dart';
import '../../home/data/location_service.dart';
import '../../trips/application/ticket_providers.dart';
import '../../trips/application/trips_providers.dart';
import '../application/boarding_providers.dart';

/// Boarding by scanning the driver's QR (decision 34; derived from the
/// driver's D6 boarding screen). The passenger points the camera at the
/// code on the driver's phone; the app sends it with where the phone is,
/// and the server checks the code, the trip, the paid booking and that
/// the phone is at the vehicle.
class BoardScanScreen extends ConsumerStatefulWidget {
  const BoardScanScreen({super.key, required this.booking});

  final BookingResponse booking;

  @override
  ConsumerState<BoardScanScreen> createState() => _BoardScanScreenState();
}

enum _Phase {
  scanning,
  boarding,
  boarded,
  failed,
  cameraRefused,
  cameraUnavailable,
}

class _BoardScanScreenState extends ConsumerState<BoardScanScreen> {
  _Phase _phase = _Phase.scanning;
  String? _problem;
  late final AppLifecycleListener _lifecycle;

  /// Sent to the phone's settings: check the camera again on return.
  bool _inSettings = false;

  void _emit(String name, [Map<String, Object?>? params]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, params));

  @override
  void initState() {
    super.initState();
    _emit('board_scan_opened');
    // Back from the phone's settings: try the camera again.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_inSettings) return;
        _inSettings = false;
        if (mounted &&
            (_phase == _Phase.cameraRefused ||
                _phase == _Phase.cameraUnavailable)) {
          setState(() => _phase = _Phase.scanning);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _fail(String message, String reason) {
    _emit('board_failed', {'reason': reason});
    unawaited(HapticFeedback.heavyImpact());
    setState(() {
      _phase = _Phase.failed;
      _problem = message;
    });
  }

  void _onCameraProblem(BoardingCameraProblem problem) {
    if (!mounted || _phase != _Phase.scanning) return;
    _emit('board_failed', {
      'reason': problem == BoardingCameraProblem.refused
          ? 'camera_refused'
          : 'camera_unavailable',
    });
    setState(
      () => _phase = problem == BoardingCameraProblem.refused
          ? _Phase.cameraRefused
          : _Phase.cameraUnavailable,
    );
  }

  Future<void> _onCode(String code) async {
    if (_phase != _Phase.scanning) return;
    final l10n = AppLocalizations.of(context);
    final trip = boardingCodeTripId(
      code,
      acceptMock: ref.read(envProvider).apiMode == ApiMode.mock,
    );
    if (trip == null) {
      return _fail(l10n.boardNotACode, 'not_a_code');
    }
    if (trip != widget.booking.tripId.toLowerCase()) {
      return _fail(l10n.boardWrongTrip, 'wrong_trip');
    }
    setState(() => _phase = _Phase.boarding);
    // Kept past this screen: if the passenger leaves while the request
    // is out and the server boards them, the booking still refreshes.
    final container = ProviderScope.containerOf(context, listen: false);
    final bookingId = widget.booking.id;

    final location = container.read(locationServiceProvider);
    var permission = await location.checkPermission();
    if (permission == LocationPermissionStatus.denied) {
      permission = await location.requestPermission();
    }
    if (!mounted) return;
    if (permission != LocationPermissionStatus.granted) {
      return _fail(l10n.boardLocationNeeded, 'location_refused');
    }
    final position =
        await location.currentPosition() ?? await location.lastKnownPosition();
    if (!mounted) return;
    if (position == null) {
      return _fail(l10n.boardNoPosition, 'no_position');
    }

    final repository = container.read(ticketRepositoryProvider);
    var result = await repository.board(
      bookingId,
      BoardWithCodeRequest(
        boardingCode: code.trim(),
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
    // The answer was lost, or it says "already used": the board may have
    // gone through (this endpoint has no idempotency key). The tickets
    // say for sure.
    if (result case Err(:final failure)
        when failure is NetworkFailure ||
            failure is TimeoutFailure ||
            failure.code == 'INVALID_STATE_TRANSITION') {
      final tickets = await repository.listForBooking(bookingId);
      if (tickets case Ok(:final value)
          when value.isNotEmpty &&
              value.every((t) => t.status == TicketStatus.validated)) {
        result = Ok(value);
      }
    }
    switch (result) {
      case Ok():
        _refresh(container, bookingId);
        unawaited(_saveTickets(container, repository, bookingId));
        if (!mounted) return;
        _emit('board_succeeded');
        unawaited(HapticFeedback.mediumImpact());
        setState(() => _phase = _Phase.boarded);
      case Err(:final failure):
        if (!mounted) return;
        _fail(_message(l10n, failure), failure.code);
    }
  }

  static void _refresh(ProviderContainer container, String bookingId) =>
      container
        ..invalidate(tripsControllerProvider)
        ..invalidate(bookingSummaryProvider)
        ..invalidate(bookingDetailsProvider(bookingId));

  /// The offline ticket cache, from the whole list: the board answer holds
  /// only the tickets it just used. A failure here never holds up the
  /// passenger, who is already on board; the cache refreshes on its own.
  static Future<void> _saveTickets(
    ProviderContainer container,
    TicketRepository repository,
    String bookingId,
  ) async {
    try {
      final all = await repository.listForBooking(bookingId);
      if (all case Ok(:final value)) {
        await container.read(ticketCacheProvider).write(bookingId, value);
      }
    } on Object {
      // The cache is a convenience; the server has the truth.
    } finally {
      container.invalidate(bookingTicketsProvider(bookingId));
    }
  }

  String _message(AppLocalizations l10n, AppFailure failure) =>
      switch (failure.code) {
        'BOARDING_CODE_INVALID' => l10n.boardCodeInvalid,
        'WRONG_VEHICLE' => l10n.boardWrongTrip,
        'TOO_FAR_FROM_VEHICLE' => l10n.boardTooFar,
        'INVALID_STATE_TRANSITION' => l10n.boardNotNow,
        _ => failureMessage(context, failure),
      };

  void _again() {
    _emit('board_scan_again');
    setState(() {
      _phase = _Phase.scanning;
      _problem = null;
    });
  }

  void _openSettings() {
    _emit('board_open_settings');
    _inSettings = true;
    ref.read(locationServiceProvider).openAppSettings();
  }

  void _done() {
    _emit('board_done');
    context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = widget.booking.trip;
    final scanner = ref.watch(boardingScannerProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.scannerBackground,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s4,
                  TroskySpacing.s4,
                  TroskySpacing.s20,
                  TroskySpacing.s14,
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                      onPressed: () => context.pop(_phase == _Phase.boarded),
                      icon: TroskyIcons.back(color: TroskyColors.white),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              l10n.boardTitle,
                              style: TroskyTypography.heading18ExtraBold
                                  .copyWith(color: TroskyColors.white),
                            ),
                          ),
                          if (trip != null)
                            Text(
                              '${trip.originStopName} → '
                              '${trip.destinationStopName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TroskyTypography.body12Regular.copyWith(
                                color: TroskyColors.whiteA50,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TroskySpacing.s20,
                  ),
                  children: [
                    AspectRatio(
                      aspectRatio: 1,
                      child: Container(
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: TroskyColors.midnightA82,
                          borderRadius: BorderRadius.circular(TroskyRadii.r22),
                          border: Border.all(
                            color: TroskyColors.greenA30,
                            width: TroskyBorders.w2,
                          ),
                        ),
                        child: switch (_phase) {
                          _Phase.scanning => Semantics(
                            label: l10n.boardCameraSemantics,
                            child: scanner(
                              onCode: _onCode,
                              onCameraProblem: _onCameraProblem,
                            ),
                          ),
                          _Phase.boarding => Center(
                            child: Semantics(
                              label: l10n.boardBoarding,
                              child: const CircularProgressIndicator(
                                color: TroskyColors.green,
                              ),
                            ),
                          ),
                          _Phase.boarded => Center(
                            child: TroskyIcons.checkCircle(
                              color: TroskyColors.green,
                            ),
                          ),
                          _ => Center(
                            child: TroskyIcons.scan(
                              color: TroskyColors.whiteA50,
                              size: 36,
                            ),
                          ),
                        },
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s16),
                    _Status(phase: _phase, problem: _problem),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s20,
                  TroskySpacing.s10,
                  TroskySpacing.s20,
                  TroskySpacing.s12,
                ),
                child: switch (_phase) {
                  _Phase.boarded => TroskyButton(
                    label: l10n.boardDone,
                    variant: TroskyButtonVariant.primary,
                    onPressed: _done,
                  ),
                  _Phase.failed || _Phase.cameraUnavailable => TroskyButton(
                    label: l10n.boardScanAgain,
                    variant: TroskyButtonVariant.primary,
                    onPressed: _again,
                  ),
                  _Phase.cameraRefused => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TroskyButton(
                        label: l10n.boardOpenSettings,
                        variant: TroskyButtonVariant.primary,
                        onPressed: _openSettings,
                      ),
                      const SizedBox(height: TroskySpacing.s10),
                      TroskyButton(
                        label: l10n.boardScanAgain,
                        variant: TroskyButtonVariant.outline,
                        onPressed: _again,
                      ),
                    ],
                  ),
                  _ => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What is happening, under the camera.
class _Status extends StatelessWidget {
  const _Status({required this.phase, required this.problem});

  final _Phase phase;
  final String? problem;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, body) = switch (phase) {
      _Phase.scanning => (l10n.boardPointCamera, l10n.boardPointCameraHint),
      _Phase.boarding => (l10n.boardBoarding, l10n.boardBoardingHint),
      _Phase.boarded => (l10n.boardBoarded, l10n.boardBoardedHint),
      _Phase.failed => (l10n.boardFailedTitle, problem ?? l10n.errorGeneric),
      _Phase.cameraRefused => (l10n.boardCameraRefused, l10n.boardCameraHint),
      _Phase.cameraUnavailable => (
        l10n.boardCameraUnavailable,
        l10n.boardCameraUnavailableHint,
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TroskyTypography.heading16ExtraBold.copyWith(
              color:
                  phase == _Phase.failed ||
                      phase == _Phase.cameraRefused ||
                      phase == _Phase.cameraUnavailable
                  ? TroskyColors.amber
                  : phase == _Phase.boarded
                  ? TroskyColors.textGreen
                  : TroskyColors.white,
            ),
          ),
          const SizedBox(height: TroskySpacing.s6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.whiteA85,
            ),
          ),
        ],
      ),
    );
  }
}
