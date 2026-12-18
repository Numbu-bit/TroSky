import 'dart:io';

import 'package:fleet_web/app/routes.dart';
import 'package:fleet_web/app/telemetry.dart';
import 'package:fleet_web/common/format.dart';
import 'package:fleet_web/vehicles/seat_layout_editor.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';
import 'package:trosky_auth/trosky_auth.dart';

UserResponse _user(List<String> roles) => UserResponse(
  id: '2f6b1c0e-7d3a-4b8e-9c1a-5e2f7a9b3c41',
  phoneNumber: '+233271234567',
  isActive: true,
  phoneVerified: true,
  emailVerified: false,
  roles: roles,
  createdAt: DateTime.utc(2026),
);

void main() {
  group('the router lets in', () {
    const loading = AsyncLoading<SessionState>();
    const out = AsyncData<SessionState>(SessionUnauthenticated());
    final passenger = AsyncData<SessionState>(
      SessionAuthenticated(_user(['passenger'])),
    );
    final owner = AsyncData<SessionState>(
      SessionAuthenticated(_user(['passenger', 'fleet_owner'])),
    );

    test('nothing while the session starts', () {
      expect(fleetRedirect(loading, '/overview'), '/');
      expect(fleetRedirect(loading, '/'), isNull);
    });

    test('only sign in without a session, wherever the link points', () {
      for (final path in ['/', '/overview', '/vehicles/x', '/company']) {
        expect(fleetRedirect(out, path), '/sign-in', reason: path);
      }
      expect(fleetRedirect(out, '/sign-in'), isNull);
      expect(
        fleetRedirect(
          AsyncError<SessionState>(Exception('x'), StackTrace.empty),
          '/overview',
        ),
        '/sign-in',
      );
    });

    test('only the company page without the fleet owner role', () {
      for (final path in ['/', '/sign-in', '/overview', '/drivers']) {
        expect(fleetRedirect(passenger, path), '/company', reason: path);
      }
      expect(fleetRedirect(passenger, '/company'), isNull);
    });

    test('the console for a fleet owner, never sign in or company', () {
      for (final path in ['/', '/sign-in', '/company']) {
        expect(fleetRedirect(owner, path), '/overview', reason: path);
      }
      for (final path in [
        '/overview',
        '/vehicles',
        '/vehicles/x',
        '/drivers',
      ]) {
        expect(fleetRedirect(owner, path), isNull, reason: path);
      }
    });
  });

  test('money is grouped from the decimal string, never a double', () {
    expect(groupedDecimal('86420.5'), '86,420.50');
    expect(groupedDecimal('0.00'), '0.00');
    expect(groupedDecimal('1234567.891'), '1,234,567.89');
    expect(groupedDecimal('9007199254740993.10'), '9,007,199,254,740,993.10');
    expect(groupedDecimal('4.70', places: 1), '4.7');
    expect(groupedDecimal('12'), '12.00');
    expect(groupedDecimal('abc'), isNull);
    expect(groupedDecimal('1e5'), isNull);
  });

  group('seat layout', () {
    test('a new 14-seat minibus starts as 5 rows of 3, the driver free', () {
      final start = startingPlaces(capacity: 14, type: VehicleType.minibus);
      expect((start.rows, start.columns), (5, 3));
      expect(start.places, hasLength(14));
      final seats = seatsFrom(start.places, rows: 5, columns: 3);
      expect(seats.first.seatNumber, '1');
      expect(seats.last.seatNumber, '14');
      expect(seats.first.seatType, SeatType.window);
    });

    test('seats are numbered across each row, front to back', () {
      final seats = seatsFrom(
        {
          (2, 1): SeatType.standard,
          (1, 3): SeatType.vip,
          (1, 1): SeatType.aisle,
        },
        rows: 2,
        columns: 3,
      );
      expect(
        [for (final s in seats) (s.seatNumber, s.rowNumber, s.columnNumber)],
        [('1', 1, 1), ('2', 1, 3), ('3', 2, 1)],
      );
    });

    test('a saved layout comes back as it was', () {
      final layout = SeatLayoutResponse(
        id: '1a700000-4a1e-4000-8000-000000000001',
        vehicleId: 'c1a2b3d4-0001-4e5f-8a9b-0c1d2e3f4a01',
        rows: 2,
        columns: 2,
        totalSeats: 2,
        seats: const [
          SeatResponse(
            id: '5ea70000-4a1e-4000-8000-000000000001',
            seatNumber: '1',
            rowNumber: 1,
            columnNumber: 2,
            seatType: SeatType.window,
            isActive: true,
          ),
          SeatResponse(
            id: '5ea70000-4a1e-4000-8000-000000000002',
            seatNumber: '2',
            rowNumber: 2,
            columnNumber: 1,
            seatType: SeatType.standard,
            isActive: false,
          ),
        ],
      );
      final start = startingPlaces(
        capacity: 14,
        type: VehicleType.minibus,
        layout: layout,
      );
      expect(start.places, {(1, 2): SeatType.window});
    });
  });

  test('every event the app emits is in the telemetry schema', () {
    final emitted = RegExp(r"TelemetryEvent\(\s*'([a-z_]+)'");
    final names = <String>{
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final m in emitted.allMatches(file.readAsStringSync()))
            m.group(1)!,
    };
    expect(names, isNotEmpty);
    expect(
      telemetrySchemaForTest.keys.toSet().containsAll(names),
      isTrue,
      reason: names.difference(telemetrySchemaForTest.keys.toSet()).join(),
    );
  });

  test('telemetry drops names, phones and long values', () {
    final event = TelemetryEvent('fleet_vehicle_added', {
      'type': 'minibus',
      'phone': '+233201234567',
      'driver_name': 'Kofi',
    });
    expect(event.sanitised, {'type': 'minibus'});
    expect(
      TelemetryEvent('fleet_retry', {'screen': 'x' * 65}).sanitised,
      isEmpty,
    );
    expect(TelemetryEvent('not_in_schema').sanitised, isNull);
  });
}
