import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_core/trosky_core.dart';

/// The time now; tests fix it so "Today, 10:00" doesn't move.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// A failed load fails at once and shows Retry, instead of Riverpod
/// retrying behind a spinner.
Duration? noRetry(int retryCount, Object error) => null;

/// The value, or the failure thrown, for a provider to surface as its
/// error.
T unwrap<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw failure,
};
