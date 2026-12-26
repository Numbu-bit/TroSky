import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_core/trosky_core.dart';

import 'support/fake_adapter.dart';

final _env = Env.parse(
  apiBaseUrl: 'http://api.test/api/v1',
  wsBaseUrl: 'ws://api.test/api/v1',
  apiMode: 'live',
  deployEnv: 'dev',
);

class _Tokens implements SessionTokens {
  _Tokens([this.accessToken]);

  @override
  String? accessToken;

  @override
  Future<Result<String>> refresh() async =>
      const Err(UnauthorizedFailure(code: 'UNAUTHORIZED', message: 'no'));
}

const _fleet = '9a2c5e7b-1d4f-4b6a-8c3e-7f0d2b4a6c8e';
const _vehicle = 'c1a2b3d4-0001-4e5f-8a9b-0c1d2e3f4a01';

void main() {
  group('live', () {
    late FakeAdapter adapter;
    late LiveFleetRepository repo;
    Object? reply;
    var status = 200;

    setUp(() {
      reply = null;
      status = 200;
      adapter = FakeAdapter((_) async => FakeReply(status, reply));
      repo = LiveFleetRepository(
        createApiClient(env: _env, tokens: _Tokens.new, adapter: adapter),
      );
    });

    RequestOptions last() => adapter.requests.last;

    test('an id that is not a UUID never reaches a path', () {
      expect(() => repo.getFleet('../users/me'), throwsArgumentError);
      expect(() => repo.getVehicle('x/../../admin'), throwsArgumentError);
      expect(
        () => repo.unassignDriver(_vehicle, 'not-a-uuid'),
        throwsArgumentError,
      );
      expect(adapter.requests, isEmpty);
    });

    test('driver lookup sends the phone as an encoded query', () async {
      status = 404;
      reply = errorBody('NOT_FOUND');
      final result = await repo.lookupDriver('024 123/4567&x=1');
      expect(result.failureOrNull?.code, 'NOT_FOUND');
      expect(last().path, '/fleets/driver-lookup');
      expect(last().queryParameters, {'phone': '024 123/4567&x=1'});
      expect(last().uri.toString(), isNot(contains('&x=1')));
    });

    test('analytics keeps money and the rating as sent', () async {
      reply = {
        'vehicle_count': 4,
        'total_trips': 1248,
        'completed_trips': 1196,
        'total_revenue': '86420.50',
        'average_rating': '4.70',
        'rating_count': 912,
      };
      final summary = (await repo.fleetAnalytics(_fleet)).valueOrNull!;
      expect(summary.totalRevenue, '86420.50');
      expect(summary.averageRating, '4.70');
      expect(last().path, '/fleets/$_fleet/analytics');
    });

    test('a seat layout is sent in snake_case', () async {
      reply = {
        'id': '1a700000-4a1e-4000-8000-000000000001',
        'vehicle_id': _vehicle,
        'name': null,
        'rows': 1,
        'columns': 2,
        'total_seats': 1,
        'seats': [
          {
            'id': '5ea70000-4a1e-4000-8000-000000000001',
            'seat_number': '1',
            'row_number': 1,
            'column_number': 2,
            'seat_type': 'window',
            'is_active': true,
          },
        ],
      };
      final result = await repo.setSeatLayout(
        _vehicle,
        const SeatLayoutRequest(
          rows: 1,
          columns: 2,
          seats: [
            SeatInput(
              seatNumber: '1',
              rowNumber: 1,
              columnNumber: 2,
              seatType: SeatType.window,
            ),
          ],
        ),
      );
      expect(result.valueOrNull!.seats.single.seatType, SeatType.window);
      expect(last().method, 'PUT');
      expect(last().data, {
        'rows': 1,
        'columns': 2,
        'seats': [
          {
            'seat_number': '1',
            'row_number': 1,
            'column_number': 2,
            'seat_type': 'window',
          },
        ],
      });
    });

    test('a document goes up as a form with its type and date', () async {
      reply = {
        'id': 'd0c00001-4a1e-4000-8000-000000000001',
        'document_type': 'roadworthiness_certificate',
        'status': 'pending',
        'original_filename': 'r.pdf',
        'mime_type': 'application/pdf',
        'file_size_bytes': 3,
        'expiry_date': '2027-01-15',
        'rejection_reason': null,
        'created_at': '2026-12-15T10:00:00Z',
      };
      final result = await repo.uploadVehicleDocument(
        _vehicle,
        documentType: DocumentType.roadworthinessCertificate,
        bytes: const [1, 2, 3],
        filename: 'r.pdf',
        contentType: 'application/pdf',
        expiryDate: DateTime(2027, 1, 15),
      );
      expect(result.isOk, isTrue);
      final form = last().data as FormData;
      expect(Map.fromEntries(form.fields), {
        'document_type': 'roadworthiness_certificate',
        'expiry_date': '2027-01-15',
      });
      expect(form.files.single.value.filename, 'r.pdf');
    });

    test('assigning answers 204 with no body', () async {
      status = 204;
      final result = await repo.assignDriver(
        _vehicle,
        '5a1e9c37-2d4b-4c8f-9e60-1b7d3f2a8c94',
      );
      expect(result.isOk, isTrue);
      expect(last().data, {
        'driver_id': '5a1e9c37-2d4b-4c8f-9e60-1b7d3f2a8c94',
      });
    });

    test('a download link never shows in toString', () {
      const link = DocumentDownloadUrlResponse(
        downloadUrl: 'https://s3.example/doc?X-Amz-Signature=secret',
        expiresInSeconds: 300,
      );
      expect(link.toString(), isNot(contains('secret')));
    });
  });

  group('mock', () {
    late MockBackend backend;
    late _Tokens tokens;
    late MockFleetRepository repo;

    String signIn(String phone) => backend
        .login(
          LoginRequest(identifier: phone, password: MockBackend.seedPassword),
        )
        .valueOrNull!
        .accessToken;

    setUp(() {
      backend = MockBackend(platformFeePerSeat: '0.50');
      tokens = _Tokens(signIn(MockBackend.fleetOwnerPhone));
      repo = MockFleetRepository(backend, tokens: () => tokens);
    });

    test("the seeded owner's company, fleet and vehicles", () async {
      expect(
        (await repo.getOwner()).valueOrNull!.businessName,
        'Asante Transport Ltd',
      );
      final fleets = (await repo.listFleets()).valueOrNull!;
      expect(fleets.single.id, _fleet);
      expect((await repo.listVehicles(_fleet)).valueOrNull, hasLength(4));
      expect((await repo.fleetAnalytics(_fleet)).valueOrNull!.vehicleCount, 4);
      expect((await repo.liveTrips(_fleet)).valueOrNull, hasLength(2));
      final drivers = (await repo.fleetDrivers(_fleet)).valueOrNull!;
      expect(drivers.single.fullName, 'Kofi Boateng');
    });

    test('a passenger is refused, until they register as an owner', () async {
      tokens.accessToken = signIn(MockBackend.passengerPhone);
      expect((await repo.listFleets()).failureOrNull?.code, 'FORBIDDEN');

      final owner = await repo.registerOwner(
        const FleetOwnerRegisterRequest(businessName: 'Mensah Shuttles'),
      );
      expect(owner.valueOrNull!.status, ApprovalStatus.pending);
      expect((await repo.listFleets()).valueOrNull, isEmpty);

      // Another owner's fleet and vehicle don't exist for them.
      expect((await repo.getFleet(_fleet)).failureOrNull?.code, 'NOT_FOUND');
      expect(
        (await repo.getVehicle(_vehicle)).failureOrNull?.code,
        'NOT_FOUND',
      );
      expect(
        (await repo.assignDriver(
          _vehicle,
          '5a1e9c37-2d4b-4c8f-9e60-1b7d3f2a8c94',
        )).failureOrNull?.code,
        'NOT_FOUND',
      );
    });

    test('no sign-in is 401', () async {
      tokens.accessToken = null;
      expect((await repo.listFleets()).failureOrNull?.code, 'UNAUTHORIZED');
    });

    test('a registration number already used is refused', () async {
      final result = await repo.createVehicle(
        _fleet,
        const VehicleCreateRequest(
          registrationNumber: ' gr 4821-22 ',
          vehicleType: VehicleType.minibus,
          capacity: 14,
        ),
      );
      expect(result.failureOrNull?.code, 'VEHICLE_ALREADY_REGISTERED');

      final added = await repo.createVehicle(
        _fleet,
        const VehicleCreateRequest(
          registrationNumber: ' gt 2207-24 ',
          vehicleType: VehicleType.minibus,
          capacity: 14,
        ),
      );
      expect(added.valueOrNull!.registrationNumber, 'GT 2207-24');
      expect(added.valueOrNull!.status, ApprovalStatus.pending);
    });

    test('a layout bigger than the vehicle is refused', () async {
      final seats = [
        for (var i = 1; i <= 15; i++)
          SeatInput(seatNumber: '$i', rowNumber: i, columnNumber: 1),
      ];
      final result = await repo.setSeatLayout(
        _vehicle,
        SeatLayoutRequest(rows: 15, columns: 1, seats: seats),
      );
      expect(result.failureOrNull?.code, 'SEAT_LAYOUT_EXCEEDS_CAPACITY');
    });

    test('finding a driver by phone masks the number', () async {
      final found = (await repo.lookupDriver('020 123 4567')).valueOrNull!;
      expect(found.fullName, 'Kofi Boateng');
      expect(found.phoneNumber, '+23320•••4567');
      expect(
        (await repo.lookupDriver('024 123 4567')).failureOrNull?.code,
        'NOT_FOUND',
      );
      expect(
        (await repo.lookupDriver('12')).failureOrNull?.code,
        'VALIDATION_ERROR',
      );
    });

    test('assign, assign again, unassign', () async {
      const second = 'c1a2b3d4-0002-4e5f-8a9b-0c1d2e3f4a02';
      final driver = (await repo.lookupDriver('0201234567')).valueOrNull!;
      expect((await repo.assignDriver(second, driver.driverId)).isOk, isTrue);
      expect(
        (await repo.assignDriver(second, driver.driverId)).failureOrNull?.code,
        'CONFLICT',
      );
      final drivers = (await repo.fleetDrivers(_fleet)).valueOrNull!;
      expect(drivers.single.vehicles, hasLength(2));
      expect((await repo.unassignDriver(second, driver.driverId)).isOk, isTrue);
      expect(
        (await repo.unassignDriver(
          second,
          driver.driverId,
        )).failureOrNull?.code,
        'NOT_FOUND',
      );
    });

    test('documents: list, upload, and the file rules', () async {
      expect(
        (await repo.listVehicleDocuments(_vehicle)).valueOrNull,
        hasLength(2),
      );
      final bad = await repo.uploadVehicleDocument(
        _vehicle,
        documentType: DocumentType.vehicleInsurance,
        bytes: const [1],
        filename: 'x.exe',
        contentType: 'application/x-msdownload',
      );
      expect(bad.failureOrNull?.code, 'VALIDATION_ERROR');
      final good = await repo.uploadVehicleDocument(
        _vehicle,
        documentType: DocumentType.vehicleRegistration,
        bytes: const [1, 2],
        filename: 'reg.pdf',
        contentType: 'application/pdf',
      );
      expect(good.valueOrNull!.status, DocumentStatus.pending);
      expect(
        (await repo.listVehicleDocuments(_vehicle)).valueOrNull,
        hasLength(3),
      );
    });
  });
}
