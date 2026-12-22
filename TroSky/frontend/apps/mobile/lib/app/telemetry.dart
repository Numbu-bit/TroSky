// Analytics emission boundary for the passenger app. Introduced Step
// 16, hardened for C5 of the 21 Nov 2026 pre-launch audit.
//
// The schema in [_telemetrySchema] is the contract between emit sites
// and the sink: every event name that leaves the app is listed here,
// and every payload key the sanitiser will carry is listed next to it.
// Events outside the schema are dropped entirely. Keys outside the
// schema for a known event are dropped. Values that are not bounded
// scalars are dropped. The dropped data never reaches a sink, is never
// printed with its rejected value, and is only surfaced by a debug-mode
// `assert` message that names the event and the offending key — never
// the rejected value.
//
// Legacy substring-key filter kept as a defence-in-depth fallback for a
// future call site that bypasses the schema. It is not sufficient on
// its own — innocent keys like `user_id` can carry PII and safe keys
// like `platform` get stripped by regex. Adding a new event is the
// correct way to extend coverage, not loosening the filter.

import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'telemetry.g.dart';

/// One analytics event: a snake_case name + a map of scalar params.
/// Consumers call [sanitised] to get the payload that is safe to emit
/// (which may be null when the event is not in [_telemetrySchema]).
class TelemetryEvent {
  TelemetryEvent(this.name, [Map<String, Object?>? params])
    : params = Map.unmodifiable(params ?? const <String, Object?>{});

  final String name;
  final Map<String, Object?> params;

  /// The payload safe to hand to a sink, or null when [name] is not in
  /// the schema. Call sites MUST check for null before emitting.
  ///
  /// Guarantees for a non-null return:
  ///  - name is in [_telemetrySchema].
  ///  - every key is in that event's allow-list.
  ///  - every value is a bounded scalar (bool, int, double, string ≤
  ///    64 chars) that also survives the legacy substring key filter.
  ///  - the returned map is unmodifiable.
  Map<String, Object?>? get sanitised {
    final allowedKeys = _telemetrySchema[name];
    if (allowedKeys == null) {
      assert(() {
        developer.log(
          'dropped: event not in schema',
          name: 'trosky.telemetry.rejected',
          error: name,
        );
        return true;
      }());
      return null;
    }
    final clean = <String, Object?>{};
    for (final entry in params.entries) {
      final key = entry.key;
      if (!allowedKeys.contains(key)) {
        assert(() {
          developer.log(
            'dropped: key not in schema',
            name: 'trosky.telemetry.rejected',
            error: '$name/$key',
          );
          return true;
        }());
        continue;
      }
      if (_legacyBannedKeys.hasMatch(key)) {
        assert(() {
          developer.log(
            'dropped: legacy banned key',
            name: 'trosky.telemetry.rejected',
            error: '$name/$key',
          );
          return true;
        }());
        continue;
      }
      if (!_isSafeValue(entry.value)) {
        assert(() {
          developer.log(
            'dropped: value is not a bounded scalar',
            name: 'trosky.telemetry.rejected',
            error: '$name/$key',
          );
          return true;
        }());
        continue;
      }
      clean[key] = entry.value;
    }
    return Map.unmodifiable(clean);
  }

  /// Defensive substring filter kept as a safety net for future call
  /// sites that mint a payload outside the schema path. The schema is
  /// the primary guard; this is secondary.
  static final RegExp _legacyBannedKeys = RegExp(
    r'token|phone|email|lat|lng|coord|address|password|otp|secret',
    caseSensitive: false,
  );

  static bool _isSafeValue(Object? value) {
    if (value == null || value is bool) return true;
    if (value is int) return value >= -999999 && value <= 999999;
    if (value is double) {
      if (!value.isFinite) return false;
      return value >= -999999 && value <= 999999;
    }
    if (value is String) return value.length <= 64;
    return false;
  }
}

/// Where emit sites hand events to. One method, so a stub for tests is
/// three lines. Sinks are responsible for calling [TelemetryEvent.sanitised]
/// and dropping the event when it returns null.
abstract interface class TelemetryService {
  void emit(TelemetryEvent event);
}

/// Dev stub: prints via `dart:developer.log` under the "trosky.telemetry"
/// channel. Swap for PostHog / Amplitude later.
class ConsoleTelemetryService implements TelemetryService {
  const ConsoleTelemetryService();

  @override
  void emit(TelemetryEvent event) {
    final payload = event.sanitised;
    if (payload == null) return;
    developer.log('${event.name} $payload', name: 'trosky.telemetry');
  }
}

/// The app's telemetry sink. Swap it here: the provider below returns it,
/// and the crash screen, which sits outside the ProviderScope, uses it
/// directly.
const TelemetryService appTelemetry = ConsoleTelemetryService();

@Riverpod(keepAlive: true)
TelemetryService telemetry(Ref ref) => appTelemetry;

/// The canonical list of analytics events the passenger app may emit.
/// Keep alphabetical within each section. Adding a new emit site means
/// adding the event name and its allowed keys here first.
///
/// Values are deliberately typed as [Set<String>] rather than a richer
/// schema object — richer schema per-field types are enforced at runtime
/// in [TelemetryEvent._isSafeValue]. The set only decides which keys
/// are allowed through; values still have to pass the scalar/bounded
/// check.
///
/// To keep the surface small, intentionally dropped events are tracked
/// here too (as empty entries in [_droppedEventNames]) so future reviews
/// catch regressions where a drop becomes a leak.
const Map<String, Set<String>> _telemetrySchema = {
  // App. `cause` is `build` (a widget failed to build) or `start` (the app
  // failed to start); never the error itself.
  'crash_screen_shown': {'cause'},
  'crash_screen_retry_tapped': {},
  // App lock (decision 53). `cause` is `start` or `resume`; `from` is
  // `profile` or `driver_profile`.
  'app_lock_shown': {'cause'},
  'app_lock_unlocked': {'auto'},
  'app_lock_unlock_failed': {'auto'},
  'app_lock_sos_tapped': {},
  'app_lock_sign_out_tapped': {},
  'app_lock_toggled': {'enabled', 'from'},
  'app_lock_toggle_cancelled': {'enabled', 'from'},
  'app_lock_toggle_unavailable': {'enabled', 'from'},
  // Account
  'account_delete_opened': {},
  'account_delete_confirmed': {},
  'account_delete_failed': {'reason'},
  // The compass on a turned map. `map` is home, tracking or driver.
  'map_north_tapped': {'map'},
  // Driver
  'driver_home_opened': {},
  'driver_map_locate_tapped': {},
  // Decision 55: how many stops were ahead, and whether the phone's last
  // position picked them. Never the position itself.
  'driver_navigate_tapped': {'stops', 'from_position'},
  'push_primer_shown': {},
  'push_primer_answered': {'choice', 'granted'},
  'driver_went_online': {},
  'driver_went_offline': {},
  'driver_availability_refused': {'reason'},
  'board_scan_opened': {},
  'board_succeeded': {},
  'board_failed': {'reason'},
  'board_scan_again': {},
  'board_open_settings': {},
  'board_done': {},
  'driver_qr_opened': {},
  'driver_trip_started': {},
  'driver_trip_step': {'step', 'ok', 'waiting'},
  'driver_passenger_dropped': {'ok', 'waiting'},
  'driver_passenger_no_show': {'ok', 'waiting'},
  'driver_passenger_rated': {'ok'},
  'driver_cash_answered': {'received', 'ok', 'waiting'},
  // Decision 65: an action made without a connection reached the server
  // later. `step` is start, pause, resume, end, dropOff or noShow.
  'driver_trip_action_sent_later': {'step', 'ok'},
  'driver_gps_started': {},
  'driver_gps_refused': {'code'},
  'driver_ticket_typed': {'ok'},
  'driver_earnings_opened': {},
  'driver_earnings_range': {'kind', 'back'},
  'driver_goal_saved': {'removed'},
  'driver_gps_fake': {},
  'driver_withdraw_check_failed': {'reason'},
  'driver_owed_top_up': {},
  'driver_statement_shared': {'kind', 'trips', 'ok'},
  'driver_trips_tab': {'tab'},
  'driver_history_filter': {'status', 'dates'},
  'driver_request_opened': {},
  'driver_request_answered': {'accepted', 'ok', 'reason'},
  'driver_trip_answered': {'accepted', 'ok', 'reason'},
  'driver_receipts_opened': {},
  'driver_incident_opened': {},
  'driver_incident_submitted': {
    'type',
    'ok',
    'has_location',
    'has_photo',
    'waiting',
    'reason',
  },
  'driver_incident_photo_added': {'source'},
  'driver_incident_photo_sent': {'ok', 'waiting', 'reason'},
  // Decision 66. `from` is `home` or `trip`.
  'driver_sos_tapped': {'from'},
  'driver_withdraw_opened': {},
  'driver_withdraw_max': {},
  'driver_payout_number_confirm': {'ok', 'reason'},
  'driver_withdraw_requested': {'channel', 'ok', 'reason'},
  'driver_onboarding_opened': {},
  'driver_onboarding_submitted': {'ok'},
  'driver_awaiting_approval_opened': {},
  'driver_approval_checked': {'approved'},
  'driver_paper_notice_tapped': {'kind', 'reason'},
  // D-02 driver documents. Kind, side and error code only; never a photo,
  // file name, document number or expiry date.
  'driver_documents_opened': {},
  'driver_document_photo_added': {'kind', 'side', 'source'},
  'driver_document_submitted': {'kind'},
  'driver_document_failed': {'kind', 'reason'},
  'driver_document_succeeded': {'kind'},
  // Driver Profile's P11 cards (personal info, notifications, privacy &
  // security, language, support). `section` as on the passenger Profile.
  'driver_profile_opened': {},
  'driver_profile_section_tapped': {'section'},
  'driver_profile_signout_tapped': {},
  'driver_bell_tapped': {},
  'pii_edit_opened': {'field'},
  'pii_edit_submitted': {'field'},
  'pii_edit_failed': {'field', 'reason'},
  'profile_opened': {},
  'profile_section_tapped': {'section'},
  // P-21b Ghana Card verification. No card number or photo ever.
  'ghana_card_opened': {},
  'ghana_card_photo_added': {'slot', 'source'},
  'ghana_card_photo_failed': {'slot', 'reason'},
  'ghana_card_submitted': {},
  'ghana_card_submit_succeeded': {},
  'ghana_card_submit_failed': {'reason'},
  // P-21c Trusted contacts. No names or numbers.
  'trusted_contacts_opened': {},
  'trusted_contact_added': {},
  'trusted_contact_add_failed': {'reason'},
  'trusted_contact_removed': {},
  'profile_signout_tapped': {},
  'profile_language_opened': {},
  'profile_language_set': {'language'},
  'profile_appearance_set': {'mode'},
  'profile_about_opened': {},
  'profile_report_problem_opened': {},
  'about_terms_tapped': {},
  'about_privacy_tapped': {},
  'about_licenses_tapped': {},
  'password_reset_requested': {},
  'password_reset_completed': {},
  // P-23 Change password. `reason` is a stable slug, never the input
  // (see [passwordChangeFailureReasons]). No password, email or OTP
  // string EVER appears in these payloads.
  'password_change_opened': {},
  'password_change_submitted': {},
  'password_change_success': {},
  'password_change_failed': {'reason'},
  // P-24 Change email (P-24a request + P-24b verify). Same shape and
  // same hard rule: no email, password or OTP in payloads — `reason`
  // only (see [emailChangeFailureReasons]).
  'email_change_opened': {},
  'email_change_submitted': {},
  'email_change_verification_resent': {},
  'email_change_confirmed': {},
  'email_change_failed': {'reason'},

  // Change phone number: the same rule, `reason` only.
  'phone_change_opened': {},
  'phone_change_submitted': {},
  'phone_change_code_resent': {},
  'phone_change_confirmed': {},
  'phone_change_failed': {'reason'},

  // The waiting list and asking for a route: never which stops or places.
  'waiting_list_joined': {'seats'},
  'waiting_list_join_failed': {'reason'},
  'waiting_list_book': {},
  'waiting_list_left': {},
  'route_request_opened': {},
  'route_request_sent': {},
  'route_request_failed': {'reason'},

  // Favourites
  'favourites_opened': {'from'},
  'favourite_deleted': {'kind'},
  'favourites_empty_add_tapped': {},
  'favourite_place_added': {'kind'},
  'favourite_place_edited': {'kind'},
  'favourite_place_deleted': {'kind'},
  'favourite_home_set': {},
  'favourite_work_set': {},

  // Share trip
  'share_trip_tapped': {},
  'share_trip_minted': {},
  'share_trip_reused_cache': {},
  'share_trip_revoked': {},
  'share_trip_failed': {'reason'},

  // Home
  'home_bell_tapped': {},
  'home_sos_tapped': {},

  // Notifications
  'notifications_opened': {'from'},
  'notifications_tab_changed': {'tab'},
  'notification_mark_all_read': {},
  'notifications_off_answered': {'granted'},
  'notifications_settings_opened': {},
  'notification_tapped': {'type', 'has_deep_link', 'routed'},
  'notification_unroutable': {'type', 'path_pattern'},
  'notification_held': {'path_pattern', 'from'},
  'notification_pref_toggled': {'category', 'enabled'},
  'safety_pref_warning_shown': {},
  'safety_pref_warning_confirmed': {},

  // Calls through the app. Never a name, an id or what was said. `reason`
  // is a CallEnd, `seconds` how long they talked.
  'driver_call_passenger_tapped': {},
  'call_started': {'to'},
  'call_incoming_shown': {'from'},
  'call_answered': {},
  'call_connected': {},
  'call_muted': {'on'},
  'call_speaker': {'on'},
  'call_over': {'reason', 'outgoing', 'seconds'},

  // Safety
  'rate_opened': {'from'},
  'rate_star_selected': {'stars'},
  'rate_submitted': {'stars', 'has_comment', 'details'},
  'rate_dismissed': {},
  'report_opened': {},
  'report_category_picked': {'category'},
  'report_submitted': {'category', 'has_photos'},
  'report_submit_failed': {'reason'},
  'trip_help_opened': {},
  'trip_help_submitted': {'topic'},
  'trip_help_failed': {'reason'},
  'my_reports_opened': {},
  'receipt_shared': {'format'},
  'report_reply_sent': {},
  'report_reply_failed': {'reason'},
  'book_again_tapped': {},
  'sos_opened': {'from'},
  'sos_hold_started': {},
  'sos_hold_cancelled': {},
  'sos_sent': {'category', 'location_attached'},
  'sos_send_failed': {'reason'},
  'sos_marked_safe': {},
  'sos_safe_failed': {'reason'},
  'sos_call_tapped': {'service'},
  'sos_text_tapped': {},

  // Search
  'search_favourite_chip_tapped': {'kind'},

  // Tracking
  'track_trip_opened': {},
  'track_trip_ws_fallback_to_poll': {'after_seconds'},
  'track_trip_ws_connected': {},
  'track_trip_recenter_tapped': {},
  'track_trip_ended': {'outcome'},
  'track_trip_rate_tapped': {},
  'track_trip_share_tapped': {},
  'track_trip_sos_tapped': {},
  'track_trip_call_driver_tapped': {},

  // Tickets
  'ticket_fetch_failed': {'reason'},
  'ticket_opened': {
    'booking_status',
    'seat_index',
    'seat_count',
    'is_first_open',
  },
  'ticket_saved': {'seat_index'},
  'ticket_shared': {'seat_index'},
  'ticket_swiped': {'from', 'to'},

  // Trips
  'trip_details_opened': {'from'},
  'trip_call_driver_tapped': {},
  'trip_track_tapped': {},
  'trip_cancel_tapped': {},
  'rate_banner_shown': {'booking_id_hash'},
  'rate_banner_tapped': {'booking_id_hash'},
  'rate_banner_dismissed': {'booking_id_hash'},

  // Paying for a booking: which way, and whether it took the discount.
  'pay_tapped': {'method', 'saves'},

  // Wallet
  'wallet_opened': {'from'},
  'wallet_filter_changed': {'type'},
  'wallet_transaction_opened': {'type'},
  'wallet_transactions_expanded': {},
  'wallet_transactions_collapsed': {},
  'wallet_payment_method_tapped': {'type'},
  'wallet_payment_method_set_default': {'type'},
  'wallet_payment_method_removed': {'type'},
  'wallet_add_method_opened': {},
  'wallet_add_method_submitted': {'type'},
  'home_subscribe_tapped': {},
  'subscribe_opened': {},
  'subscribe_set_place': {},
  'subscribe_day_toggled': {'day', 'selected'},
  'subscribe_slot_selected': {'slot', 'time'},
  'subscribe_plan_selected': {'plan'},
  'subscribe_submitted': {'plan'},
  'wallet_add_method_network_warned': {'type'},
  'wallet_add_method_refused': {'type', 'reason'},
  'wallet_payment_method_action_failed': {'action', 'type'},
  'wallet_topup_opened': {},
  'wallet_topup_submitted': {'amount', 'new_attempt'},
  'wallet_topup_preset_picked': {'amount'},
  'wallet_topup_success': {},
  'wallet_topup_failed': {'reason'},
  'wallet_topup_tapped': {'from'},
  'wallet_topup_pending': {},
  'wallet_topup_done': {},
  'wallet_view_trip_tapped': {},
  'search_saved_place_tapped': {'kind', 'field'},
  'search_swapped': {},
  'search_passengers_set': {'count'},
  'seats_suggested': {'count'},
  'riders_named': {'count'},
  'favourite_place_search': {'kind'},
  'devices_opened': {},
  'devices_signed_out': {'count', 'all', 'failed'},
};

/// Events deliberately dropped from the sink. Listed here so a future
/// reviewer can tell a schema gap ("missing from allow-list") apart
/// from an intentional drop. Empty today — every live emit site is
/// either in the schema above or has been removed.
@visibleForTesting
const Set<String> droppedEventNames = {};

/// Read-only view of the schema for tests. Not exported through the
/// library barrel: schema shape is internal to this file.
@visibleForTesting
Map<String, Set<String>> get telemetrySchemaForTest => _telemetrySchema;
