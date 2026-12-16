// D-10's reads: the assignment and rating DTOs decode what the backend
// sends (backend/app/schemas/driver.py, feedback.py).

import 'package:flutter_test/flutter_test.dart';
import 'package:trosky_api/trosky_api.dart';

void main() {
  Map<String, dynamic> assignment(String vehicleType) => {
    'id': 'a',
    'driver_id': 'd',
    'vehicle_id': 'v',
    'fleet_id': 'f',
    'is_active': true,
    'assigned_at': '2026-09-05T08:00:00Z',
    'vehicle': {
      'id': 'v',
      'registration_number': 'GT 4821-24',
      'vehicle_type': vehicleType,
      'make_model': 'Toyota Hiace',
      'capacity': 14,
      'status': 'approved',
    },
  };

  test('an assignment decodes with its vehicle', () {
    final a = DriverAssignmentResponse.fromJson(assignment('minibus'));
    expect(a.isActive, isTrue);
    expect(a.vehicle?.vehicleType, VehicleType.minibus);
    expect(a.vehicle?.capacity, 14);
  });

  test('a vehicle type added later reads as other', () {
    final a = DriverAssignmentResponse.fromJson(assignment('tuk_tuk'));
    expect(a.vehicle?.vehicleType, VehicleType.other);
  });

  test('the rating summary keeps the per-aspect averages as strings', () {
    final r = DriverRatingSummaryResponse.fromJson({
      'driver_id': 'd',
      'average_score': '4.80',
      'rating_count': 126,
      'safety_average': '4.90',
      'cleanliness_average': null,
    });
    expect(r.safetyAverage, '4.90');
    expect(r.cleanlinessAverage, isNull);
    expect(r.timelinessAverage, isNull);
  });
}
