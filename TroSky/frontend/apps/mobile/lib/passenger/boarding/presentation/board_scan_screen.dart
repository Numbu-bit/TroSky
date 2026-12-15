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

enum _Phase { scanning, boarding, boarded, failed, cameraRefused }

class _BoardScanScreenState extends ConsumerState<BoardScanScreen> {
  _Phase _phase = _Phase.scanning;
  String? _problem;

  void _emit(String name, [Map<String, Object?>? params]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, params));

  @override
  void initState() {
    super.initState();
    _emit('board_scan_opened');
  }

  void _fail(String message, String reason) {
    _emit('board_failed', {'reason': reason});
    setState(() {
      _phase = _Phase.failed;
      _problem = message;
    });
  }

  Future<void> _onCode(String code) async {
    if (_phase != _Phase.scanning) return;
    final l10n = AppLocalizations.of(context);
    final trip = boardingCodeTripId(code);
    if (trip == null) {
      return _fail(l10n.boardNotACode, 'not_a_code');
    }
    if (trip != widget.booking.tripId.toLowerCase()) {
      return _fail(l10n.boardWrongTrip, 'wrong_trip');
    }
    setState(() => _phase = _Phase.boarding);

    final location = ref.read(locationServiceProvider);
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

    final result = await ref
        .read(ticketRepositoryProvider)
        .board(
          widget.booking.id,
          BoardWithCodeRequest(
            boardingCode: code.trim(),
            latitude: position.latitude,
            longitude: position.longitude,
          ),
        );
    if (!mounted) return;
    switch (result) {
      case Ok():
        _emit('board_succeeded');
        refreshBookings(ref, widget.booking.id);
        ref.invalidate(bookingTicketsProvider(widget.booking.id));
        setState(() => _phase = _Phase.boarded);
      case Err(:final failure):
        _fail(_message(l10n, failure), failure.code);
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

  void _again() => setState(() {
    _phase = _Phase.scanning;
    _problem = null;
  });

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
                              style: TroskyTypography.body11Regular.copyWith(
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
                              onCameraRefused: () =>
                                  setState(() => _phase = _Phase.cameraRefused),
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
                              size: 96,
                            ),
                          ),
                          _ => Center(
                            child: TroskyIcons.scan(
                              color: TroskyColors.whiteA50,
                              size: 72,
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
                    onPressed: () => context.pop(true),
                  ),
                  _Phase.failed => TroskyButton(
                    label: l10n.boardScanAgain,
                    variant: TroskyButtonVariant.primary,
                    onPressed: _again,
                  ),
                  _Phase.cameraRefused => TroskyButton(
                    label: l10n.boardOpenSettings,
                    variant: TroskyButtonVariant.primary,
                    onPressed: () =>
                        ref.read(locationServiceProvider).openAppSettings(),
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
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: TroskyTypography.heading16ExtraBold.copyWith(
              color: phase == _Phase.failed
                  ? TroskyColors.amber
                  : phase == _Phase.boarded
                  ? TroskyColors.green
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
