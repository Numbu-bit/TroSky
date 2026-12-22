// POST /auth/logout gives up after logoutTimeout and is cancelled, so a
// logout held behind a waking server never goes out later (with the next
// sign-in's token).

import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

/// Holds every request until [release], as the server-wake queue does.
class _HoldUntilAwake extends Interceptor {
  final _awake = Completer<void>();

  void release() => _awake.complete();

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    await _awake.future;
    handler.next(options);
  }
}

void main() {
  test('a logout held past the timeout is cancelled, never sent', () async {
    final adapter = FakeAdapter((_) async => const FakeReply(204));
    final wake = _HoldUntilAwake();
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter
      ..interceptors.add(wake);

    final watch = Stopwatch()..start();
    final result = await LiveAuthRepository(dio).logout();
    expect(watch.elapsed, lessThan(logoutTimeout + const Duration(seconds: 2)));
    expect(result, isA<Err<void>>());

    // The server wakes afterwards: nothing goes out.
    wake.release();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(adapter.requests, isEmpty);
  });

  test('an answered logout is Ok', () async {
    final adapter = FakeAdapter((_) async => const FakeReply(204));
    final dio = Dio(BaseOptions(baseUrl: 'https://api.test/api/v1'))
      ..httpClientAdapter = adapter;

    expect(await LiveAuthRepository(dio).logout(), isA<Ok<void>>());
    expect(adapter.requests.single.path, '/auth/logout');
  });
}
