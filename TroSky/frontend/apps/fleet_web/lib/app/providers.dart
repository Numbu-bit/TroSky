import 'package:trosky_core/trosky_core.dart';

/// A failed load fails at once and shows Retry, instead of Riverpod
/// retrying behind a spinner.
Duration? noRetry(int retryCount, Object error) => null;

/// The value, or the failure thrown, for a provider to surface as its
/// error.
T unwrap<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw failure,
};
