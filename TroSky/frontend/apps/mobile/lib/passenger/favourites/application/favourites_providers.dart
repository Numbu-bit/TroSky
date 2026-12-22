import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

/// `GET /users/me/favourite-routes` — the user's pinned commute routes
/// (origin → destination pairs), oldest first per backend contract.
final favouritesListProvider =
    FutureProvider<Result<List<FavouriteRouteResponse>>>((ref) {
      ref.watch(_signedInUserId);
      return ref.read(userRepositoryProvider).listFavouriteRoutes();
    });

/// `GET /users/me/favourite-places` — the user's saved places
/// (Home / Work / Custom). Backend sorts newest first by
/// `created_at`; the Places section orders Home → Work → others.
/// Keyed on the signed-in user, so the next account on a shared phone
/// never sees the last one's places (Search shows them to everyone).
final favouritePlacesProvider =
    FutureProvider<Result<List<FavouritePlaceResponse>>>((ref) {
      ref.watch(_signedInUserId);
      return ref.read(userRepositoryProvider).listFavouritePlaces();
    });

final _signedInUserId = Provider<String?>(
  (ref) => switch (ref.watch(sessionControllerProvider).value) {
    SessionAuthenticated(:final user) => user.id,
    _ => null,
  },
);
