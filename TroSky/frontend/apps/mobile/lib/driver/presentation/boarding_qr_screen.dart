import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/keep_awake.dart';
import '../../app/secure_window.dart';
import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../application/driver_providers.dart';
import '../application/trip_actions.dart';
import 'widgets/driver_widgets.dart';

/// The driver's boarding QR (D6): passengers scan it with their own phone
/// to board, so the driver doesn't scan anyone. The code changes about
/// every 30 seconds and only boards a paid passenger of this trip, near
/// the vehicle; screenshots are blocked so it can't be sent away.
///
/// Below it: who has boarded, and Start trip. "Type a ticket" is the
/// fallback for a passenger whose phone can't scan.
class BoardingQrScreen extends ConsumerStatefulWidget {
  const BoardingQrScreen({super.key, required this.tripId});

  final String tripId;

  /// How often the boarded list is fetched again while the code shows.
  static const Duration manifestEvery = Duration(seconds: 10);

  @override
  ConsumerState<BoardingQrScreen> createState() => _BoardingQrScreenState();
}

class _BoardingQrScreenState extends ConsumerState<BoardingQrScreen> {
  Timer? _poll;
  bool _starting = false;
  ValueListenable<TickerModeData>? _onScreen;

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_qr_opened'));
    _poll = Timer.periodic(
      BoardingQrScreen.manifestEvery,
      (_) => _refreshManifest(),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // False while another screen covers this one.
    _onScreen = TickerMode.getValuesNotifier(context);
  }

  /// Fetches the boarded list again, but only while the code is on screen
  /// and the app is in front: a locked phone doesn't keep asking the server.
  void _refreshManifest() {
    if (!mounted || !(_onScreen?.value.enabled ?? true)) return;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    ref.invalidate(driverManifestProvider(widget.tripId));
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    final outcome = await ref
        .read(tripActionsProvider.notifier)
        .submit(TripActionKind.start, widget.tripId);
    if (!mounted) return;
    setState(() => _starting = false);
    switch (outcome) {
      // Without a connection the trip starts on the phone and Home says it
      // still has to be sent (decision 65).
      case TripActionSent() || TripActionWaiting():
        ref.read(telemetryProvider).emit(TelemetryEvent('driver_trip_started'));
        context.pop();
      case TripActionRefused(:final failure):
        _say(driverFailureMessage(context, failure));
    }
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _typeTicket() async {
    final l10n = AppLocalizations.of(context);
    final reference = await showDialog<String>(
      context: context,
      builder: (context) => const _TypeTicketDialog(),
    );
    if (reference == null || !mounted) return;
    final result = await ref
        .read(driverTripRepositoryProvider)
        .validateTicket(widget.tripId, ValidateTicketRequest.typed(reference));
    if (!mounted) return;
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_ticket_typed', {
            'ok': result.failureOrNull == null,
          }),
        );
    switch (result) {
      case Ok():
        ref.invalidate(driverManifestProvider(widget.tripId));
        unawaited(HapticFeedback.mediumImpact());
        _say(l10n.driverTicketBoarded);
      case Err(:final failure):
        unawaited(HapticFeedback.heavyImpact());
        _say(
          failure.code == 'TICKET_VALIDATION_FAILED'
              ? l10n.driverTicketNotValid
              : driverFailureMessage(context, failure),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final code = ref.watch(boardingCodeProvider(widget.tripId));
    final manifestResult = ref.watch(driverManifestProvider(widget.tripId));
    final manifest = manifestResult.value?.valueOrNull;
    final trip = withDriverActions(
      ref.watch(driverTodayTripsProvider).value?.valueOrNull?.items ?? const [],
      ref.watch(tripActionsProvider).done,
    ).where((t) => t.tripId == widget.tripId).firstOrNull;
    final boarded = manifest == null
        ? trip?.boardedCount
        : manifest.where((p) => p.boarded).length;
    final capacity = trip?.seatsTotal;
    final booked = manifest?.length ?? trip?.seatsBooked;

    return TroskyKeepAwake(
      child: TroskySecureScreen(
        child: AnnotatedRegion<SystemUiOverlayStyle>(
          value: TroskySystemUi.lightIcons,
          child: Scaffold(
            backgroundColor: TroskyColors.scannerBackground,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(trip: trip, boarded: boarded, capacity: capacity),
                  const DriverOfflineBanner(),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: TroskySpacing.s20,
                      ),
                      children: [
                        _CodePanel(
                          code: code,
                          onRetry: () => ref
                              .read(
                                boardingCodeProvider(widget.tripId).notifier,
                              )
                              .refresh(),
                        ),
                        const SizedBox(height: TroskySpacing.s12),
                        _Counts(
                          boarded: boarded,
                          waiting: booked == null || boarded == null
                              ? null
                              : booked - boarded,
                          capacity: capacity,
                        ),
                        const SizedBox(height: TroskySpacing.s12),
                        _RecentlyBoarded(
                          manifest: manifest,
                          failure: manifestResult.value?.failureOrNull,
                          onRetry: () => ref.invalidate(
                            driverManifestProvider(widget.tripId),
                          ),
                        ),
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
                    child: Row(
                      children: [
                        Expanded(
                          child: _BottomButton(
                            label: l10n.driverTypeTicket,
                            onPressed: _typeTicket,
                          ),
                        ),
                        if (trip == null ||
                            trip.status == TripStatus.scheduled ||
                            trip.status == TripStatus.boarding) ...[
                          const SizedBox(width: TroskySpacing.s10),
                          Expanded(
                            flex: 2,
                            child: _BottomButton(
                              label: l10n.driverStartTripBoarded(boarded ?? 0),
                              primary: true,
                              busy: _starting,
                              onPressed: _start,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.trip,
    required this.boarded,
    required this.capacity,
  });

  final DriverTripSummary? trip;
  final int? boarded;
  final int? capacity;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final trip = this.trip;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s4,
        TroskySpacing.s4,
        TroskySpacing.s20,
        TroskySpacing.s14,
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => context.pop(),
            icon: TroskyIcons.back(color: TroskyColors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    l10n.driverYourBoardingQr,
                    style: TroskyTypography.heading18ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                if (trip != null)
                  Text(
                    '${l10n.driverRouteArrow(trip.originStopName, trip.destinationStopName)}'
                    ' · ${clockTime(context, trip.scheduledDepartureAt)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TroskyTypography.body12Regular.copyWith(
                      color: TroskyColors.whiteA50,
                    ),
                  ),
              ],
            ),
          ),
          Semantics(
            label: l10n.driverOnBoardCount(boarded ?? 0, capacity ?? 0),
            excludeSemantics: true,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s12,
                vertical: TroskySpacing.s8,
              ),
              decoration: BoxDecoration(
                color: TroskyColors.greenA20,
                borderRadius: BorderRadius.circular(TroskyRadii.r12),
                border: Border.all(color: TroskyColors.greenA35),
              ),
              child: Column(
                children: [
                  Text(
                    '${boarded ?? '–'}/${capacity ?? '–'}',
                    style: TroskyTypography.heading20ExtraBoldH100.copyWith(
                      color: TroskyColors.textGreen,
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s1),
                  Text(
                    l10n.driverOnBoardCaps,
                    style: TroskyTypography.body11Regular.copyWith(
                      color: TroskyColors.whiteA50,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The white panel with the live code (D6).
class _CodePanel extends StatelessWidget {
  const _CodePanel({required this.code, required this.onRetry});

  final AsyncValue<BoardingCodeResponse> code;
  final VoidCallback onRetry;

  static const double qrSize = 200;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final value = code.value;
    final Widget body;
    if (value != null) {
      body = Semantics(
        image: true,
        label: l10n.driverQrSemantics,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            border: Border.all(
              color: TroskyColors.greenA25,
              width: TroskyBorders.w3,
            ),
          ),
          padding: const EdgeInsets.all(TroskySpacing.s6),
          child: QrImageView(
            // The code is a bearer secret: shown, never logged.
            data: value.code,
            size: qrSize,
            backgroundColor: TroskyColors.white,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: TroskyColors.navy,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: TroskyColors.navy,
            ),
          ),
        ),
      );
    } else if (code.hasError) {
      final error = code.error;
      body = SizedBox(
        height: qrSize,
        child: Center(
          child: DriverCardError(
            failure: error is AppFailure ? error : null,
            onRetry: onRetry,
            onWhite: true,
          ),
        ),
      );
    } else {
      body = const SizedBox(
        height: qrSize,
        child: Center(child: DriverCardLoading(onWhite: true)),
      );
    }
    return Container(
      padding: const EdgeInsets.all(TroskySpacing.s18),
      decoration: BoxDecoration(
        color: TroskyColors.white,
        borderRadius: BorderRadius.circular(TroskyRadii.r22),
        border: Border.all(
          color: TroskyColors.greenA30,
          width: TroskyBorders.w2,
        ),
      ),
      child: Column(
        children: [
          Text(
            l10n.driverShowToPassengers,
            textAlign: TextAlign.center,
            style: TroskyTypography.body11SemiBoldLs4.copyWith(
              color: TroskyColors.textMuted,
            ),
          ),
          const SizedBox(height: TroskySpacing.s10),
          body,
          const SizedBox(height: TroskySpacing.s12),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s16,
              vertical: TroskySpacing.s6,
            ),
            decoration: BoxDecoration(
              color: TroskyColors.mintSurface,
              borderRadius: BorderRadius.circular(TroskyRadii.r8),
            ),
            child: Text(
              l10n.driverCodeChanges,
              textAlign: TextAlign.center,
              style: TroskyTypography.body12SemiBold.copyWith(
                color: TroskyColors.greenOnWhite,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s6),
          Text(
            l10n.driverScanToBoardHint,
            textAlign: TextAlign.center,
            style: TroskyTypography.body11Regular.copyWith(
              color: TroskyColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Boarded / Waiting / Capacity (D6).
class _Counts extends StatelessWidget {
  const _Counts({
    required this.boarded,
    required this.waiting,
    required this.capacity,
  });

  final int? boarded;
  final int? waiting;
  final int? capacity;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(String label, int? value, Color color) => Expanded(
      child: Semantics(
        label: '$label: ${value ?? '–'}',
        excludeSemantics: true,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: TroskySpacing.s8,
            vertical: TroskySpacing.s10,
          ),
          decoration: BoxDecoration(
            color: TroskyColors.whiteA06,
            borderRadius: BorderRadius.circular(TroskyRadii.r12),
          ),
          child: Column(
            children: [
              Text(
                value?.toString() ?? '–',
                style: TroskyTypography.heading20ExtraBoldH100.copyWith(
                  color: color,
                ),
              ),
              const SizedBox(height: TroskySpacing.s3),
              Text(
                label,
                style: TroskyTypography.body11Regular.copyWith(
                  color: TroskyColors.whiteA40,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        tile(l10n.driverBoarded, boarded, TroskyColors.green),
        const SizedBox(width: TroskySpacing.s8),
        tile(l10n.driverWaiting, waiting, TroskyColors.amber),
        const SizedBox(width: TroskySpacing.s8),
        tile(l10n.driverCapacity, capacity, TroskyColors.whiteA60),
      ],
    );
  }
}

/// "RECENTLY BOARDED": the last three who scanned (D6).
class _RecentlyBoarded extends StatelessWidget {
  const _RecentlyBoarded({
    required this.manifest,
    required this.failure,
    required this.onRetry,
  });

  final List<ManifestEntryResponse>? manifest;
  final AppFailure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final recent = [...?manifest?.where((p) => p.boardedAt != null)]
      ..sort((a, b) => b.boardedAt!.compareTo(a.boardedAt!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.driverRecentlyBoarded,
          style: TroskyTypography.body11BoldLs6.copyWith(
            color: TroskyColors.whiteA35,
          ),
        ),
        const SizedBox(height: TroskySpacing.s8),
        if (failure != null)
          DriverCardError(failure: failure, onRetry: onRetry, dark: true)
        else if (manifest == null)
          const DriverCardLoading(dark: true)
        else if (recent.isEmpty)
          Text(
            l10n.driverNobodyBoardedYet,
            style: TroskyTypography.body12Regular.copyWith(
              color: TroskyColors.whiteA50,
            ),
          ),
        for (final p in recent.take(3))
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s6),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s12,
                vertical: TroskySpacing.s10,
              ),
              decoration: BoxDecoration(
                color: TroskyColors.whiteA06,
                borderRadius: BorderRadius.circular(TroskyRadii.r12),
                border: Border.all(color: TroskyColors.greenA15),
              ),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: TroskyGradients.avatar,
                    ),
                    child: Center(
                      child: Text(
                        p.passengerFullName
                                .trim()
                                .characters
                                .firstOrNull
                                ?.toUpperCase() ??
                            '',
                        style: TroskyTypography.body13Bold.copyWith(
                          color: TroskyColors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: TroskySpacing.s10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.driverNameSeat(p.passengerFullName, p.seatLabel),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TroskyTypography.body12SemiBold.copyWith(
                            color: TroskyColors.white,
                          ),
                        ),
                        Text(
                          l10n.driverBoardedAt(
                            clockTime(context, p.boardedAt!),
                          ),
                          style: TroskyTypography.body11Regular.copyWith(
                            color: TroskyColors.whiteA45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TroskyIcons.checkCircle(color: TroskyColors.green, size: 18),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _BottomButton extends StatelessWidget {
  const _BottomButton({
    required this.label,
    required this.onPressed,
    this.primary = false,
    this.busy = false,
  });

  final String label;
  final VoidCallback onPressed;
  final bool primary;
  final bool busy;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: Material(
      color: primary ? TroskyColors.amber : TroskyColors.whiteA08,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
        side: primary
            ? BorderSide.none
            : const BorderSide(color: TroskyColors.whiteA12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
        onTap: busy ? null : onPressed,
        child: SizedBox(
          height: 48,
          child: Center(
            child: busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: TroskyColors.navy,
                    ),
                  )
                : Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: primary
                        ? TroskyTypography.heading13Bold.copyWith(
                            color: TroskyColors.onAmberNavy,
                          )
                        : TroskyTypography.body13SemiBold.copyWith(
                            color: TroskyColors.whiteA85,
                          ),
                  ),
          ),
        ),
      ),
    ),
  );
}

/// The ticket reference a passenger reads out (TKT-…), for a phone that
/// can't scan.
class _TypeTicketDialog extends StatefulWidget {
  const _TypeTicketDialog();

  @override
  State<_TypeTicketDialog> createState() => _TypeTicketDialogState();
}

class _TypeTicketDialogState extends State<_TypeTicketDialog> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _text.text.trim();
    if (value.length >= 4) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.driverTypeTicket),
      content: TextField(
        controller: _text,
        autofocus: true,
        textCapitalization: TextCapitalization.characters,
        maxLength: 32,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9-]')),
        ],
        decoration: InputDecoration(
          labelText: l10n.driverTicketReference,
          hintText: l10n.driverTicketHint,
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(MaterialLocalizations.of(context).cancelButtonLabel),
        ),
        TextButton(onPressed: _submit, child: Text(l10n.driverBoardTicket)),
      ],
    );
  }
}
