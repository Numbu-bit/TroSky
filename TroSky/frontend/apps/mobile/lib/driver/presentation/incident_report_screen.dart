import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/telemetry.dart';
import '../../l10n/app_localizations.dart';
import '../../passenger/home/application/home_providers.dart';
import '../../passenger/home/data/location_service.dart';
import '../../passenger/account/application/photo_picker.dart';
import '../../passenger/safety/application/safety_providers.dart';
import '../../passenger/safety/data/safety_outbox.dart';
import '../application/driver_providers.dart';
import 'widgets/driver_photo_slot.dart';
import 'widgets/driver_widgets.dart';

/// Report incident (Figma D8): the driver tells operations about an
/// accident, a breakdown, a passenger issue or a road hazard on this
/// trip, with the phone's position when it can be read
/// (`POST /trips/{trip_id}/incidents`). Severity is left to the backend,
/// which sets it from the type.
///
/// One photo can go with it (`POST /incidents/{id}/photo`). Without a
/// connection the report and its photo wait in the safety outbox and are
/// sent by themselves (decision 66).
///
/// Not built from D8: the street name under the location (no reverse
/// geocoding).
class IncidentReportScreen extends ConsumerStatefulWidget {
  const IncidentReportScreen({super.key, required this.tripId});

  final String tripId;

  /// Shortest description accepted: enough for operations to act on.
  static const int minDescription = 10;

  /// The backend's limit.
  static const int maxDescription = 2000;

  @override
  ConsumerState<IncidentReportScreen> createState() =>
      _IncidentReportScreenState();
}

/// The four types D8 offers, in its order.
const List<IncidentType> driverIncidentTypes = [
  IncidentType.accident,
  IncidentType.breakdown,
  IncidentType.passengerIssue,
  IncidentType.roadHazard,
];

/// The largest photo sent. Picked photos are scaled to well under it; only
/// one the phone couldn't scale comes back bigger, too big to wait on the
/// phone or to go over mobile data.
const int maxIncidentPhotoBytes = 4 * 1024 * 1024;

enum _Location { finding, found, unavailable }

class _IncidentReportScreenState extends ConsumerState<IncidentReportScreen> {
  final _description = TextEditingController();
  IncidentType? _type;
  LatLng? _position;
  _Location _location = _Location.finding;
  bool _sending = false;
  bool _tried = false;

  UploadPhoto? _photo;
  String? _photoError;

  /// Set once the report is filed: only its photo is left to send.
  ({SafetyOutboxEntry report, String id})? _filed;

  /// The server won't take this photo, so sending it again is no use.
  bool _photoRefused = false;

  /// One key per report, kept across retries.
  final String _key = uuidV4();
  String get _photoKey => '$_key-photo';

  @override
  void initState() {
    super.initState();
    ref.read(telemetryProvider).emit(TelemetryEvent('driver_incident_opened'));
    unawaited(_locate());
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  /// Reads the position if the driver already allowed it (driving needs
  /// it); never blocks the report.
  Future<void> _locate() async {
    final service = ref.read(locationServiceProvider);
    LatLng? position;
    try {
      if (await service.serviceEnabled() &&
          await service.checkPermission() == LocationPermissionStatus.granted) {
        position = await service.currentPosition().timeout(
          const Duration(seconds: 8),
          onTimeout: service.lastKnownPosition,
        );
      }
    } on Object {
      position = null;
    }
    if (!mounted) return;
    setState(() {
      _position = position;
      _location = position == null ? _Location.unavailable : _Location.found;
    });
  }

  String? get _descriptionError {
    final l10n = AppLocalizations.of(context);
    final text = _description.text.trim();
    if (text.length < IncidentReportScreen.minDescription) {
      return l10n.driverIncidentDescribeMore;
    }
    return null;
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _tried = true);
    final type = _type;
    if (type == null || _descriptionError != null) return;
    setState(() => _sending = true);
    final position = _position;
    final photo = _photo;
    final request = ReportIncidentRequest(
      incidentType: type,
      description: _description.text.trim(),
      latitude: position?.latitude,
      longitude: position?.longitude,
    );
    // Read before the first wait: the driver may leave the screen.
    final outbox = ref.read(safetyOutboxProvider);
    final repository = ref.read(safetyRepositoryProvider);
    // Kept first, so the report survives the app being killed mid-send.
    final report = SafetyOutboxEntry(
      id: _key,
      kind: SafetyOutboxKind.incident,
      tripId: widget.tripId,
      payload: request.toJson(),
      enqueuedAt: DateTime.now().toUtc(),
      photo: photo,
    );
    await outbox.enqueue(report);
    final result = await repository.reportIncident(
      report.tripId!,
      request,
      idempotencyKey: _key,
    );
    final failure = result.failureOrNull;
    // Only promise to send it later when it really is on the phone.
    final waiting =
        failure != null &&
        isConnectionFailure(failure) &&
        await _isKept(outbox, _key);
    // Settled before the mounted check: a report that went through must
    // not be sent again because the driver left the screen, and its photo
    // must be on the phone before the report's own entry goes.
    final filed = result.valueOrNull;
    if (filed != null && photo != null) {
      await outbox.enqueue(SafetyOutbox.incidentPhotoEntry(report, filed.id));
    }
    if (waiting) {
      outbox.release(_key);
    } else {
      await outbox.ack(_key);
    }
    if (!mounted) {
      outbox.release(_photoKey); // The outbox sends it from here on.
      return;
    }
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_incident_submitted', {
            'type': type.name,
            'ok': failure == null,
            'has_location': position != null,
            'has_photo': photo != null,
            'waiting': waiting,
            'reason': ?failure?.code,
          }),
        );
    if (filed != null && photo != null) {
      _filed = (report: report, id: filed.id);
      return _sendPhoto(photo);
    }
    setState(() => _sending = false);
    if (failure == null || waiting) {
      _leave(waiting ? l10n.driverIncidentWaiting : l10n.driverIncidentSent);
    } else {
      _say(driverFailureMessage(context, failure));
    }
  }

  Future<bool> _isKept(SafetyOutbox outbox, String id) async {
    try {
      final entries = await outbox.pending().timeout(
        const Duration(seconds: 2),
      );
      return entries.any((entry) => entry.id == id);
    } on Object {
      return false;
    }
  }

  /// Sends the photo of a report already filed. Without a connection it
  /// waits on the phone and goes by itself, like the report. The screen
  /// stays only when the server refuses the photo, or the phone can't keep
  /// it.
  Future<void> _sendPhoto(UploadPhoto photo) async {
    final l10n = AppLocalizations.of(context);
    final filed = _filed!;
    setState(() {
      _sending = true;
      _photoRefused = false;
    });
    final outbox = ref.read(safetyOutboxProvider);
    final result = await ref
        .read(safetyRepositoryProvider)
        .uploadIncidentPhoto(
          filed.id,
          bytes: photo.bytes,
          filename: photo.filename,
          contentType: photo.contentType,
        );
    final failure = result.failureOrNull;
    final refused = failure != null && !SafetyOutbox.worthRetrying(failure);
    final waiting =
        failure != null && !refused && await _isKept(outbox, _photoKey);
    // Settled before the mounted check, like the report.
    if (failure == null || refused) {
      await outbox.ack(_photoKey);
    } else {
      outbox.release(_photoKey);
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _photoRefused = refused;
    });
    ref
        .read(telemetryProvider)
        .emit(
          TelemetryEvent('driver_incident_photo_sent', {
            'ok': failure == null,
            'waiting': waiting,
            'reason': ?failure?.code,
          }),
        );
    if (failure == null || waiting) {
      _leave(
        waiting ? l10n.driverIncidentPhotoWaiting : l10n.driverIncidentSent,
      );
    }
  }

  /// The server refused the photo: pick another one and send that.
  Future<void> _replacePhoto() async {
    final before = _photo;
    await _pickPhoto(camera: false);
    final photo = _photo;
    final filed = _filed;
    if (!mounted || filed == null || photo == null) return;
    if (identical(photo, before)) return;
    setState(() => _sending = true);
    final outbox = ref.read(safetyOutboxProvider);
    await outbox.enqueue(
      SafetyOutboxEntry(
        id: _photoKey,
        kind: SafetyOutboxKind.incidentPhoto,
        payload: {'incident_id': filed.id},
        enqueuedAt: filed.report.enqueuedAt,
        photo: photo,
      ),
    );
    if (!mounted) return outbox.release(_photoKey);
    await _sendPhoto(photo);
  }

  void _skipPhoto() {
    unawaited(ref.read(safetyOutboxProvider).ack(_photoKey));
    _leave(AppLocalizations.of(context).driverIncidentSent);
  }

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _leave(String message) {
    _say(message);
    context.pop();
  }

  Future<void> _pickPhoto({required bool camera}) async {
    final l10n = AppLocalizations.of(context);
    final result = await ref
        .read(photoPickerProvider)
        .pick(camera: camera, stem: 'incident');
    // Submitted while the picker was open: that report has its photo.
    if (!mounted || _sending) return;
    final photo = result.photo;
    if (photo != null && photo.bytes.length > maxIncidentPhotoBytes) {
      setState(() => _photoError = l10n.ghanaCardPhotoFailed);
    } else if (photo != null) {
      ref
          .read(telemetryProvider)
          .emit(
            TelemetryEvent('driver_incident_photo_added', {
              'source': camera ? 'camera' : 'gallery',
            }),
          );
      setState(() {
        _photo = photo;
        _photoError = null;
      });
    } else if (result.failure case final failure?) {
      setState(
        () => _photoError = failure == PhotoPickFailure.cameraDenied
            ? l10n.ghanaCardCameraDenied
            : l10n.ghanaCardPhotoFailed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final aboard = ref
        .watch(driverManifestProvider(widget.tripId))
        .value
        ?.valueOrNull
        ?.where((p) => p.boarded && p.alightedAt == null)
        .length;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Header(),
            const DriverOfflineBanner(),
            if (_filed != null)
              Expanded(
                child: _PhotoLeft(
                  sending: _sending,
                  refused: _photoRefused,
                  error: _photoError,
                  onRetry: _photoRefused
                      ? _replacePhoto
                      : () => _sendPhoto(_photo!),
                  onSkip: _skipPhoto,
                ),
              )
            else
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    TroskySpacing.s16,
                    TroskySpacing.s16,
                    TroskySpacing.s16,
                    TroskySpacing.s24,
                  ),
                  children: [
                    _FieldLabel(l10n.driverIncidentType),
                    const SizedBox(height: TroskySpacing.s10),
                    _TypeGrid(
                      selected: _type,
                      onSelected: (type) => setState(() => _type = type),
                    ),
                    if (_tried && _type == null) ...[
                      const SizedBox(height: TroskySpacing.s6),
                      Text(
                        l10n.driverIncidentPickType,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textRed,
                        ),
                      ),
                    ],
                    const SizedBox(height: TroskySpacing.s18),
                    _FieldLabel(l10n.driverIncidentLocation),
                    const SizedBox(height: TroskySpacing.s8),
                    _LocationCard(state: _location),
                    const SizedBox(height: TroskySpacing.s16),
                    _FieldLabel(l10n.driverIncidentDescription),
                    const SizedBox(height: TroskySpacing.s8),
                    TextField(
                      controller: _description,
                      minLines: 3,
                      maxLines: 6,
                      maxLength: IncidentReportScreen.maxDescription,
                      textCapitalization: TextCapitalization.sentences,
                      onChanged: (_) {
                        if (_tried) setState(() {});
                      },
                      decoration: InputDecoration(
                        hintText: l10n.driverIncidentDescriptionHint,
                        errorText: _tried ? _descriptionError : null,
                        filled: true,
                        fillColor: TroskyColors.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(TroskyRadii.r14),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s8),
                    // The report being sent has its photo already.
                    IgnorePointer(
                      ignoring: _sending,
                      child: DriverPhotoSlot(
                        key: const Key('driverIncidentPhoto'),
                        title: l10n.driverIncidentPhoto,
                        icon: Icons.photo_camera_outlined,
                        photo: _photo,
                        onCamera: () => _pickPhoto(camera: true),
                        onGallery: () => _pickPhoto(camera: false),
                        onRemove: () => setState(() => _photo = null),
                      ),
                    ),
                    if (_photoError case final error?) ...[
                      const SizedBox(height: TroskySpacing.s6),
                      Text(
                        error,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textRed,
                        ),
                      ),
                    ],
                    if (aboard != null && aboard > 0) ...[
                      const SizedBox(height: TroskySpacing.s8),
                      _AboardNote(count: aboard),
                    ],
                    const SizedBox(height: TroskySpacing.s16),
                    TroskyButton(
                      label: l10n.driverIncidentSubmit,
                      variant: TroskyButtonVariant.danger,
                      loading: _sending,
                      onPressed: _sending ? null : _submit,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The report is filed; its photo isn't. Try it again, or leave it.
class _PhotoLeft extends StatelessWidget {
  const _PhotoLeft({
    required this.sending,
    required this.refused,
    required this.error,
    required this.onRetry,
    required this.onSkip,
  });

  final bool sending;

  /// The server won't take this photo: offer another one instead.
  final bool refused;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(TroskySpacing.s16),
      children: [
        DriverCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DriverCardTitle(l10n.driverIncidentPhotoLeftTitle, large: true),
              const SizedBox(height: TroskySpacing.s4),
              Text(
                sending
                    ? l10n.driverIncidentPhotoSending
                    : refused
                    ? l10n.driverIncidentPhotoRefused
                    : l10n.driverIncidentPhotoLeftBody,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              if (error case final error?) ...[
                const SizedBox(height: TroskySpacing.s6),
                Text(
                  error,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textRed,
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: refused
                    ? l10n.driverIncidentPhotoReplace
                    : l10n.driverIncidentPhotoRetry,
                variant: TroskyButtonVariant.primary,
                loading: sending,
                onPressed: sending ? null : onRetry,
              ),
              const SizedBox(height: TroskySpacing.s10),
              TroskyButton(
                label: l10n.driverIncidentPhotoSkip,
                variant: TroskyButtonVariant.outline,
                onPressed: sending ? null : onSkip,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(gradient: TroskyGradients.incidentHeader),
      padding: EdgeInsets.fromLTRB(
        TroskySpacing.s4,
        MediaQuery.paddingOf(context).top + TroskySpacing.s4,
        TroskySpacing.s20,
        TroskySpacing.s20,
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
                    l10n.driverReportIncident,
                    style: TroskyTypography.heading20ExtraBold.copyWith(
                      color: TroskyColors.white,
                    ),
                  ),
                ),
                const SizedBox(height: TroskySpacing.s2),
                Text(
                  l10n.driverIncidentSubtitle,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.whiteA75,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: TroskyTypography.body11BoldLs5.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

/// D8's 2×2 grid: the picked type takes its colour.
class _TypeGrid extends StatelessWidget {
  const _TypeGrid({required this.selected, required this.onSelected});

  final IncidentType? selected;
  final ValueChanged<IncidentType> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Widget tile(IncidentType type) {
      final (label, icon, color, tint) = switch (type) {
        IncidentType.accident => (
          l10n.driverIncidentAccident,
          TroskyIcons.info(color: TroskyColors.red, size: 24),
          TroskyColors.textRed,
          TroskyColors.redA10,
        ),
        IncidentType.breakdown => (
          l10n.driverIncidentBreakdown,
          TroskyIcons.vehicle(color: TroskyColors.amber),
          TroskyColors.amber,
          TroskyColors.amberA10,
        ),
        IncidentType.passengerIssue => (
          l10n.driverIncidentPassenger,
          TroskyIcons.user(color: TroskyColors.textLink, size: 24),
          TroskyColors.textLink,
          TroskyColors.blueA10,
        ),
        _ => (
          l10n.driverIncidentRoadHazard,
          TroskyIcons.map(color: TroskyColors.amber),
          TroskyColors.amber,
          TroskyColors.amberA10,
        ),
      };
      final on = selected == type;
      return Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: on ? tint : TroskyColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            side: BorderSide(
              color: on ? color : TroskyColors.border,
              width: TroskyBorders.w1p5,
            ),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(TroskyRadii.r14),
            onTap: () => onSelected(type),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 84),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TroskySpacing.s12,
                  vertical: TroskySpacing.s14,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    icon,
                    const SizedBox(height: TroskySpacing.s6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.body12SemiBold.copyWith(
                        // Amber text on its own tint fails AA contrast; the deep amber
                        // passes.
                        color: !on
                            ? TroskyColors.textPrimary
                            : color == TroskyColors.amber
                            ? TroskyColors.textAmber
                            : color,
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

    return Column(
      children: [
        for (var row = 0; row < driverIncidentTypes.length; row += 2) ...[
          if (row > 0) const SizedBox(height: TroskySpacing.s10),
          Row(
            children: [
              Expanded(child: tile(driverIncidentTypes[row])),
              const SizedBox(width: TroskySpacing.s10),
              Expanded(child: tile(driverIncidentTypes[row + 1])),
            ],
          ),
        ],
      ],
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.state});

  final _Location state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (title, subtitle) = switch (state) {
      _Location.finding => (l10n.driverIncidentLocating, null),
      _Location.found => (
        l10n.driverIncidentLocationAttached,
        l10n.driverIncidentGps,
      ),
      _Location.unavailable => (
        l10n.driverIncidentNoLocation,
        l10n.driverIncidentNoLocationHint,
      ),
    };
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s14,
          vertical: TroskySpacing.s12,
        ),
        decoration: BoxDecoration(
          color: TroskyColors.surface,
          borderRadius: BorderRadius.circular(TroskyRadii.r14),
        ),
        child: Row(
          children: [
            TroskyIcons.pinSmall(
              color: state == _Location.unavailable
                  ? TroskyColors.textSecondary
                  : TroskyColors.green,
            ),
            const SizedBox(width: TroskySpacing.s10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TroskyTypography.body13Regular.copyWith(
                      color: TroskyColors.textPrimary,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: TroskyTypography.body11Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// D8's amber note: who is on board while this happens.
class _AboardNote extends StatelessWidget {
  const _AboardNote({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s14,
        vertical: TroskySpacing.s12,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.amberA10,
        borderRadius: BorderRadius.circular(TroskyRadii.r14),
        border: Border.all(color: TroskyColors.amberA30),
      ),
      child: Row(
        children: [
          TroskyIcons.userRound(color: TroskyColors.textAmber),
          const SizedBox(width: TroskySpacing.s10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.driverIncidentAboard(count),
                  style: TroskyTypography.body13SemiBold.copyWith(
                    color: TroskyColors.textAmber,
                  ),
                ),
                Text(
                  l10n.driverIncidentAboardHint,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textAmberSoft,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
