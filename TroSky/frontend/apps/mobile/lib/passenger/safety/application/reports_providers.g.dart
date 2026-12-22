// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reports_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// The caller's own reports, newest first (`GET /complaints`).

@ProviderFor(MyReports)
final myReportsProvider = MyReportsProvider._();

/// The caller's own reports, newest first (`GET /complaints`).
final class MyReportsProvider
    extends $AsyncNotifierProvider<MyReports, ReportsPage> {
  /// The caller's own reports, newest first (`GET /complaints`).
  MyReportsProvider._()
    : super(
        from: null,
        argument: null,
        retry: noRetry,
        name: r'myReportsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$myReportsHash();

  @$internal
  @override
  MyReports create() => MyReports();
}

String _$myReportsHash() => r'e584c37d9b94cc1208ab2dc8d96911be461aae91';

/// The caller's own reports, newest first (`GET /complaints`).

abstract class _$MyReports extends $AsyncNotifier<ReportsPage> {
  FutureOr<ReportsPage> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<ReportsPage>, ReportsPage>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<ReportsPage>, ReportsPage>,
              AsyncValue<ReportsPage>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// `GET /complaints/{id}` and its messages.

@ProviderFor(reportDetails)
final reportDetailsProvider = ReportDetailsFamily._();

/// `GET /complaints/{id}` and its messages.

final class ReportDetailsProvider
    extends
        $FunctionalProvider<
          AsyncValue<ReportDetails>,
          ReportDetails,
          FutureOr<ReportDetails>
        >
    with $FutureModifier<ReportDetails>, $FutureProvider<ReportDetails> {
  /// `GET /complaints/{id}` and its messages.
  ReportDetailsProvider._({
    required ReportDetailsFamily super.from,
    required String super.argument,
  }) : super(
         retry: noRetry,
         name: r'reportDetailsProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$reportDetailsHash();

  @override
  String toString() {
    return r'reportDetailsProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ReportDetails> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ReportDetails> create(Ref ref) {
    final argument = this.argument as String;
    return reportDetails(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is ReportDetailsProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$reportDetailsHash() => r'6377a0ed69378d71f62e6a0156b7fc771d144260';

/// `GET /complaints/{id}` and its messages.

final class ReportDetailsFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ReportDetails>, String> {
  ReportDetailsFamily._()
    : super(
        retry: noRetry,
        name: r'reportDetailsProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// `GET /complaints/{id}` and its messages.

  ReportDetailsProvider call(String reportId) =>
      ReportDetailsProvider._(argument: reportId, from: this);

  @override
  String toString() => r'reportDetailsProvider';
}
