// The waiting list (derived, decision 93): the offer to join under search
// results with no seat, and the passenger's places on it, on Trips.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/app_language.dart';
import '../../../app/app_providers.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../entry/auth/presentation/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../search/domain/journey.dart';
import '../../search/search_prefill.dart';
import '../application/demand_providers.dart';
import 'route_request_screen.dart';

/// The day [at] falls on in Ghana (UTC all year), as the backend takes it.
String ghanaDate(DateTime at) => DateFormat('yyyy-MM-dd').format(at.toUtc());

/// Under results with no seat for this search: wait for one. Once waiting,
/// it shows their place instead; when no route joins the stops, it offers
/// to ask for one.
class WaitingListOffer extends ConsumerStatefulWidget {
  const WaitingListOffer({
    super.key,
    required this.search,
    required this.onChoosePickup,
    required this.onSeatsFree,
  });

  final JourneySearch search;

  /// Searched from the current position, so no stop to wait at is known.
  final VoidCallback onChoosePickup;

  /// A vehicle has room after all: search again.
  final VoidCallback onSeatsFree;

  @override
  ConsumerState<WaitingListOffer> createState() => _WaitingListOfferState();
}

class _WaitingListOfferState extends ConsumerState<WaitingListOffer> {
  bool _joining = false;
  bool _noRoute = false;
  String? _problem;

  @override
  void didUpdateWidget(WaitingListOffer old) {
    super.didUpdateWidget(old);
    if (old.search != widget.search) _problem = null;
  }

  String get _date =>
      ghanaDate(widget.search.when.at ?? ref.read(clockProvider)());

  Future<void> _join(SearchStop origin) async {
    final l10n = AppLocalizations.of(context);
    final search = widget.search;
    setState(() {
      _joining = true;
      _problem = null;
    });
    final result = await ref
        .read(demandRepositoryProvider)
        .joinWaitingList(
          JoinWaitingListRequest(
            originStopId: origin.id,
            destinationStopId: search.destination.id,
            travelDate: _date,
            departureAfter: switch (search.when.at) {
              final at? => DateFormat('HH:mm').format(at.toUtc()),
              null => null,
            },
            seats: search.passengers,
          ),
        );
    ref.read(telemetryProvider).emit(switch (result) {
      Ok() => TelemetryEvent('waiting_list_joined', {
        'seats': search.passengers,
      }),
      Err(:final failure) => TelemetryEvent('waiting_list_join_failed', {
        'reason': failure.code,
      }),
    });
    if (!mounted) return;
    setState(() {
      _joining = false;
      if (result case Err(:final failure)) {
        switch (failure.code) {
          case 'NO_ROUTE':
            _noRoute = true;
          case 'SEATS_AVAILABLE':
            _problem = l10n.waitingSeatsFree;
          case 'WAITING_LIST_LIMIT':
            _problem = l10n.waitingLimit;
          case 'ALREADY_WAITING':
            break;
          default:
            _problem = failureMessage(context, failure);
        }
      }
    });
    ref.invalidate(waitingListProvider);
    if (result case Err(failure: AppFailure(code: 'SEATS_AVAILABLE'))) {
      widget.onSeatsFree();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = widget.search;
    final origin = switch (search.origin) {
      StopOrigin(:final stop) => stop,
      CurrentLocationOrigin() => null,
    };
    if (origin == null) {
      return _OfferCard(
        title: l10n.waitingOfferTitle,
        body: l10n.waitingNeedsPickup,
        action: l10n.resultsChoosePickup,
        onAction: widget.onChoosePickup,
      );
    }
    final entry = ref
        .watch(waitingListProvider)
        .value
        ?.where(
          (e) =>
              e.originStopId == origin.id &&
              e.destinationStopId == search.destination.id &&
              e.travelDate == _date,
        )
        .firstOrNull;
    if (entry != null) {
      return WaitingEntryCard(entry: entry, onBook: widget.onSeatsFree);
    }
    if (_noRoute) {
      return _OfferCard(
        title: l10n.waitingNoRouteTitle,
        body: l10n.waitingNoRouteBody,
        action: l10n.routeRequestAsk,
        onAction: () => context.pushNamed(
          AppRoute.routeRequest.name,
          extra: RouteRequestArgs(
            origin: origin.name,
            destination: search.destination.name,
          ),
        ),
      );
    }
    return _OfferCard(
      title: l10n.waitingOfferTitle,
      body: l10n.waitingOfferBody(search.passengers),
      problem: _problem,
      action: l10n.waitingJoin,
      onAction: _joining ? null : () => _join(origin),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
    this.problem,
  });

  final String title;
  final String body;
  final String? problem;
  final String action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => TroskyDetailsCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TroskyTypography.heading15Bold.copyWith(
            color: TroskyColors.textPrimary,
          ),
        ),
        const SizedBox(height: TroskySpacing.s4),
        Text(
          body,
          style: TroskyTypography.body13Regular.copyWith(
            color: TroskyColors.textSecondary,
          ),
        ),
        if (problem case final problem?) ...[
          const SizedBox(height: TroskySpacing.s8),
          Semantics(
            liveRegion: true,
            child: Text(
              problem,
              style: TroskyTypography.body13Regular.copyWith(
                color: TroskyColors.textRed,
              ),
            ),
          ),
        ],
        const SizedBox(height: TroskySpacing.s12),
        TroskyButton(
          label: action,
          variant: TroskyButtonVariant.outline,
          onPressed: onAction,
        ),
      ],
    ),
  );
}

/// One place on the waiting list: where it stands, Book now when it is
/// their turn, and a way off.
class WaitingEntryCard extends ConsumerStatefulWidget {
  const WaitingEntryCard({super.key, required this.entry, this.onBook});

  final WaitingListEntryResponse entry;

  /// What Book now does; by default it searches the ride again.
  final VoidCallback? onBook;

  @override
  ConsumerState<WaitingEntryCard> createState() => _WaitingEntryCardState();
}

class _WaitingEntryCardState extends ConsumerState<WaitingEntryCard> {
  bool _leaving = false;

  void _book() {
    ref.read(telemetryProvider).emit(TelemetryEvent('waiting_list_book'));
    if (widget.onBook case final book?) return book();
    final entry = widget.entry;
    context.pushNamed(
      AppRoute.search.name,
      extra: SearchPrefill(
        originStopId: entry.originStopId,
        originStopName: entry.originStopName,
        destinationStopId: entry.destinationStopId,
        destinationStopName: entry.destinationStopName,
        travelDate: DateTime.tryParse(entry.travelDate),
        passengers: entry.seats,
      ),
    );
  }

  Future<void> _leave() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: TroskyColors.surface,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            TroskySpacing.s20,
            TroskySpacing.s8,
            TroskySpacing.s20,
            TroskySpacing.s20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.waitingLeaveTitle,
                style: TroskyTypography.heading22ExtraBold,
              ),
              const SizedBox(height: TroskySpacing.s8),
              Text(
                l10n.waitingLeaveBody,
                style: TroskyTypography.body14Regular,
              ),
              const SizedBox(height: TroskySpacing.s16),
              TroskyButton(
                label: l10n.waitingLeave,
                variant: TroskyButtonVariant.danger,
                onPressed: () => Navigator.of(sheet).pop(true),
              ),
              const SizedBox(height: TroskySpacing.s8),
              TextButton(
                onPressed: () => Navigator.of(sheet).pop(false),
                child: Text(l10n.waitingStay),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _leaving = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(demandRepositoryProvider)
        .leaveWaitingList(widget.entry.id);
    if (result case Ok()) {
      ref.read(telemetryProvider).emit(TelemetryEvent('waiting_list_left'));
    }
    if (!mounted) return;
    setState(() => _leaving = false);
    if (result case Err(:final failure) when failure is! NotFoundFailure) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(failureMessage(context, failure))),
        );
      return;
    }
    ref.invalidate(waitingListProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entry = widget.entry;
    final now = ref.watch(clockProvider)();
    final until = entry.offerExpiresAt;
    final offered =
        entry.status == WaitingStatus.offered &&
        until != null &&
        until.isAfter(now);
    final day = DateTime.tryParse(entry.travelDate);
    final when = day == null
        ? ''
        : DateFormat('EEE d MMM', dateLocale(l10n)).format(day);
    return TroskyDetailsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  l10n.homeRoute(
                    entry.originStopName,
                    entry.destinationStopName,
                  ),
                  style: TroskyTypography.heading15Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: TroskySpacing.s8),
              TroskyStatusChip(
                label: offered ? l10n.waitingChipOffered : l10n.waitingChip,
                tone: offered ? TroskyTagTone.green : TroskyTagTone.amber,
              ),
            ],
          ),
          const SizedBox(height: TroskySpacing.s4),
          Text(
            l10n.waitingWhen(when, entry.seats),
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textSecondary,
            ),
          ),
          const SizedBox(height: TroskySpacing.s8),
          Text(
            offered
                ? l10n.waitingOffered(
                    entry.seats,
                    DateFormat('HH:mm').format(until.toLocal()),
                  )
                : l10n.waitingAhead(entry.peopleAhead),
            style: TroskyTypography.body13Regular.copyWith(
              color: TroskyColors.textPrimary,
            ),
          ),
          if (offered) ...[
            const SizedBox(height: TroskySpacing.s12),
            TroskyButton(
              label: l10n.waitingBook,
              variant: TroskyButtonVariant.primary,
              onPressed: _book,
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: _leaving ? null : _leave,
              child: Text(l10n.waitingLeave),
            ),
          ),
        ],
      ),
    );
  }
}

/// The passenger's places on the waiting list, above their trips. Nothing
/// while there are none, or when they can't be loaded: the trips below say
/// what is wrong.
class WaitingListSection extends ConsumerWidget {
  const WaitingListSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = ref.watch(waitingListProvider).value ?? const [];
    if (entries.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: TroskySpacing.s10),
            child: WaitingEntryCard(key: ValueKey(entry.id), entry: entry),
          ),
      ],
    );
  }
}
