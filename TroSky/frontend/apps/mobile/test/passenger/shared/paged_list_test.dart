// "Show more" on long lists (decision 64).

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/l10n/app_localizations.dart';
import 'package:mobile/passenger/notifications/application/notifications_providers.dart';
import 'package:mobile/passenger/shared/paged_list.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

/// [total] notifications, newest first, `n0` the newest.
class _Repo implements NotificationRepository {
  _Repo(this.total);

  int total;
  int newer = 0;
  bool fails = false;
  final calls = <(int limit, int offset)>[];

  @override
  Future<Result<Paginated<NotificationResponse>>> list({
    bool unreadOnly = false,
    int limit = 20,
    int offset = 0,
  }) async {
    calls.add((limit, offset));
    if (fails) return const Err(NetworkFailure());
    final ids = [
      for (var i = 0; i < newer; i++) 'new$i',
      for (var i = 0; i < total; i++) 'n$i',
    ];
    return Ok(
      Paginated(
        items: [
          for (final id in ids.skip(offset).take(limit))
            NotificationResponse(
              id: id,
              category: NotificationCategory.values.first,
              title: id,
              body: '',
              isRead: true,
              createdAt: DateTime.utc(2026, 12, 22),
            ),
        ],
        total: ids.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Repo repo;
  late ProviderContainer container;

  void open(int total) {
    repo = _Repo(total);
    container = ProviderContainer(
      overrides: [notificationRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(notificationsInboxProvider, (_, _) {});
  }

  Future<List<String>> ids() async =>
      switch (await container.read(notificationsInboxProvider.future)) {
        Ok(:final value) => [for (final n in value.items) n.id],
        Err() => fail('no list'),
      };
  NotificationsInbox inbox() =>
      container.read(notificationsInboxProvider.notifier);

  test('reads page after page until the end', () async {
    open(45);
    expect(await ids(), hasLength(20));
    expect(inbox().hasMore, isTrue);
    expect(await inbox().loadMore(), isTrue);
    expect(await inbox().loadMore(), isTrue);
    expect((await ids()).last, 'n44');
    expect(await ids(), hasLength(45));
    expect(inbox().hasMore, isFalse);
    expect(repo.calls, [(20, 0), (20, 20), (20, 40)]);
  });

  test('a new notification meanwhile repeats no row', () async {
    open(45);
    await ids();
    repo.newer = 1;
    await inbox().loadMore();
    final all = await ids();
    expect(all.toSet(), hasLength(all.length));
    expect(all.last, 'n38');
  });

  test('a failed page keeps the rows and can be tried again', () async {
    open(30);
    await ids();
    repo.fails = true;
    expect(await inbox().loadMore(), isFalse);
    expect(await ids(), hasLength(20));
    repo.fails = false;
    expect(await inbox().loadMore(), isTrue);
    expect(await ids(), hasLength(30));
  });

  test('a refresh keeps as many rows as were shown', () async {
    open(45);
    await ids();
    await inbox().loadMore();
    container.invalidate(notificationsInboxProvider);
    expect(await ids(), hasLength(40));
    expect(repo.calls.last, (40, 0));
  });

  testWidgets('the button says when a page fails', (tester) async {
    var ok = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ShowMoreButton(onMore: () async => ok)),
      ),
    );
    await tester.tap(find.text('Show more'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load more."), findsOneWidget);
    ok = true;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load more."), findsNothing);
    expect(find.text('Show more'), findsOneWidget);
  });
}
