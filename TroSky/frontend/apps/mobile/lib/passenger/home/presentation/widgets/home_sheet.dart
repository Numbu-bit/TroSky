import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../../../app/routes.dart';
import '../../../../app/telemetry.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../search/search_prefill.dart';
import '../../application/home_providers.dart';
import 'held_booking_card.dart';

/// Kill switch for Home's "Subscribe your commute" banner: off unless
/// `SUBSCRIBE_PROMO_ENABLED=true`, until subscriptions ship (decision 51).
const bool subscribePromoEnabled = bool.fromEnvironment(
  'SUBSCRIBE_PROMO_ENABLED',
);

/// The draggable white sheet under the Home map (P5): the handle, a
/// booking with seats held (decision 31), "Favourite Routes" with
/// "See all", the route chips (decision 15) and the Subscribe banner
/// (decision 38; it was hidden in Step 21/B2 while it led nowhere).
///
/// Step 21/B3: the sheet became a proper
/// [DraggableScrollableSheet] again — drag the handle up to expand to
/// 86 % of the map area (reveals more favourites + the held-booking
/// card without squeezing), release to snap back to the resting 32 %.
/// The [scrollController] threaded in here binds the sheet's inner
/// scroll to the drag so a swipe starts the drag before it scrolls.
class HomeSheet extends ConsumerWidget {
  const HomeSheet({super.key, this.scrollController});

  /// Scroll controller from the hosting `DraggableScrollableSheet`.
  /// Null in tests / previews that mount the sheet without the
  /// draggable host, in which case the inner list scrolls normally.
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: TroskyColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(TroskyRadii.r20),
        ),
        boxShadow: TroskyShadows.bottomSheet,
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: TroskySpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const TroskySheetHandle(),
            const SizedBox(height: TroskySpacing.s14),
            Expanded(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(
                  TroskySpacing.s16,
                  0,
                  TroskySpacing.s16,
                  TroskySpacing.s8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // A booking with seats held comes first (decision 31).
                    const HeldBookingCard(),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              l10n.homeFavouriteRoutes,
                              style: TroskyTypography.heading15Bold.copyWith(
                                color: TroskyColors.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        Semantics(
                          button: true,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => context.pushNamed(
                              AppRoute.favouriteRoutes.name,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: TroskySpacing.s12,
                              ),
                              child: Text(
                                l10n.homeSeeAll,
                                style: TroskyTypography.body12SemiBold.copyWith(
                                  color: TroskyColors.blue,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: TroskySpacing.s10),
                    const _FavouriteRoutes(),
                    // Subscribe your commute (P5 promo, decision 38). Hidden
                    // until subscriptions are real: it opened a "coming
                    // soon" screen (audit 04, P0 #5; decision 51).
                    if (subscribePromoEnabled) ...[
                      const SizedBox(height: TroskySpacing.s14),
                      TroskyPromoBanner(
                        eyebrow: l10n.homePromoEyebrow,
                        title: l10n.homePromoTitle,
                        body: l10n.homePromoBody,
                        action: l10n.homePromoAction,
                        onPressed: () {
                          ref
                              .read(telemetryProvider)
                              .emit(TelemetryEvent('home_subscribe_tapped'));
                          context.pushNamed(AppRoute.subscribe.name);
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The chips; grey pills while loading; one line when there are none or
/// they failed (with Retry).
class _FavouriteRoutes extends ConsumerWidget {
  const _FavouriteRoutes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final routes = ref.watch(favouriteRoutesProvider);
    final lineStyle = TroskyTypography.body12Regular.copyWith(
      color: TroskyColors.textSecondary,
    );
    return routes.when(
      skipLoadingOnRefresh: false,
      loading: () => Semantics(
        label: l10n.homeFavouritesLoading,
        excludeSemantics: true,
        child: Wrap(
          spacing: TroskySpacing.s8,
          runSpacing: TroskySpacing.s8,
          children: [
            for (final width in const [118.0, 94.0, 124.0, 126.0])
              TroskySkeleton(width: width, height: 36, radius: TroskyRadii.r20),
          ],
        ),
      ),
      error: (_, _) => Row(
        children: [
          Expanded(child: Text(l10n.homeFavouritesError, style: lineStyle)),
          TroskyTextLink(
            prompt: '',
            action: l10n.offlineRetry,
            onPressed: () => ref.invalidate(favouriteRoutesProvider),
          ),
        ],
      ),
      data: (routes) => routes.isEmpty
          ? Text(l10n.homeFavouritesEmpty, style: lineStyle)
          : Wrap(
              spacing: TroskySpacing.s8,
              runSpacing: TroskySpacing.s8,
              children: [
                for (final route in routes)
                  TroskyRouteChip(
                    label: _label(l10n, route),
                    onPressed: () => context.pushNamed(
                      AppRoute.search.name,
                      extra: SearchPrefill.fromFavourite(route),
                    ),
                  ),
              ],
            ),
    );
  }

  /// The passenger's own name for the route, else "Madina → Circle".
  static String _label(AppLocalizations l10n, FavouriteRouteResponse route) {
    final label = route.label?.trim();
    if (label != null && label.isNotEmpty) return label;
    return l10n.homeRoute(route.originStopName, route.destinationStopName);
  }
}
