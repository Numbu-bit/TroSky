import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_auth/trosky_auth.dart';

import '../data/safety_outbox.dart';

final safetyOutboxProvider = Provider<SafetyOutbox>(
  (ref) => SafetyOutbox(
    account: () => switch (ref.read(sessionControllerProvider).value) {
      SessionAuthenticated(:final user) => user.id,
      _ => null,
    },
  ),
);
