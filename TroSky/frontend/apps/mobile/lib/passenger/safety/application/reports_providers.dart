import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';

import '../../../app/app_providers.dart';

part 'reports_providers.g.dart';

const int reportsPageSize = 20;

/// The loaded part of "My reports".
@immutable
class ReportsPage {
  const ReportsPage({
    required this.reports,
    required this.total,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<ComplaintResponse> reports;
  final int total;
  final bool loadingMore;
  final bool loadMoreFailed;

  bool get hasMore => reports.length < total;
}

/// The caller's own reports, newest first (`GET /complaints`).
@Riverpod(retry: noRetry)
class MyReports extends _$MyReports {
  @override
  Future<ReportsPage> build() async {
    final result = await ref
        .read(safetyRepositoryProvider)
        .complaints(limit: reportsPageSize);
    return switch (result) {
      Ok(:final value) => ReportsPage(reports: value.items, total: value.total),
      Err(:final failure) => throw failure,
    };
  }

  Future<void> loadMore() async {
    final now = state.value;
    if (now == null || !now.hasMore || now.loadingMore) return;
    state = AsyncData(
      ReportsPage(reports: now.reports, total: now.total, loadingMore: true),
    );
    final result = await ref
        .read(safetyRepositoryProvider)
        .complaints(limit: reportsPageSize, offset: now.reports.length);
    // A refresh meanwhile started over: this page belongs to the old list.
    if (!ref.mounted || !identical(state.value?.reports, now.reports)) return;
    state = AsyncData(switch (result) {
      Ok(:final value) => ReportsPage(
        reports: [...now.reports, ...value.items],
        total: value.total,
      ),
      Err() => ReportsPage(
        reports: now.reports,
        total: now.total,
        loadMoreFailed: true,
      ),
    });
  }
}

/// One report with what support wrote back.
@immutable
class ReportDetails {
  const ReportDetails({required this.report, required this.messages});

  final ComplaintResponse report;

  /// Oldest first; null when they couldn't be read.
  final List<ComplaintMessageResponse>? messages;
}

/// `GET /complaints/{id}` and its messages.
@Riverpod(retry: noRetry)
Future<ReportDetails> reportDetails(Ref ref, String reportId) async {
  final repository = ref.read(safetyRepositoryProvider);
  final (report, messages) = await (
    repository.complaint(reportId),
    repository.complaintMessages(reportId),
  ).wait;
  return switch (report) {
    Ok(:final value) => ReportDetails(
      report: value,
      messages: messages.valueOrNull,
    ),
    Err(:final failure) => throw failure,
  };
}
