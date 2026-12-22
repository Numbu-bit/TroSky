// Analytics for the fleet web app: the same contract as the mobile app's
// (apps/mobile/lib/app/telemetry.dart). Only events listed in
// [_telemetrySchema] leave the app, with only their listed keys, and only
// bounded scalars. No phone number, name, registration number, file name
// or position is ever a value: `reason` is an error code, `type` an enum.

import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'telemetry.g.dart';

class TelemetryEvent {
  TelemetryEvent(this.name, [Map<String, Object?>? params])
    : params = Map.unmodifiable(params ?? const <String, Object?>{});

  final String name;
  final Map<String, Object?> params;

  /// The payload safe to send, or null when [name] isn't in the schema.
  Map<String, Object?>? get sanitised {
    final allowed = _telemetrySchema[name];
    if (allowed == null) {
      assert(() {
        developer.log(
          'dropped',
          name: 'trosky.telemetry.rejected',
          error: name,
        );
        return true;
      }());
      return null;
    }
    final clean = <String, Object?>{};
    for (final MapEntry(:key, :value) in params.entries) {
      if (!allowed.contains(key) ||
          _bannedKeys.hasMatch(key) ||
          !_isSafeValue(value)) {
        assert(() {
          developer.log(
            'dropped key',
            name: 'trosky.telemetry.rejected',
            error: '$name/$key',
          );
          return true;
        }());
        continue;
      }
      clean[key] = value;
    }
    return Map.unmodifiable(clean);
  }

  static final RegExp _bannedKeys = RegExp(
    r'token|phone|email|lat|lng|coord|address|password|otp|secret|name|file',
    caseSensitive: false,
  );

  static bool _isSafeValue(Object? value) => switch (value) {
    null || bool() => true,
    int() => value >= -999999 && value <= 999999,
    double() => value.isFinite && value >= -999999 && value <= 999999,
    String() => value.length <= 64,
    _ => false,
  };
}

abstract interface class TelemetryService {
  void emit(TelemetryEvent event);
}

/// Dev sink: `dart:developer` under "trosky.telemetry".
class ConsoleTelemetryService implements TelemetryService {
  const ConsoleTelemetryService();

  @override
  void emit(TelemetryEvent event) {
    final payload = event.sanitised;
    if (payload == null) return;
    developer.log('${event.name} $payload', name: 'trosky.telemetry');
  }
}

@Riverpod(keepAlive: true)
TelemetryService telemetry(Ref ref) => const ConsoleTelemetryService();

/// Every event the fleet web app may emit, with its allowed keys.
const Map<String, Set<String>> _telemetrySchema = {
  // Sign in and the company (F-01, F-02)
  'fleet_sign_in_submitted': {},
  'fleet_sign_in_failed': {'reason'},
  'fleet_signed_out': {},
  'fleet_code_requested': {'for'},
  'fleet_code_sign_in_submitted': {},
  'fleet_code_sign_in_failed': {'reason'},
  'fleet_reset_completed': {},
  'fleet_reset_failed': {'reason'},
  'fleet_idle_warned': {},
  'fleet_idle_signed_out': {},
  // Account security (F-12)
  'fleet_credential_changed': {},
  'fleet_credential_change_failed': {'reason'},
  'fleet_devices_signed_out': {'count', 'all', 'failed'},
  'fleet_company_created': {},
  'fleet_company_failed': {'reason'},
  // Fleets (F-03)
  'fleet_created': {},
  'fleet_create_failed': {'reason'},
  'fleet_switched': {},
  'fleet_edited': {},
  'fleet_edit_failed': {'reason'},
  // Overview and live trips (F-04, F-09)
  'fleet_overview_opened': {},
  'fleet_live_refreshed': {'count'},
  // Vehicles (F-05)
  'fleet_vehicles_opened': {},
  'fleet_vehicle_opened': {},
  'fleet_vehicle_added': {'type'},
  'fleet_vehicle_add_failed': {'reason'},
  'fleet_vehicle_edited': {},
  'fleet_vehicle_edit_failed': {'reason'},
  // Lists: a filter used, a file saved
  'fleet_list_filtered': {'list', 'by'},
  'fleet_exported': {'list', 'rows', 'saved'},
  // Documents (F-06)
  'fleet_document_uploaded': {'type'},
  'fleet_document_upload_failed': {'reason'},
  'fleet_document_viewed': {'type'},
  // Seat layout (F-07)
  'fleet_seat_layout_saved': {'seats'},
  'fleet_seat_layout_failed': {'reason'},
  // Drivers (F-08)
  'fleet_drivers_opened': {},
  'fleet_driver_lookup': {'found'},
  'fleet_driver_assigned': {},
  'fleet_driver_assign_failed': {'reason'},
  'fleet_driver_unassigned': {},
  // Any screen's Retry
  'fleet_retry': {'screen'},

  'fleet_earnings_opened': {},
  'fleet_alerts_opened': {'count', 'urgent'},
  'fleet_account_opened': {'from'},
  'fleet_alerts_refreshed': {},
  'fleet_alert_opened': {'level'},
};

@visibleForTesting
Map<String, Set<String>> get telemetrySchemaForTest => _telemetrySchema;
