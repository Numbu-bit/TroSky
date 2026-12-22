import 'package:dio/dio.dart';
import 'package:trosky_core/trosky_core.dart';

import '../client/api_client.dart';
import '../dto/demand_dto.dart';

/// Rides the passenger wants and can't have yet.
abstract interface class DemandRepository {
  /// The rides they wait for (`GET /waiting-list`).
  Future<Result<List<WaitingListEntryResponse>>> waitingList();

  /// Waits for seats on a stretch whose vehicles are full. 409
  /// `SEATS_AVAILABLE` when one has room after all, `ALREADY_WAITING`,
  /// `WAITING_LIST_LIMIT`, or `NO_ROUTE` when no route joins the stops.
  Future<Result<WaitingListEntryResponse>> joinWaitingList(
    JoinWaitingListRequest request,
  );

  /// Safe to repeat.
  Future<Result<void>> leaveWaitingList(String entryId);

  /// What they asked for, the newest first (`GET /route-requests/mine`).
  Future<Result<List<RouteRequestResponse>>> routeRequests();

  /// Asks for a ride; asking again for the same one updates its note. 422
  /// `SAME_PLACE`; 429 past 10 a day.
  Future<Result<RouteRequestResponse>> requestRoute(
    RouteRequestCreateRequest request,
  );
}

class LiveDemandRepository implements DemandRepository {
  LiveDemandRepository(this._dio);

  final Dio _dio;

  @override
  Future<Result<List<WaitingListEntryResponse>>> waitingList() => apiCall(
    () => _dio.get<Object?>('/waiting-list'),
    (data) => (data as List)
        .map((item) => WaitingListEntryResponse.fromJson(jsonObject(item)))
        .toList(),
  );

  @override
  Future<Result<WaitingListEntryResponse>> joinWaitingList(
    JoinWaitingListRequest request,
  ) => apiCall(
    () => _dio.post<Object?>('/waiting-list', data: request.toJson()),
    (data) => WaitingListEntryResponse.fromJson(jsonObject(data)),
  );

  @override
  Future<Result<void>> leaveWaitingList(String entryId) =>
      apiCall(() => _dio.delete<Object?>('/waiting-list/$entryId'), (_) {});

  @override
  Future<Result<List<RouteRequestResponse>>> routeRequests() => apiCall(
    () => _dio.get<Object?>('/route-requests/mine'),
    (data) => (data as List)
        .map((item) => RouteRequestResponse.fromJson(jsonObject(item)))
        .toList(),
  );

  @override
  Future<Result<RouteRequestResponse>> requestRoute(
    RouteRequestCreateRequest request,
  ) => apiCall(
    () => _dio.post<Object?>('/route-requests', data: request.toJson()),
    (data) => RouteRequestResponse.fromJson(jsonObject(data)),
  );
}
