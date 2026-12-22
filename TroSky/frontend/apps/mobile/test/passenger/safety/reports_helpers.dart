// Support reports for the after-the-trip tests (decision 61): the whole app
// in mock mode with the safety repository replaced.

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/app/feature_flag_providers.dart';
import 'package:mobile/app/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';
import 'package:trosky_core/trosky_core.dart';
import 'package:flutter/material.dart';

import '../home/home_helpers.dart';
import '../trips/trips_helpers.dart';

class FakeReports implements SafetyRepository {
  FakeReports([List<ComplaintResponse>? reports]) : reports = reports ?? [];

  /// Newest first.
  final List<ComplaintResponse> reports;
  final Map<String, List<ComplaintMessageResponse>> replies = {};
  final filed = <FileComplaintRequest>[];

  /// Answers the next calls, whichever they are.
  final failures = <AppFailure>[];
  bool repliesFail = false;

  AppFailure? _next() => failures.isEmpty ? null : failures.removeAt(0);

  @override
  Future<Result<ComplaintResponse>> fileComplaint(
    FileComplaintRequest request,
  ) async {
    filed.add(request);
    if (_next() case final failure?) return Err(failure);
    final report = ComplaintResponse(
      id: 'new',
      category: request.category,
      status: ComplaintStatus.open,
      subject: request.subject,
      description: request.description,
      bookingId: request.bookingId,
      createdAt: DateTime(2026, 10, 15, 10),
    );
    reports.insert(0, report);
    return Ok(report);
  }

  @override
  Future<Result<Paginated<ComplaintResponse>>> complaints({
    int limit = 20,
    int offset = 0,
  }) async {
    if (_next() case final failure?) return Err(failure);
    return Ok(
      Paginated(
        items: reports.skip(offset).take(limit).toList(),
        total: reports.length,
        limit: limit,
        offset: offset,
      ),
    );
  }

  @override
  Future<Result<ComplaintResponse>> complaint(String complaintId) async {
    if (_next() case final failure?) return Err(failure);
    return Ok(reports.firstWhere((r) => r.id == complaintId));
  }

  @override
  Future<Result<List<ComplaintMessageResponse>>> complaintMessages(
    String complaintId,
  ) async => repliesFail
      ? const Err(NetworkFailure())
      : Ok(replies[complaintId] ?? const []);

  /// What was written back, oldest first.
  final written = <String>[];

  @override
  Future<Result<ComplaintMessageResponse>> replyToComplaint(
    String complaintId,
    String body,
  ) async {
    if (_next() case final failure?) return Err(failure);
    written.add(body);
    final reply = ComplaintMessageResponse(
      id: 'mine${written.length}',
      body: body,
      fromSupport: false,
      createdAt: DateTime(2026, 10, 15, 9, 30),
    );
    replies[complaintId] = [...?replies[complaintId], reply];
    return Ok(reply);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ComplaintResponse report(
  String id, {
  String subject = 'Lost item (TS-9PLM)',
  ComplaintStatus status = ComplaintStatus.open,
  String? resolutionNotes,
}) => ComplaintResponse(
  id: id,
  category: ComplaintCategory.other,
  status: status,
  subject: subject,
  description: 'I left a black umbrella under seat 4.',
  resolutionNotes: resolutionNotes,
  createdAt: DateTime(2026, 10, 14, 18, 5),
);

/// A lost umbrella support is looking for, and two reports that are closed.
FakeReports someReports() =>
    FakeReports([
        report('r1', status: ComplaintStatus.inReview),
        report(
          'r2',
          subject: 'Payment or refund (TS-3RFD)',
          status: ComplaintStatus.resolved,
        ),
        report('r3', subject: 'Breakdown', status: ComplaintStatus.dismissed),
      ])
      ..replies['r1'] = [
        ComplaintMessageResponse(
          id: 'm1',
          body:
              'We asked the driver to check the bus. We will write again today.',
          createdAt: DateTime(2026, 10, 14, 19, 20),
        ),
      ];

/// Reporting, rating and [safety] on.
List<Object> afterTripOn(FakeReports safety) => [
  safetyRepositoryProvider.overrideWithValue(safety),
  reportEnabledProvider.overrideWithValue(true),
  rateEnabledProvider.overrideWithValue(true),
];

/// Signed in on Home, then My reports, or the report [id].
Future<void> openReports(
  WidgetTester tester,
  FakeReports safety, {
  String? id,
  Size size = const Size(360, 806),
}) async {
  await openHome(
    tester,
    world: withHistory(),
    size: size,
    overrides: afterTripOn(safety),
  );
  final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
  if (id == null) {
    router.pushNamed(AppRoute.myReports.name);
  } else {
    router.pushNamed(
      AppRoute.reportDetails.name,
      pathParameters: {'reportId': id},
    );
  }
  await tester.pumpAndSettle();
}

/// What the app shares and which links it opens, instead of the phone.
class PhoneCalls {
  PhoneCalls(WidgetTester tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_share, (call) async {
      final arguments = call.arguments as Map;
      if (arguments['text'] case final String text) shared.add(text);
      files.addAll([...?(arguments['paths'] as List?)?.cast<String>()]);
      return 'ok';
    });
    // A shared file is written to the phone's temporary folder first.
    final folder = Directory.systemTemp.createTempSync('trosky_share');
    messenger.setMockMethodCallHandler(_paths, (_) async => folder.path);
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(_share, null)
        ..setMockMethodCallHandler(_paths, null);
      folder.deleteSync(recursive: true);
    });
  }

  static const _share = MethodChannel('dev.fluttercommunity.plus/share');
  static const _paths = MethodChannel('plugins.flutter.io/path_provider');
  final shared = <String>[];

  /// The files' paths.
  final files = <String>[];
}
