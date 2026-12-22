// P-27 / Figma P10: Subscribe your commute. Route (the passenger's Home and
// Work places), commute days, a morning and an evening time, and a weekly
// or monthly plan. The backend has no subscriptions yet (gap G14), so in
// live builds the plans show no price and the button says "coming soon".
// See docs/design-decisions.md, 38.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../app/routes.dart';
import '../../../app/telemetry.dart';
import '../../../l10n/app_localizations.dart';
import '../../account/domain/account_args.dart' show favouritesEnabled;
import '../../favourites/application/favourites_providers.dart';
import '../../wallet/presentation/wallet_screen.dart' show formatCurrencyGhs;
import '../application/subscribe_providers.dart';
import '../domain/subscription_offer.dart';

/// "₵260" as drawn: whole cedis lose the ".00", pesewas stay.
String _cedis(String amount) {
  final text = formatCurrencyGhs(amount);
  return text.endsWith('.00') ? text.substring(0, text.length - 3) : text;
}

/// Monday to Saturday, as drawn. `DateTime.monday` is 1.
const List<int> _weekdays = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
];

const List<String> _morningTimes = [
  '05:30',
  '06:00',
  '06:30',
  '07:00',
  '07:15',
  '07:30',
  '08:00',
  '08:30',
];

const List<String> _eveningTimes = [
  '15:30',
  '16:00',
  '16:30',
  '17:00',
  '17:30',
  '18:00',
  '18:30',
  '19:00',
];

class SubscribeScreen extends ConsumerStatefulWidget {
  const SubscribeScreen({super.key});

  @override
  ConsumerState<SubscribeScreen> createState() => _SubscribeScreenState();
}

class _SubscribeScreenState extends ConsumerState<SubscribeScreen> {
  final Set<int> _days = {
    DateTime.monday,
    DateTime.tuesday,
    DateTime.wednesday,
    DateTime.thursday,
    DateTime.friday,
  };
  String _morning = '07:15';
  String _evening = '17:30';
  PlanPeriod _period = PlanPeriod.monthly;

  void _emit(String name, [Map<String, Object?> payload = const {}]) =>
      ref.read(telemetryProvider).emit(TelemetryEvent(name, payload));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _emit('subscribe_opened');
    });
  }

  void _toggleDay(int day) {
    setState(() {
      if (!_days.remove(day)) _days.add(day);
    });
    _emit('subscribe_day_toggled', {
      'day': day,
      'selected': _days.contains(day),
    });
  }

  void _subscribe(SubscriptionPlan plan) {
    _emit('subscribe_submitted', {'plan': plan.period.name});
    // Mock builds only: there is no backend to take the payment yet.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).subscribeDemoDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final offerAsync = ref.watch(subscriptionOfferProvider);
    final offer = offerAsync.value;
    final plan = offer?.plan(_period);
    final canSubscribe = plan != null && _days.isNotEmpty;
    return AnnotatedRegion(
      value: TroskySystemUi.lightIcons,
      child: Scaffold(
        backgroundColor: TroskyColors.background,
        body: Column(
          children: [
            TroskyPageHeader(
              title: l10n.subscribeTitle,
              subtitle: l10n.subscribeSubtitle,
              backLabel: l10n.subscribeBack,
              onBack: () => context.pop(),
            ),
            Expanded(
              child: ListView(
                key: const Key('subscribeList'),
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s14,
                  TroskySpacing.s14,
                  TroskySpacing.s14,
                  TroskySpacing.s20,
                ),
                children: [
                  const _RouteCard(),
                  const SizedBox(height: TroskySpacing.s12),
                  _Card(
                    label: l10n.subscribeDaysLabel,
                    child: _DaysRow(selected: _days, onToggle: _toggleDay),
                  ),
                  const SizedBox(height: TroskySpacing.s12),
                  _Card(
                    label: l10n.subscribeSlotsLabel,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SlotGroup(
                          emoji: '🌅',
                          title: l10n.subscribeMorning,
                          times: _morningTimes,
                          selected: _morning,
                          evening: false,
                          onSelect: (t) {
                            setState(() => _morning = t);
                            _emit('subscribe_slot_selected', {
                              'slot': 'morning',
                              'time': t,
                            });
                          },
                        ),
                        Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: TroskySpacing.s14,
                          ),
                          child: Divider(
                            height: 1,
                            thickness: 1,
                            color: TroskyColors.border,
                          ),
                        ),
                        _SlotGroup(
                          emoji: '🌆',
                          title: l10n.subscribeEvening,
                          times: _eveningTimes,
                          selected: _evening,
                          evening: true,
                          onSelect: (t) {
                            setState(() => _evening = t);
                            _emit('subscribe_slot_selected', {
                              'slot': 'evening',
                              'time': t,
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: TroskySpacing.s12),
                  _Card(
                    label: l10n.subscribePlanLabel,
                    child: Column(
                      children: [
                        for (final period in PlanPeriod.values)
                          _PlanCard(
                            period: period,
                            plan: offer?.plan(period),
                            loading: offerAsync.isLoading,
                            selected: _period == period,
                            onTap: () {
                              setState(() => _period = period);
                              _emit('subscribe_plan_selected', {
                                'plan': period.name,
                              });
                            },
                          ),
                      ],
                    ),
                  ),
                  if (plan != null) ...[
                    const SizedBox(height: TroskySpacing.s12),
                    _SavingsCard(plan: plan),
                  ],
                  const SizedBox(height: TroskySpacing.s12),
                  if (offer == null && !offerAsync.isLoading) ...[
                    Text(
                      l10n.subscribeComingSoonNote,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s12),
                  ],
                  if (plan != null && _days.isEmpty) ...[
                    Text(
                      l10n.subscribePickADay,
                      textAlign: TextAlign.center,
                      style: TroskyTypography.body12Regular.copyWith(
                        color: TroskyColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: TroskySpacing.s12),
                  ],
                  TroskyButton(
                    label: plan == null
                        ? l10n.subscribeComingSoon
                        : switch (plan.period) {
                            PlanPeriod.weekly => l10n.subscribeCtaWeekly(
                              _cedis(plan.price),
                            ),
                            PlanPeriod.monthly => l10n.subscribeCtaMonthly(
                              _cedis(plan.price),
                            ),
                          },
                    variant: TroskyButtonVariant.primary,
                    loading: offerAsync.isLoading,
                    onPressed: canSubscribe ? () => _subscribe(plan) : null,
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

/// A white section card with its small capital label (P10).
class _Card extends StatelessWidget {
  const _Card({required this.label, required this.child});
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        TroskySpacing.s16,
        TroskySpacing.s14,
        TroskySpacing.s16,
        TroskySpacing.s14,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: BorderRadius.circular(TroskyRadii.r20),
        boxShadow: TroskyShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              label,
              style: TroskyTypography.body11BoldLs5.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: TroskySpacing.s10),
          child,
        ],
      ),
    );
  }
}

/// ROUTE: the passenger's saved Home and Work places.
class _RouteCard extends ConsumerWidget {
  const _RouteCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final placesAsync = ref.watch(favouritePlacesProvider);
    final result = placesAsync.value;
    // A failed load is not "no places": say so and offer Retry, so a
    // passenger who saved Home and Work isn't told to set them again.
    final failed =
        !placesAsync.isLoading && (placesAsync.hasError || result is Err);
    final places = switch (result) {
      Ok(:final value) => value,
      _ => const <FavouritePlaceResponse>[],
    };
    String? nameOf(FavouritePlaceKind kind) {
      for (final p in places) {
        if (p.kind == kind) return p.stopName ?? p.label;
      }
      return null;
    }

    Future<void> setPlaces() async {
      ref.read(telemetryProvider).emit(TelemetryEvent('subscribe_set_place'));
      await context.pushNamed(AppRoute.favouriteRoutes.name);
      ref.invalidate(favouritePlacesProvider);
    }

    // Reloading after a failure is still loading, never "Not set yet".
    final loading = placesAsync.isLoading && result is! Ok;
    if (failed) {
      return _Card(
        label: l10n.subscribeRouteLabel,
        child: Row(
          children: [
            Expanded(
              child: Text(
                l10n.subscribePlacesError,
                style: TroskyTypography.body13Regular.copyWith(
                  color: TroskyColors.textSecondary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(favouritePlacesProvider),
              child: Text(l10n.subscribeRetry),
            ),
          ],
        ),
      );
    }
    return _Card(
      label: l10n.subscribeRouteLabel,
      child: Column(
        children: [
          _PlaceRow(
            dot: TroskyColors.green,
            label: l10n.favouritePlaceHome,
            place: nameOf(FavouritePlaceKind.home),
            loading: loading,
            onSet: favouritesEnabled ? setPlaces : null,
          ),
          const SizedBox(height: TroskySpacing.s8),
          _PlaceRow(
            dot: TroskyColors.iconNavy,
            label: l10n.favouritePlaceWork,
            place: nameOf(FavouritePlaceKind.work),
            loading: loading,
            onSet: favouritesEnabled ? setPlaces : null,
          ),
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.dot,
    required this.label,
    required this.place,
    required this.loading,
    required this.onSet,
  });

  final Color dot;
  final String label;
  final String? place;
  final bool loading;
  final VoidCallback? onSet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final missing = place == null && !loading;
    final value = loading
        ? l10n.subscribePlaceLoading
        : place ?? l10n.subscribePlaceNotSet;
    final row = Container(
      constraints: const BoxConstraints(minHeight: 48),
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s12,
        vertical: TroskySpacing.s10,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.background,
        borderRadius: BorderRadius.circular(TroskyRadii.r12),
        border: Border.all(
          color: TroskyColors.border,
          width: TroskyBorders.w1p5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: TroskySpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TroskyTypography.body11Regular.copyWith(
                    color: TroskyColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: TroskyTypography.body13Medium.copyWith(
                    color: missing
                        ? TroskyColors.textSecondary
                        : TroskyColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          if (missing && onSet != null)
            Text(
              l10n.subscribePlaceSet,
              style: TroskyTypography.body12SemiBold.copyWith(
                color: TroskyColors.textBlue,
              ),
            ),
        ],
      ),
    );
    if (!missing || onSet == null) {
      return Semantics(
        label: '$label, $value',
        excludeSemantics: true,
        child: row,
      );
    }
    return Semantics(
      button: true,
      label: '$label, $value, ${l10n.subscribePlaceSet}',
      onTap: onSet,
      excludeSemantics: true,
      child: InkWell(
        onTap: onSet,
        borderRadius: BorderRadius.circular(TroskyRadii.r12),
        child: row,
      ),
    );
  }
}

/// COMMUTE DAYS: Mon to Sat, navy when chosen.
class _DaysRow extends StatelessWidget {
  const _DaysRow({required this.selected, required this.onToggle});
  final Set<int> selected;
  final ValueChanged<int> onToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = {
      DateTime.monday: l10n.subscribeDayMon,
      DateTime.tuesday: l10n.subscribeDayTue,
      DateTime.wednesday: l10n.subscribeDayWed,
      DateTime.thursday: l10n.subscribeDayThu,
      DateTime.friday: l10n.subscribeDayFri,
      DateTime.saturday: l10n.subscribeDaySat,
    };
    return Row(
      children: [
        for (final day in _weekdays) ...[
          if (day != _weekdays.first) const SizedBox(width: TroskySpacing.s6),
          Expanded(
            child: _ToggleChip(
              text: names[day]!,
              selected: selected.contains(day),
              selectedColor: TroskyColors.selectedFill,
              minHeight: 44,
              radius: TroskyRadii.r12,
              textStyle: TroskyTypography.body12Bold,
              fill: true,
              onTap: () => onToggle(day),
            ),
          ),
        ],
      ],
    );
  }
}

/// A chip that is either chosen (filled) or not (grey with a line).
class _ToggleChip extends StatelessWidget {
  const _ToggleChip({
    required this.text,
    required this.selected,
    required this.selectedColor,
    required this.minHeight,
    required this.radius,
    required this.textStyle,
    required this.onTap,
    this.fill = false,
    this.semanticsLabel,
  });

  final bool fill;

  /// What a screen reader says, when [text] alone isn't enough.
  final String? semanticsLabel;
  final String text;
  final bool selected;
  final Color selectedColor;
  final double minHeight;
  final double radius;
  final TextStyle textStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticsLabel ?? text,
      onTap: onTap,
      excludeSemantics: true,
      child: TroskyPressable(
        onTap: onTap,
        // A 48 px touch target around the drawn chip.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Align(
            // Day chips fill their share of the row; time chips hug the time.
            widthFactor: fill ? null : 1,
            child: AnimatedContainer(
              width: fill ? double.infinity : null,
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : TroskyMotion.transition150,
              constraints: BoxConstraints(minHeight: minHeight),
              padding: EdgeInsets.symmetric(
                horizontal: fill ? TroskySpacing.s2 : TroskySpacing.s10,
                vertical: TroskySpacing.s6,
              ),
              // An alignment would stretch a time chip across the row.
              alignment: fill ? Alignment.center : null,
              decoration: BoxDecoration(
                color: selected ? selectedColor : TroskyColors.background,
                borderRadius: BorderRadius.circular(radius),
                border: Border.all(
                  color: selected ? selectedColor : TroskyColors.border,
                  width: TroskyBorders.w1p5,
                ),
              ),
              child: _maybeFit(
                fill,
                Text(
                  text,
                  maxLines: 1,
                  softWrap: false,
                  style: textStyle.copyWith(
                    color: selected
                        ? TroskyColors.white
                        : TroskyColors.textSecondary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Day names shrink to fit their chip on a narrow phone at large text.
Widget _maybeFit(bool fit, Widget child) =>
    fit ? FittedBox(fit: BoxFit.scaleDown, child: child) : child;

/// Morning Departure or Evening Return: the chosen time in a pill, and
/// the times to pick from.
class _SlotGroup extends StatelessWidget {
  const _SlotGroup({
    required this.emoji,
    required this.title,
    required this.times,
    required this.selected,
    required this.evening,
    required this.onSelect,
  });

  final String emoji;
  final String title;
  final List<String> times;
  final String selected;

  /// Evening is drawn in green, morning in navy. The green is the dark
  /// green so white text on it, and it on its tint, reach WCAG AA.
  final bool evening;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final accent = evening ? TroskyColors.greenDark : TroskyColors.selectedFill;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: Text(emoji, style: TroskyTypography.body14Regular),
            ),
            const SizedBox(width: TroskySpacing.s8),
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: TroskyTypography.body12Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: TroskySpacing.s8,
                vertical: TroskySpacing.s2,
              ),
              decoration: BoxDecoration(
                color: evening ? TroskyColors.greenA10 : TroskyColors.navyA08,
                borderRadius: BorderRadius.circular(TroskyRadii.r8),
              ),
              child: Text(
                selected,
                style: TroskyTypography.body12Bold.copyWith(
                  color: evening
                      ? TroskyColors.textGreenOnTint
                      : TroskyColors.iconNavy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: TroskySpacing.s8),
        Wrap(
          spacing: TroskySpacing.s6,
          children: [
            for (final t in times)
              _ToggleChip(
                text: t,
                selected: t == selected,
                selectedColor: accent,
                minHeight: 0,
                radius: TroskyRadii.r10,
                textStyle: TroskyTypography.body12SemiBold,
                semanticsLabel: '$title, $t',
                onTap: () => onSelect(t),
              ),
          ],
        ),
      ],
    );
  }
}

/// A plan with its radio, trips and price. Without an offer (live builds
/// until G14) the price reads "Soon".
class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.period,
    required this.plan,
    required this.loading,
    required this.selected,
    required this.onTap,
  });

  final PlanPeriod period;
  final SubscriptionPlan? plan;
  final bool loading;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (name, days) = switch (period) {
      PlanPeriod.weekly => (l10n.subscribePlanWeekly, plan?.days ?? 5),
      PlanPeriod.monthly => (l10n.subscribePlanMonthly, plan?.days ?? 20),
    };
    final trips = l10n.subscribePlanTrips(days, plan?.tripsPerDay ?? 2);
    final best = period == PlanPeriod.monthly;
    final price = loading
        ? ''
        : plan == null
        ? l10n.subscribePriceSoon
        : _cedis(plan!.price);
    final saving = plan == null
        ? null
        : l10n.subscribePlanSave(_cedis(plan!.saving));
    return Padding(
      padding: const EdgeInsets.only(bottom: TroskySpacing.s8),
      child: Semantics(
        button: true,
        inMutuallyExclusiveGroup: true,
        checked: selected,
        label: [
          name,
          if (best) l10n.subscribeBestValue,
          trips,
          if (price.isNotEmpty) price,
          ?saving,
        ].join(', '),
        onTap: onTap,
        excludeSemantics: true,
        child: TroskyPressable(
          onTap: onTap,
          child: AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : TroskyMotion.transition150,
            padding: const EdgeInsets.symmetric(
              horizontal: TroskySpacing.s14,
              vertical: TroskySpacing.s12,
            ),
            decoration: BoxDecoration(
              color: selected ? TroskyColors.greenA04 : TroskyColors.surface,
              borderRadius: BorderRadius.circular(TroskyRadii.r16),
              border: Border.all(
                color: selected ? TroskyColors.green : TroskyColors.border,
                width: TroskyBorders.w2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? TroskyColors.green
                          : TroskyColors.border,
                      width: TroskyBorders.w2,
                    ),
                  ),
                  child: selected
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            color: TroskyColors.green,
                            shape: BoxShape.circle,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: TroskySpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: TroskySpacing.s6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: TroskyTypography.heading14Bold.copyWith(
                              color: TroskyColors.textPrimary,
                            ),
                          ),
                          if (best)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: TroskySpacing.s6,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: TroskyColors.greenDark,
                                borderRadius: BorderRadius.circular(
                                  TroskyRadii.r4,
                                ),
                              ),
                              child: Text(
                                l10n.subscribeBestValue,
                                style: TroskyTypography.body11Bold.copyWith(
                                  color: TroskyColors.white,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 1),
                      Text(
                        trips,
                        style: TroskyTypography.body12Regular.copyWith(
                          color: TroskyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: TroskySpacing.s8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      price,
                      style:
                          (plan == null
                                  ? TroskyTypography.body13SemiBold
                                  : TroskyTypography.heading20ExtraBold)
                              .copyWith(
                                color: plan == null
                                    ? TroskyColors.textSecondary
                                    : TroskyColors.textPrimary,
                              ),
                    ),
                    if (saving != null)
                      Text(
                        saving,
                        style: TroskyTypography.body12Bold.copyWith(
                          color: TroskyColors.textAmber,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "You save ₵72 this month" under the plans.
class _SavingsCard extends StatelessWidget {
  const _SavingsCard({required this.plan});
  final SubscriptionPlan plan;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final amount = _cedis(plan.saving);
    final title = switch (plan.period) {
      PlanPeriod.weekly => l10n.subscribeSavingsWeek(amount),
      PlanPeriod.monthly => l10n.subscribeSavingsMonth(amount),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: TroskySpacing.s16,
        vertical: TroskySpacing.s14,
      ),
      decoration: BoxDecoration(
        color: TroskyColors.amberA10,
        borderRadius: BorderRadius.circular(TroskyRadii.r16),
        border: Border.all(
          color: TroskyColors.amberA25,
          width: TroskyBorders.w1p5,
        ),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Text('🎉', style: TroskyTypography.body24Regular),
          ),
          const SizedBox(width: TroskySpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TroskyTypography.heading14Bold.copyWith(
                    color: TroskyColors.textPrimary,
                  ),
                ),
                Text(
                  l10n.subscribeSavingsVs,
                  style: TroskyTypography.body12Regular.copyWith(
                    color: TroskyColors.textSecondary,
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
