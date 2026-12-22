import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/app_providers.dart';
import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../demand/presentation/route_request_screen.dart';
import '../../favourites/application/favourites_providers.dart';
import '../../home/application/home_providers.dart';
import '../application/search_providers.dart';
import '../domain/journey.dart';
import '../domain/known_place.dart';
import '../search_prefill.dart';
import 'search_results_screen.dart';
import 'trip_view.dart';
import 'widgets/passengers_sheet.dart';
import 'widgets/search_header.dart';

enum _Field { from, to }

/// Search (P-02): where from, where to and when. Not in Figma; built in the
/// style of the Search Results header (decision 19).
///
/// From is "Current location" unless the phone's location can't be used;
/// then it must be a chosen stop. Opened from a Home favourite chip
/// ([prefill]), it fills both stops and searches at once.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key, this.prefill});

  final SearchPrefill? prefill;

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _fromText = TextEditingController();
  final _toText = TextEditingController();
  final _fromFocus = FocusNode();
  final _toFocus = FocusNode();

  SearchOrigin? _origin;
  SearchStop? _destination;
  SearchWhen _when = const SearchWhen.now();
  int _passengers = 1;
  _Field _active = _Field.to;

  /// The active field's text, once typing paused ([stopSearchDebounce]).
  String _query = '';
  Timer? _debounce;

  bool get _locationRefused =>
      switch (ref.read(locationControllerProvider).access) {
        LocationAccess.denied ||
        LocationAccess.deniedForever ||
        LocationAccess.serviceOff => true,
        _ => false,
      };

  @override
  void initState() {
    super.initState();
    _fromFocus.addListener(() => _focusChanged(_Field.from, _fromFocus));
    _toFocus.addListener(() => _focusChanged(_Field.to, _toFocus));
    final prefill = widget.prefill;
    if (prefill != null) {
      _origin = switch ((prefill.originStopId, prefill.originStopName)) {
        (final id?, final name?) => StopOrigin(SearchStop(id: id, name: name)),
        _ => _locationRefused ? null : const CurrentLocationOrigin(),
      };
      _destination = SearchStop(
        id: prefill.destinationStopId,
        name: prefill.destinationStopName,
      );
      _passengers = prefill.passengers.clamp(1, maxPassengers);
      if (prefill.travelDate case final day?
          when day.isAfter(ref.read(clockProvider)())) {
        _when = SearchWhen.at(DateTime(day.year, day.month, day.day));
      }
      // With no usable origin (location off), ask for one instead.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _ready ? _search() : _fromFocus.requestFocus(),
      );
    } else {
      _origin = _locationRefused ? null : const CurrentLocationOrigin();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => (_origin == null ? _fromFocus : _toFocus).requestFocus(),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _showChoices();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _fromText.dispose();
    _toText.dispose();
    _fromFocus.dispose();
    _toFocus.dispose();
    super.dispose();
  }

  /// The fields show the chosen values.
  void _showChoices() {
    final l10n = AppLocalizations.of(context);
    _fromText.text = switch (_origin) {
      CurrentLocationOrigin() => l10n.searchCurrentLocation,
      StopOrigin(:final stop) => stop.name,
      null => '',
    };
    _toText.text = _destination?.name ?? '';
  }

  void _focusChanged(_Field field, FocusNode node) {
    if (!node.hasFocus) return;
    final text = field == _Field.from ? _fromText : _toText;
    // Typing replaces the chosen value.
    text.selection = TextSelection(
      baseOffset: 0,
      extentOffset: text.text.length,
    );
    setState(() {
      _active = field;
      _query = '';
    });
  }

  void _typed(_Field field, String text) {
    setState(() {
      if (field == _Field.from) {
        _origin = null;
      } else {
        _destination = null;
      }
    });
    _debounce?.cancel();
    _debounce = Timer(stopSearchDebounce, () {
      if (mounted) setState(() => _query = text.trim());
    });
  }

  void _chooseOrigin(SearchOrigin origin) {
    setState(() {
      _origin = origin;
      _query = '';
    });
    _showChoices();
    if (_destination == null) {
      _toFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
  }

  void _chooseDestination(SearchStop stop) {
    setState(() {
      _destination = stop;
      _query = '';
    });
    _showChoices();
    if (_origin == null) {
      _fromFocus.requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
  }

  void _chooseStop(SearchStop stop) => _active == _Field.from
      ? _chooseOrigin(StopOrigin(stop))
      : _chooseDestination(stop);

  /// Both fields from a favourite or a recent search.
  void _fill(SearchOrigin origin, SearchStop destination) {
    setState(() {
      _origin = origin is CurrentLocationOrigin && _locationRefused
          ? null
          : origin;
      _destination = destination;
      _query = '';
    });
    _showChoices();
    FocusScope.of(context).unfocus();
  }

  /// From ⇄ To. "Current location" can't be a destination, so swapping
  /// it leaves From empty to choose (asked for in the audit, 02).
  void _swap() {
    final origin = _origin;
    final destination = _destination;
    setState(() {
      _origin = destination == null ? null : StopOrigin(destination);
      _destination = switch (origin) {
        StopOrigin(:final stop) => stop,
        _ => null,
      };
      _query = '';
    });
    _showChoices();
    ref.read(telemetryProvider).emit(TelemetryEvent('search_swapped'));
    if (_origin == null) {
      _fromFocus.requestFocus();
    } else if (_destination == null) {
      _toFocus.requestFocus();
    }
  }

  bool get _ready {
    final origin = _origin;
    final destination = _destination;
    if (origin == null || destination == null) return false;
    return !(origin is StopOrigin && origin.stop == destination);
  }

  Future<void> _search() async {
    if (!_ready) return;
    final search = JourneySearch(
      origin: _origin!,
      destination: _destination!,
      when: _when,
      passengers: _passengers,
    );
    FocusScope.of(context).unfocus();
    unawaited(
      ref
          .read(searchHistoryProvider.notifier)
          .add(
            RecentSearch(
              origin: search.origin,
              destination: search.destination,
            ),
          ),
    );
    final outcome = await context.pushNamed<ResultsOutcome>(
      AppRoute.searchResults.name,
      extra: search,
    );
    if (!mounted || outcome != ResultsOutcome.choosePickup) return;
    setState(() => _origin = null);
    _showChoices();
    _fromFocus.requestFocus();
  }

  Future<void> _schedule() async {
    final at = await pickDepartureTime(
      context,
      _when.at,
      now: ref.read(clockProvider)(),
    );
    if (at != null && mounted) setState(() => _when = SearchWhen.at(at));
  }

  Future<void> _choosePassengers() async {
    final count = await pickPassengers(context, _passengers);
    if (count == null || !mounted) return;
    ref
        .read(telemetryProvider)
        .emit(TelemetryEvent('search_passengers_set', {'count': count}));
    setState(() => _passengers = count);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SearchHeader(
              label: l10n.searchLabel,
              title: l10n.searchTitle,
              backLabel: l10n.backLabel,
              onBack: () => context.pop(),
              trailing: TroskyHeaderIconButton(
                key: const Key('searchSwap'),
                semanticsLabel: l10n.searchSwap,
                onPressed: _origin == null && _destination == null
                    ? null
                    : _swap,
                child: TroskyIcons.swapVertical(color: TroskyColors.white),
              ),
              child: JourneyPanel(
                vertical: true,
                children: [
                  _fieldCell(
                    field: _Field.from,
                    label: l10n.searchFromLabel,
                    hint: l10n.searchFromHint,
                    dot: TroskyColors.green,
                  ),
                  _fieldCell(
                    field: _Field.to,
                    label: l10n.searchToLabel,
                    hint: l10n.searchToHint,
                    dot: TroskyColors.amber,
                  ),
                ],
              ),
            ),
            Expanded(
              // The Now / Schedule bar scrolls with the list, so a small
              // phone with the keyboard open keeps room for the button.
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverToBoxAdapter(
                    child: _WhenBar(
                      when: _when,
                      onNow: () =>
                          setState(() => _when = const SearchWhen.now()),
                      onSchedule: _schedule,
                      passengers: _passengers,
                      onPassengers: _choosePassengers,
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      TroskySpacing.s16,
                      TroskySpacing.s12,
                      TroskySpacing.s16,
                      TroskySpacing.s16,
                    ),
                    sliver: SliverList.list(children: _choices(l10n)),
                  ),
                ],
              ),
            ),
            _SearchButton(
              label: l10n.searchButton,
              onPressed: _ready ? _search : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _fieldCell({
    required _Field field,
    required String label,
    required String hint,
    required Color dot,
  }) {
    final active = _active == field;
    final controller = field == _Field.from ? _fromText : _toText;
    return JourneyCell(
      dotColor: dot,
      active: active,
      // The field's own node carries its label (as in TroskyInputField).
      child: MergeSemantics(
        child: Semantics(
          label: label,
          child: TextField(
            key: ValueKey('search-${field.name}'),
            controller: controller,
            focusNode: field == _Field.from ? _fromFocus : _toFocus,
            onChanged: (text) => _typed(field, text),
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            // A stop name, not an account field: keeps the phone's password
            // manager from offering logins here (seen on Android).
            autofillHints: null,
            cursorColor: TroskyColors.white,
            style: journeyText(active: true),
            decoration: InputDecoration.collapsed(
              hintText: hint,
              hintStyle: journeyText(active: false),
            ),
          ),
        ),
      ),
    );
  }

  /// What the list below the header offers for the active field.
  List<Widget> _choices(AppLocalizations l10n) {
    if (_query.length >= stopSearchMinLength) {
      return [
        _Heading(l10n.searchStopsHeading),
        _StopResults(
          query: _query,
          onChosen: _chooseStop,
          onAskForRoute: () => context.pushNamed(
            AppRoute.routeRequest.name,
            extra: RouteRequestArgs(
              origin: _active == _Field.from
                  ? _query
                  : switch (_origin) {
                      StopOrigin(:final stop) => stop.name,
                      _ => null,
                    },
              destination: _active == _Field.to ? _query : _destination?.name,
            ),
          ),
        ),
      ];
    }
    if (_query.isNotEmpty) return [_Note(l10n.searchTypeMore)];
    final favourites = ref.watch(favouriteRoutesProvider).value ?? const [];
    // Saved places (Home, Work, others) on a stop: one tap fills the field
    // being edited (audit 04, P1 #16; 02). Places without a stop can't be
    // searched yet, so they're left out.
    final places = _searchablePlaces(
      ref.watch(favouritePlacesProvider).value?.valueOrNull ?? const [],
    );
    final recent = ref.watch(searchHistoryProvider).value ?? const [];
    return [
      if (_active == _Field.from) ...[
        _CurrentLocationRow(
          refused: _locationRefused,
          selected: _origin is CurrentLocationOrigin,
          onPressed: () => _chooseOrigin(const CurrentLocationOrigin()),
        ),
        _NearbyStops(onChosen: _chooseStop),
      ],
      if (places.isNotEmpty) ...[
        _Heading(l10n.searchSavedPlacesHeading),
        for (final place in places)
          _ChoiceRow(
            key: ValueKey('search-place-${place.id}'),
            icon: _placeIcon(place.kind),
            title: place.label,
            detail: place.stopName,
            onPressed: () {
              ref
                  .read(telemetryProvider)
                  .emit(
                    TelemetryEvent('search_saved_place_tapped', {
                      'kind': place.kind.name,
                      'field': _active.name,
                    }),
                  );
              _chooseStop(SearchStop(id: place.stopId!, name: place.stopName!));
            },
          ),
      ],
      if (favourites.isNotEmpty) ...[
        _Heading(l10n.searchFavouritesHeading),
        Wrap(
          spacing: TroskySpacing.s8,
          // The chips carry 6 px of touch area above and below.
          children: [
            for (final route in favourites)
              TroskyRouteChip(
                label:
                    route.label ??
                    l10n.homeRoute(
                      route.originStopName,
                      route.destinationStopName,
                    ),
                onPressed: () {
                  ref
                      .read(telemetryProvider)
                      .emit(
                        TelemetryEvent('search_favourite_chip_tapped', const {
                          'kind': 'route',
                        }),
                      );
                  _fill(
                    StopOrigin(
                      SearchStop(
                        id: route.originStopId,
                        name: route.originStopName,
                      ),
                    ),
                    SearchStop(
                      id: route.destinationStopId,
                      name: route.destinationStopName,
                    ),
                  );
                },
              ),
          ],
        ),
      ],
      if (recent.isNotEmpty) ...[
        _Heading(l10n.searchRecentHeading),
        for (final search in recent)
          _ChoiceRow(
            icon: TroskyIcons.clock(color: TroskyColors.textSecondary),
            title: l10n.homeRoute(switch (search.origin) {
              CurrentLocationOrigin() => l10n.searchCurrentLocationShort,
              StopOrigin(:final stop) => stop.name,
            }, search.destination.name),
            onPressed: () => _fill(search.origin, search.destination),
          ),
      ],
    ];
  }
}

/// Places on a stop, Home then Work then the rest (newest first).
List<FavouritePlaceResponse> _searchablePlaces(
  List<FavouritePlaceResponse> all,
) {
  int rank(FavouritePlaceKind k) => switch (k) {
    FavouritePlaceKind.home => 0,
    FavouritePlaceKind.work => 1,
    FavouritePlaceKind.custom => 2,
  };
  return [
    for (final p in all)
      if (p.stopId != null && p.stopName != null) p,
  ]..sort((a, b) {
    final byKind = rank(a.kind).compareTo(rank(b.kind));
    return byKind != 0 ? byKind : b.createdAt.compareTo(a.createdAt);
  });
}

/// The same icons as the places on Favourites (P-26).
Widget _placeIcon(FavouritePlaceKind kind) => switch (kind) {
  FavouritePlaceKind.home => Icon(
    Icons.home_outlined,
    size: 20,
    color: TroskyColors.iconNavy,
  ),
  FavouritePlaceKind.work => Icon(
    Icons.work_outline,
    size: 20,
    color: TroskyColors.textSuccess,
  ),
  FavouritePlaceKind.custom => const Icon(
    Icons.star_outline,
    size: 20,
    color: TroskyColors.amber,
  ),
};

/// Picks a date (today to 30 days ahead) and then a time, starting from
/// [initial] or [now]; null if either is cancelled, or (said in a SnackBar)
/// for a time that has passed.
Future<DateTime?> pickDepartureTime(
  BuildContext context,
  DateTime? initial, {
  required DateTime now,
}) async {
  final start = initial ?? now;
  final date = await showDatePicker(
    context: context,
    initialDate: start.isBefore(now) ? now : start,
    firstDate: DateTime(now.year, now.month, now.day),
    lastDate: now.add(const Duration(days: 30)),
  );
  if (date == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(start),
  );
  if (time == null || !context.mounted) return null;
  final at = DateTime(date.year, date.month, date.day, time.hour, time.minute);
  // This minute still counts; earlier today is gone.
  if (at.isBefore(now.subtract(const Duration(minutes: 1)))) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).searchTimePassed)),
      );
    return null;
  }
  return at;
}

/// "Fri 3 Oct · 17:00"
String scheduleLabel(DateTime at) => DateFormat('EEE d MMM · HH:mm').format(at);

/// The "Now" / "Schedule" pills, in the filter-pill bar of P6.
class _WhenBar extends StatelessWidget {
  const _WhenBar({
    required this.when,
    required this.onNow,
    required this.onSchedule,
    required this.passengers,
    required this.onPassengers,
  });

  final SearchWhen when;
  final VoidCallback onNow;
  final VoidCallback onSchedule;
  final int passengers;
  final VoidCallback onPassengers;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PillBar(
      children: [
        TroskyFilterPill(
          label: l10n.searchWhenNow,
          selected: when.isNow,
          onPressed: onNow,
        ),
        TroskyFilterPill(
          label: when.at == null
              ? l10n.searchWhenSchedule
              : scheduleLabel(when.at!),
          selected: !when.isNow,
          onPressed: onSchedule,
        ),
        TroskyFilterPill(
          label: l10n.searchPassengers(passengers),
          selected: passengers > 1,
          onPressed: onPassengers,
        ),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: TroskySpacing.s12,
      bottom: TroskySpacing.s8,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: TroskyTypography.heading13Bold.copyWith(
          color: TroskyColors.textPrimary,
        ),
      ),
    ),
  );
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: TroskySpacing.s12),
    child: Text(
      text,
      style: TroskyTypography.body12Regular.copyWith(
        color: TroskyColors.textSecondary,
      ),
    ),
  );
}

/// A row in the choices list: an icon, a title and an optional detail.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    super.key,
    required this.icon,
    required this.title,
    this.detail,
    this.selected = false,
    this.onPressed,
  });

  final Widget icon;
  final String title;
  final String? detail;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      selected: selected,
      label: [title, ?detail].join(', '),
      onTap: onPressed,
      excludeSemantics: true,
      child: TroskyPressable(
        onTap: onPressed,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              SizedBox(width: 24, child: Center(child: icon)),
              const SizedBox(width: TroskySpacing.s12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: TroskySpacing.s6,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TroskyTypography.body14Medium.copyWith(
                          color: onPressed == null
                              ? TroskyColors.textMuted
                              : TroskyColors.textPrimary,
                        ),
                      ),
                      if (detail case final detail?)
                        Text(
                          detail,
                          style: TroskyTypography.body12Regular.copyWith(
                            color: TroskyColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (selected) TroskyIcons.check(color: TroskyColors.green),
            ],
          ),
        ),
      ),
    );
  }
}

class _CurrentLocationRow extends StatelessWidget {
  const _CurrentLocationRow({
    required this.refused,
    required this.selected,
    required this.onPressed,
  });

  final bool refused;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _ChoiceRow(
      icon: TroskyIcons.myLocation(
        color: refused ? TroskyColors.textMuted : TroskyColors.green,
      ),
      title: l10n.searchCurrentLocation,
      detail: refused ? l10n.searchLocationOff : l10n.searchCurrentLocationHint,
      selected: selected,
      onPressed: refused ? null : onPressed,
    );
  }
}

class _NearbyStops extends ConsumerWidget {
  const _NearbyStops({required this.onChosen});

  final ValueChanged<SearchStop> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final stops = ref.watch(nearbyStopListProvider).value ?? const [];
    if (stops.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(l10n.searchNearbyHeading),
        for (final stop in stops)
          _ChoiceRow(
            icon: TroskyIcons.pinSmall(color: TroskyColors.textSecondary),
            title: stop.name,
            detail: l10n.searchStopDistance(
              formatDistance(l10n, stop.distanceM),
            ),
            onPressed: () => onChosen(SearchStop(id: stop.id, name: stop.name)),
          ),
      ],
    );
  }
}

class _StopResults extends ConsumerWidget {
  const _StopResults({
    required this.query,
    required this.onChosen,
    required this.onAskForRoute,
  });

  final String query;
  final ValueChanged<SearchStop> onChosen;

  /// TroSky doesn't stop there: ask it to.
  final VoidCallback onAskForRoute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(stopSearchProvider(query))
        .when(
          loading: () => const _StopsLoading(),
          error: (_, _) => Row(
            children: [
              Expanded(child: _Note(l10n.searchStopsError)),
              TroskyTextLink(
                prompt: '',
                action: l10n.offlineRetry,
                onPressed: () => ref.invalidate(stopSearchProvider(query)),
              ),
            ],
          ),
          data: (stops) => stops.isEmpty
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    switch (findKnownPlace(query)) {
                      final place? => _StopsNearPlace(
                        place: place,
                        onChosen: onChosen,
                      ),
                      null => _Note(l10n.searchNoStops(query)),
                    },
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TroskyTextLink(
                        prompt: '',
                        action: l10n.routeRequestAsk,
                        onPressed: onAskForRoute,
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final StopResponse stop in stops)
                      _ChoiceRow(
                        icon: TroskyIcons.pinSmall(
                          color: TroskyColors.textSecondary,
                        ),
                        title: stop.name,
                        detail: stop.city,
                        onPressed: () =>
                            onChosen(SearchStop(id: stop.id, name: stop.name)),
                      ),
                  ],
                ),
        );
  }
}

class _StopsLoading extends StatelessWidget {
  const _StopsLoading();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Semantics(
      label: l10n.searchStopsHeading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final width in const [160.0, 120.0, 140.0])
            Padding(
              padding: EdgeInsets.symmetric(vertical: TroskySpacing.s12),
              child: TroskySkeleton(width: width, height: 14),
            ),
        ],
      ),
    );
  }
}

/// No stop is called [place], but the app knows where it is: the closest
/// stops, to ride from or to instead.
class _StopsNearPlace extends ConsumerWidget {
  const _StopsNearPlace({required this.place, required this.onChosen});

  final KnownPlace place;
  final ValueChanged<SearchStop> onChosen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return ref
        .watch(stopsNearPlaceProvider(place))
        .when(
          loading: () => const _StopsLoading(),
          error: (_, _) => Row(
            children: [
              Expanded(child: _Note(l10n.searchStopsError)),
              TroskyTextLink(
                prompt: '',
                action: l10n.offlineRetry,
                onPressed: () => ref.invalidate(stopsNearPlaceProvider(place)),
              ),
            ],
          ),
          data: (stops) => stops.isEmpty
              ? _Note(l10n.searchPlaceNoStopsNear(place.name))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Note(l10n.searchPlaceNearestStops(place.name)),
                    for (final stop in stops)
                      _ChoiceRow(
                        icon: TroskyIcons.pinSmall(
                          color: TroskyColors.textSecondary,
                        ),
                        title: stop.name,
                        detail: l10n.searchStopDistanceFrom(
                          formatDistance(l10n, stop.distanceM),
                          place.name,
                        ),
                        onPressed: () =>
                            onChosen(SearchStop(id: stop.id, name: stop.name)),
                      ),
                  ],
                ),
        );
  }
}

/// The main button on a white bar, above the keyboard and the phone's
/// bottom inset.
class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom > 0
        ? TroskySpacing.s12
        : MediaQuery.viewPaddingOf(context).bottom + TroskySpacing.s12;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        border: Border(
          top: BorderSide(color: TroskyColors.border, width: TroskyBorders.w1),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          TroskySpacing.s16,
          TroskySpacing.s12,
          TroskySpacing.s16,
          bottom,
        ),
        child: TroskyButton(
          label: label,
          variant: TroskyButtonVariant.primary,
          onPressed: onPressed,
        ),
      ),
    );
  }
}

/// The white bar of filter pills under the P6 header: 10 × 16 px padding,
/// 8 px apart, a line under it, scrolling sideways when they don't fit.
class PillBar extends StatelessWidget {
  const PillBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        border: Border(
          bottom: BorderSide(
            color: TroskyColors.border,
            width: TroskyBorders.w1,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: TroskySpacing.s16,
          // The pills carry 8 px of touch area above and below themselves.
          vertical: TroskySpacing.s2,
        ),
        child: Row(
          children: [
            for (final (i, child) in children.indexed) ...[
              if (i > 0) const SizedBox(width: TroskySpacing.s8),
              child,
            ],
          ],
        ),
      ),
    );
  }
}
