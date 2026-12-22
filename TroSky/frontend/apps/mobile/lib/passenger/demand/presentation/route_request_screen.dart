// Ask for a route (derived, decision 93): a ride TroSky doesn't run, in the
// passenger's words, and what became of the ones they asked for before.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/offline_banner.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/demand_providers.dart';

/// The places already known from the search that found nothing.
class RouteRequestArgs {
  const RouteRequestArgs({this.origin, this.destination});

  final String? origin;
  final String? destination;
}

class RouteRequestScreen extends ConsumerStatefulWidget {
  const RouteRequestScreen({super.key, this.args = const RouteRequestArgs()});

  final RouteRequestArgs args;

  @override
  ConsumerState<RouteRequestScreen> createState() => _RouteRequestScreenState();
}

class _RouteRequestScreenState extends ConsumerState<RouteRequestScreen> {
  late final _from = TextEditingController(text: widget.args.origin);
  late final _to = TextEditingController(text: widget.args.destination);
  final _note = TextEditingController();
  bool _tried = false;
  bool _sending = false;
  bool _sent = false;
  String? _problem;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(telemetryProvider).emit(TelemetryEvent('route_request_opened'));
    });
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _note.dispose();
    super.dispose();
  }

  static bool _named(TextEditingController field) =>
      field.text.trim().length >= 2;

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _tried = true;
      _sent = false;
      _problem = null;
    });
    if (!_named(_from) || !_named(_to)) return;
    setState(() => _sending = true);
    final note = _note.text.trim();
    final result = await ref
        .read(demandRepositoryProvider)
        .requestRoute(
          RouteRequestCreateRequest(
            originName: _from.text.trim(),
            destinationName: _to.text.trim(),
            note: note.isEmpty ? null : note,
          ),
        );
    ref.read(telemetryProvider).emit(switch (result) {
      Ok() => TelemetryEvent('route_request_sent'),
      Err(:final failure) => TelemetryEvent('route_request_failed', {
        'reason': failure.code,
      }),
    });
    if (!mounted) return;
    setState(() {
      _sending = false;
      switch (result) {
        case Ok():
          _sent = true;
          _tried = false;
          _from.clear();
          _to.clear();
          _note.clear();
        case Err(:final failure):
          _problem = switch (failure.code) {
            'SAME_PLACE' => l10n.routeRequestSamePlace,
            'PLACE_NAME_NEEDED' => l10n.routeRequestNameNeeded,
            _ => failureMessage(context, failure),
          };
      }
    });
    if (result is Ok) ref.invalidate(routeRequestsProvider);
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    required Key key,
    int max = 120,
    bool required = true,
  }) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(label),
        const SizedBox(height: TroskySpacing.s8),
        TroskyInputField(
          key: key,
          controller: controller,
          label: label,
          textCapitalization: TextCapitalization.sentences,
          inputFormatters: [LengthLimitingTextInputFormatter(max)],
          errorText: required && _tried && !_named(controller)
              ? l10n.routeRequestNameNeeded
              : null,
          onChanged: (_) => setState(() => _sent = false),
        ),
        const SizedBox(height: TroskySpacing.s12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion(
      value: TroskySystemUi.darkIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        appBar: AppBar(title: Text(l10n.routeRequestTitle)),
        body: SafeArea(
          child: Column(
            children: [
              const SessionOfflineBanner(),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(TroskySpacing.s16),
                  children: [
                    Text(
                      l10n.routeRequestIntro,
                      style: TroskyTypography.body14Regular,
                    ),
                    const SizedBox(height: TroskySpacing.s16),
                    _field(
                      _from,
                      l10n.searchFromLabel,
                      key: const Key('routeRequestFrom'),
                    ),
                    _field(
                      _to,
                      l10n.searchToLabel,
                      key: const Key('routeRequestTo'),
                    ),
                    _field(
                      _note,
                      l10n.routeRequestNoteLabel,
                      key: const Key('routeRequestNote'),
                      max: 300,
                      required: false,
                    ),
                    if (_problem ?? (_sent ? l10n.routeRequestSent : null)
                        case final line?)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: TroskySpacing.s12,
                        ),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            line,
                            style: TroskyTypography.body14Regular.copyWith(
                              color: _sent
                                  ? TroskyColors.textSuccess
                                  : TroskyColors.textRed,
                            ),
                          ),
                        ),
                      ),
                    TroskyButton(
                      label: l10n.routeRequestSend,
                      variant: TroskyButtonVariant.primary,
                      onPressed: _sending ? null : _send,
                    ),
                    const _Asked(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What they asked for before, with the team's answer.
class _Asked extends ConsumerWidget {
  const _Asked();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final requests = ref.watch(routeRequestsProvider);
    if (requests.hasError && !requests.hasValue) {
      return Padding(
        padding: const EdgeInsets.only(top: TroskySpacing.s24),
        child: TroskyStateBlock(
          title: l10n.routeRequestLoadFailed,
          actionLabel: l10n.offlineRetry,
          onAction: () => ref.invalidate(routeRequestsProvider),
        ),
      );
    }
    final asked = requests.value ?? const [];
    if (asked.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: TroskySpacing.s24),
      child: TroskyDetailsCard(
        label: l10n.routeRequestMine,
        child: Column(
          children: [
            for (final (i, request) in asked.indexed) ...[
              if (i > 0) const SizedBox(height: TroskySpacing.s12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.homeRoute(
                        request.originName,
                        request.destinationName,
                      ),
                      style: TroskyTypography.body14SemiBold.copyWith(
                        color: TroskyColors.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: TroskySpacing.s8),
                  switch (request.status) {
                    RouteRequestStatus.open => TroskyStatusChip(
                      label: l10n.routeRequestOpen,
                      tone: TroskyTagTone.amber,
                    ),
                    RouteRequestStatus.planned => TroskyStatusChip(
                      label: l10n.routeRequestPlanned,
                      tone: TroskyTagTone.green,
                    ),
                    RouteRequestStatus.added => TroskyStatusChip(
                      label: l10n.routeRequestAdded,
                      tone: TroskyTagTone.green,
                    ),
                    RouteRequestStatus.declined => TroskyStatusChip(
                      label: l10n.routeRequestDeclined,
                      tone: TroskyTagTone.gray,
                    ),
                  },
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
