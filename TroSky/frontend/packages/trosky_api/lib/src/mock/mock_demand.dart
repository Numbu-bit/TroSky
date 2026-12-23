import 'package:trosky_core/trosky_core.dart';

import '../dto/demand_dto.dart';
import '../dto/phone_change_dto.dart';
import '../dto/user_dto.dart';
import '../repositories/demand_repository.dart';
import '../repositories/phone_change_repository.dart';
import 'mock_backend.dart';

/// Mock mode: kept in memory; nobody else waits and no seat comes free.
class MockDemandRepository implements DemandRepository {
  MockDemandRepository({this.latency = Duration.zero});

  final Duration latency;
  final List<WaitingListEntryResponse> _waiting = [];
  final List<RouteRequestResponse> _requests = [];
  var _next = 1;

  Future<void> _wait() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
  }

  String _stopName(String id) => MockBackend.stops.entries
      .firstWhere((e) => e.value.id == id, orElse: () => _unknownStop)
      .key;

  static final _unknownStop = MockBackend.stops.entries.first;

  @override
  Future<Result<List<WaitingListEntryResponse>>> waitingList() async {
    await _wait();
    return Ok(List.unmodifiable(_waiting));
  }

  @override
  Future<Result<WaitingListEntryResponse>> joinWaitingList(
    JoinWaitingListRequest request,
  ) async {
    await _wait();
    final day = DateTime.parse('${request.travelDate}T00:00:00Z');
    final after = (request.departureAfter ?? '00:00').split(':');
    final entry = WaitingListEntryResponse(
      id: 'mock-waiting-${_next++}',
      status: WaitingStatus.waiting,
      originStopId: request.originStopId,
      originStopName: _stopName(request.originStopId),
      destinationStopId: request.destinationStopId,
      destinationStopName: _stopName(request.destinationStopId),
      travelDate: request.travelDate,
      wantedFrom: day.add(
        Duration(hours: int.parse(after[0]), minutes: int.parse(after[1])),
      ),
      wantedUntil: day.add(const Duration(hours: 23, minutes: 59)),
      seats: request.seats,
      peopleAhead: 0,
    );
    _waiting.add(entry);
    return Ok(entry);
  }

  @override
  Future<Result<void>> leaveWaitingList(String entryId) async {
    await _wait();
    _waiting.removeWhere((entry) => entry.id == entryId);
    return const Ok(null);
  }

  @override
  Future<Result<List<RouteRequestResponse>>> routeRequests() async {
    await _wait();
    return Ok(List.unmodifiable(_requests));
  }

  @override
  Future<Result<RouteRequestResponse>> requestRoute(
    RouteRequestCreateRequest request,
  ) async {
    await _wait();
    final made = RouteRequestResponse(
      id: 'mock-request-${_next++}',
      originName: request.originName,
      destinationName: request.destinationName,
      status: RouteRequestStatus.open,
      note: request.note,
    );
    _requests.insert(0, made);
    return Ok(made);
  }
}

/// Mock mode doesn't change accounts, as for the email address.
class MockPhoneChangeRepository implements PhoneChangeRepository {
  const MockPhoneChangeRepository();

  static const _failure = UnknownFailure(
    code: 'NOT_IMPLEMENTED',
    message: 'Changing the phone number is not available in mock mode.',
  );

  @override
  Future<Result<PhoneChangeStartedResponse>> start(
    ChangePhoneRequest request,
  ) async => const Err(_failure);

  @override
  Future<Result<UserResponse>> confirm(
    ChangePhoneConfirmRequest request,
  ) async => const Err(_failure);
}
