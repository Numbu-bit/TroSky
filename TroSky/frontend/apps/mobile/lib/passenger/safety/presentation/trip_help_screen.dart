// Get help with a trip (derived from Report, P-13): a lost item, the
// driver, the vehicle, safety, money. It is filed as a complaint on the
// booking, which works after the trip has ended too, and support's answer
// shows in My reports.

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../application/reports_providers.dart';
import '../application/safety_providers.dart';
import '../data/safety_outbox.dart';
import '../domain/trip_help.dart';

class TripHelpScreen extends ConsumerStatefulWidget {
  const TripHelpScreen({super.key, required this.args});

  final TripHelpArgs args;

  /// As many as support needs to act on.
  static const int minDescription = 10;

  @override
  ConsumerState<TripHelpScreen> createState() => _TripHelpScreenState();
}

class _TripHelpScreenState extends ConsumerState<TripHelpScreen> {
  TripHelpTopic? _topic;
  final TextEditingController _description = TextEditingController();
  bool _submitting = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('trip_help_opened'));
    });
  }

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  bool get _valid =>
      _topic != null &&
      _description.text.trim().length >= TripHelpScreen.minDescription;

  Future<void> _submit() async {
    final topic = _topic;
    if (topic == null || !_valid || _submitting) return;
    setState(() {
      _submitting = true;
      _failed = false;
    });
    final request = topic.request(
      widget.args.booking,
      _description.text.trim(),
    );
    // Queued first, as Report does, so an app killed mid-send doesn't lose
    // it; it is confirmed only once the server has it.
    final outbox = ref.read(safetyOutboxProvider);
    final safety = ref.read(safetyRepositoryProvider);
    final telemetry = ref.read(telemetryProvider);
    final key = uuidV4();
    await outbox.enqueue(
      SafetyOutboxEntry(
        id: key,
        kind: SafetyOutboxKind.complaint,
        payload: request.toJson(),
        enqueuedAt: DateTime.now().toUtc(),
      ),
    );
    if (!mounted) {
      outbox.release(key); // Left before sending: the replay sends it.
      return;
    }
    final result = await safety.fileComplaint(request);
    if (!mounted && mayWorkLater(result)) {
      outbox.release(key); // Nobody saw it fail: the replay sends it.
    } else {
      await outbox.ack(key);
    }
    telemetry.emit(switch (result) {
      Ok() => TelemetryEvent('trip_help_submitted', {'topic': topic.name}),
      Err(:final failure) => TelemetryEvent('trip_help_failed', {
        'reason': failure.code,
      }),
    });
    if (!mounted) return;
    if (result is Err) {
      setState(() {
        _submitting = false;
        _failed = true;
      });
      return;
    }
    ref.invalidate(myReportsProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).tripHelpSent)),
    );
    context.pushReplacementNamed(AppRoute.myReports.name);
  }

  Future<void> _callDriver(String phone) async {
    ref.read(telemetryProvider).emit(TelemetryEvent('trip_help_call_driver'));
    await launchUrl(Uri(scheme: 'tel', path: phone));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final phone = widget.args.driverPhone;
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(
          title: Text(l10n.tripHelpTitle),
          backgroundColor: TroskyColors.surface,
          foregroundColor: TroskyColors.ink,
          elevation: 0,
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(TroskySpacing.s16),
            children: [
              Text(
                l10n.reportBookingContext(widget.args.booking.bookingReference),
                style: TroskyTypography.body12Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
              const SizedBox(height: TroskySpacing.s12),
              Text(
                l10n.tripHelpTopicLabel,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.ink,
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              Wrap(
                spacing: TroskySpacing.s8,
                runSpacing: TroskySpacing.s8,
                children: [
                  for (final topic in TripHelpTopic.values)
                    ChoiceChip(
                      label: Text(_topicLabel(l10n, topic)),
                      selected: _topic == topic,
                      onSelected: (_) => setState(() => _topic = topic),
                    ),
                ],
              ),
              if (_topic == TripHelpTopic.lostItem) ...[
                const SizedBox(height: TroskySpacing.s16),
                Text(
                  phone == null
                      ? l10n.tripHelpLostItemBody
                      : l10n.tripHelpLostItemCallBody,
                  style: TroskyTypography.body13Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
                if (phone != null) ...[
                  const SizedBox(height: TroskySpacing.s12),
                  TroskyButton(
                    label: l10n.tripDetailsCallDriver,
                    variant: TroskyButtonVariant.outline,
                    onPressed: () => _callDriver(phone),
                  ),
                ],
              ],
              if (_topic == TripHelpTopic.safety) ...[
                const SizedBox(height: TroskySpacing.s16),
                Text(
                  l10n.tripHelpSafetyBody,
                  style: TroskyTypography.body13Medium.copyWith(
                    color: TroskyColors.redDark,
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              Text(
                l10n.reportDescriptionLabel,
                style: TroskyTypography.body14SemiBold.copyWith(
                  color: TroskyColors.ink,
                ),
              ),
              const SizedBox(height: TroskySpacing.s8),
              TextField(
                controller: _description,
                maxLines: 6,
                maxLength: 1000,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _topic == TripHelpTopic.lostItem
                      ? l10n.tripHelpLostItemHint
                      : l10n.reportDescriptionHint,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (_) => setState(() {}),
              ),
              if (_failed) ...[
                const SizedBox(height: TroskySpacing.s8),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l10n.reportSubmitFailure,
                    style: TroskyTypography.body14Regular.copyWith(
                      color: TroskyColors.red,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.tripHelpSend,
                variant: TroskyButtonVariant.primary,
                onPressed: _valid && !_submitting ? _submit : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _topicLabel(AppLocalizations l10n, TripHelpTopic topic) =>
    switch (topic) {
      TripHelpTopic.lostItem => l10n.tripHelpLostItem,
      TripHelpTopic.driver => l10n.tripHelpDriver,
      TripHelpTopic.vehicle => l10n.tripHelpVehicle,
      TripHelpTopic.safety => l10n.tripHelpSafety,
      TripHelpTopic.payment => l10n.tripHelpPayment,
      TripHelpTopic.other => l10n.tripHelpOther,
    };
