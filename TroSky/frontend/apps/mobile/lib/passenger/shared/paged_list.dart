import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:trosky_ui/trosky_ui.dart';

import '../../app/signed_in_user.dart';
import '../../l10n/app_localizations.dart';

/// A list the server gives a page at a time. A refresh reads as many rows
/// again as were on screen (up to [maxPage]), so the list doesn't shrink
/// under the reader.
abstract class PagedNotifier<T> extends AsyncNotifier<Result<Paginated<T>>> {
  /// The most rows the backend gives in one answer.
  static const int maxPage = 100;

  int get pageSize;
  Future<Result<Paginated<T>>> fetch({required int limit, required int offset});
  String idOf(T item);

  /// Rows asked for so far: the next page starts here.
  int _read = 0;
  String? _account;

  @override
  Future<Result<Paginated<T>>> build() async {
    final account = ref.watch(signedInUserIdProvider);
    if (account != _account) _read = 0;
    _account = account;
    final limit = math.min(math.max(_read, pageSize), maxPage);
    final result = await fetch(limit: limit, offset: 0);
    if (result case Ok(:final value)) _read = value.items.length;
    return result;
  }

  bool get hasMore => switch (state.value) {
    Ok(:final value) => _read < value.total,
    _ => false,
  };

  /// Adds the next page. False when it couldn't be loaded.
  Future<bool> loadMore() async {
    final before = state.value;
    if (before is! Ok<Paginated<T>> || !hasMore) return true;
    final current = before.value;
    final result = await fetch(limit: pageSize, offset: _read);
    // A refresh meanwhile started over: this page belongs to the old list.
    if (!ref.mounted || !identical(state.value, before)) return true;
    if (result is! Ok<Paginated<T>>) return false;
    final page = result.value;
    // New rows push the old ones down, so a page can repeat some.
    final seen = {for (final item in current.items) idOf(item)};
    _read += page.items.length;
    state = AsyncData(
      Ok(
        Paginated(
          items: [
            ...current.items,
            ...page.items.where((item) => !seen.contains(idOf(item))),
          ],
          // An empty page is the end, whatever the count says.
          total: page.items.isEmpty ? _read : page.total,
          limit: current.limit,
          offset: 0,
        ),
      ),
    );
    return true;
  }
}

/// "Show more" under a paged list; says so when a page fails.
class ShowMoreButton extends StatefulWidget {
  const ShowMoreButton({super.key, required this.onMore});

  /// Loads the next page; false when it failed.
  final Future<bool> Function() onMore;

  @override
  State<ShowMoreButton> createState() => _ShowMoreButtonState();
}

class _ShowMoreButtonState extends State<ShowMoreButton> {
  bool _loading = false;
  bool _failed = false;

  Future<void> _more() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final ok = await widget.onMore();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        if (_failed)
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.pagedMoreFailed,
              textAlign: TextAlign.center,
              style: TroskyTypography.body12Regular.copyWith(
                color: TroskyColors.textSecondary,
              ),
            ),
          ),
        Center(
          child: TextButton(
            onPressed: _loading ? null : _more,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: _loading
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_failed ? l10n.offlineRetry : l10n.pagedShowMore),
          ),
        ),
      ],
    );
  }
}
