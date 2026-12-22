import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

/// Who is signed in. A provider that outlives its screen and holds one
/// person's data watches it, so the next account on the same phone never
/// sees the last one's.
final signedInUserIdProvider = Provider<String?>(
  (ref) => switch (ref.watch(sessionControllerProvider).value) {
    SessionAuthenticated(:final user) => user.id,
    _ => null,
  },
);
