// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_trip_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DriverRegisterRequest _$DriverRegisterRequestFromJson(
  Map<String, dynamic> json,
) => _DriverRegisterRequest(
  licenseNumber: json['license_number'] as String,
  licenseExpiry: DateTime.parse(json['license_expiry'] as String),
  licenseClass: json['license_class'] as String?,
  yearsOfExperience: (json['years_of_experience'] as num?)?.toInt(),
);

Map<String, dynamic> _$DriverRegisterRequestToJson(
  _DriverRegisterRequest instance,
) => <String, dynamic>{
  'license_number': instance.licenseNumber,
  'license_expiry': _dateOnly(instance.licenseExpiry),
  'license_class': ?instance.licenseClass,
  'years_of_experience': ?instance.yearsOfExperience,
};

_DriverTripSummary _$DriverTripSummaryFromJson(Map<String, dynamic> json) =>
    _DriverTripSummary(
      tripId: json['trip_id'] as String,
      routeId: json['route_id'] as String,
      routeName: json['route_name'] as String,
      originStopName: json['origin_stop_name'] as String,
      destinationStopName: json['destination_stop_name'] as String,
      scheduledDepartureAt: DateTime.parse(
        json['scheduled_departure_at'] as String,
      ),
      scheduledArrivalAt: json['scheduled_arrival_at'] == null
          ? null
          : DateTime.parse(json['scheduled_arrival_at'] as String),
      status: $enumDecode(
        _$TripStatusEnumMap,
        json['status'],
        unknownValue: TripStatus.scheduled,
      ),
      vehicleId: json['vehicle_id'] as String?,
      vehicleRegistrationNumber: json['vehicle_registration_number'] as String?,
      seatsTotal: (json['seats_total'] as num).toInt(),
      seatsBooked: (json['seats_booked'] as num).toInt(),
      boardedCount: (json['boarded_count'] as num).toInt(),
      driverResponse: $enumDecodeNullable(
        _$TripAnswerEnumMap,
        json['driver_response'],
        unknownValue: TripAnswer.pending,
      ),
    );

Map<String, dynamic> _$DriverTripSummaryToJson(_DriverTripSummary instance) =>
    <String, dynamic>{
      'trip_id': instance.tripId,
      'route_id': instance.routeId,
      'route_name': instance.routeName,
      'origin_stop_name': instance.originStopName,
      'destination_stop_name': instance.destinationStopName,
      'scheduled_departure_at': instance.scheduledDepartureAt.toIso8601String(),
      'scheduled_arrival_at': ?instance.scheduledArrivalAt?.toIso8601String(),
      'status': _$TripStatusEnumMap[instance.status]!,
      'vehicle_id': ?instance.vehicleId,
      'vehicle_registration_number': ?instance.vehicleRegistrationNumber,
      'seats_total': instance.seatsTotal,
      'seats_booked': instance.seatsBooked,
      'boarded_count': instance.boardedCount,
      'driver_response': ?_$TripAnswerEnumMap[instance.driverResponse],
    };

const _$TripStatusEnumMap = {
  TripStatus.scheduled: 'scheduled',
  TripStatus.boarding: 'boarding',
  TripStatus.inProgress: 'in_progress',
  TripStatus.paused: 'paused',
  TripStatus.completed: 'completed',
  TripStatus.cancelled: 'cancelled',
};

const _$TripAnswerEnumMap = {
  TripAnswer.pending: 'pending',
  TripAnswer.accepted: 'accepted',
  TripAnswer.declined: 'declined',
};

_TripStateResponse _$TripStateResponseFromJson(Map<String, dynamic> json) =>
    _TripStateResponse(
      id: json['id'] as String,
      routeId: json['route_id'] as String,
      routeScheduleId: json['route_schedule_id'] as String?,
      scheduledDepartureAt: DateTime.parse(
        json['scheduled_departure_at'] as String,
      ),
      scheduledArrivalAt: json['scheduled_arrival_at'] == null
          ? null
          : DateTime.parse(json['scheduled_arrival_at'] as String),
      actualDepartureAt: json['actual_departure_at'] == null
          ? null
          : DateTime.parse(json['actual_departure_at'] as String),
      actualArrivalAt: json['actual_arrival_at'] == null
          ? null
          : DateTime.parse(json['actual_arrival_at'] as String),
      status: $enumDecode(
        _$TripStatusEnumMap,
        json['status'],
        unknownValue: TripStatus.scheduled,
      ),
      fareAmount: decimalString(json['fare_amount']),
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$TripStateResponseToJson(_TripStateResponse instance) =>
    <String, dynamic>{
      'id': instance.id,
      'route_id': instance.routeId,
      'route_schedule_id': ?instance.routeScheduleId,
      'scheduled_departure_at': instance.scheduledDepartureAt.toIso8601String(),
      'scheduled_arrival_at': ?instance.scheduledArrivalAt?.toIso8601String(),
      'actual_departure_at': ?instance.actualDepartureAt?.toIso8601String(),
      'actual_arrival_at': ?instance.actualArrivalAt?.toIso8601String(),
      'status': _$TripStatusEnumMap[instance.status]!,
      'fare_amount': instance.fareAmount,
      'created_at': instance.createdAt.toIso8601String(),
    };

_TripAnswerResponse _$TripAnswerResponseFromJson(Map<String, dynamic> json) =>
    _TripAnswerResponse(
      tripId: json['trip_id'] as String,
      driverId: json['driver_id'] as String,
      response: $enumDecode(
        _$TripAnswerEnumMap,
        json['response'],
        unknownValue: TripAnswer.pending,
      ),
      respondedAt: json['responded_at'] == null
          ? null
          : DateTime.parse(json['responded_at'] as String),
      responseReason: json['response_reason'] as String?,
      isActive: json['is_active'] as bool,
    );

Map<String, dynamic> _$TripAnswerResponseToJson(_TripAnswerResponse instance) =>
    <String, dynamic>{
      'trip_id': instance.tripId,
      'driver_id': instance.driverId,
      'response': _$TripAnswerEnumMap[instance.response]!,
      'responded_at': ?instance.respondedAt?.toIso8601String(),
      'response_reason': ?instance.responseReason,
      'is_active': instance.isActive,
    };

_BookingRequestResponse _$BookingRequestResponseFromJson(
  Map<String, dynamic> json,
) => _BookingRequestResponse(
  offerId: json['offer_id'] as String,
  bookingId: json['booking_id'] as String,
  bookingReference: json['booking_reference'] as String,
  tripId: json['trip_id'] as String,
  tripDepartureAt: DateTime.parse(json['trip_departure_at'] as String),
  driverId: json['driver_id'] as String?,
  expiresAt: DateTime.parse(json['expires_at'] as String),
  secondsLeft: (json['seconds_left'] as num).toInt(),
  passengerCount: (json['passenger_count'] as num).toInt(),
  passengerName: json['passenger_name'] as String?,
  seatNumbers: (json['seat_numbers'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
  originStopId: json['origin_stop_id'] as String?,
  originStopName: json['origin_stop_name'] as String?,
  destinationStopId: json['destination_stop_id'] as String?,
  destinationStopName: json['destination_stop_name'] as String?,
  fareAmount: decimalString(json['fare_amount']),
  attempt: (json['attempt'] as num).toInt(),
  driverEarning: decimalString(json['driver_earning']),
  distanceKm: decimalStringOrNull(json['distance_km']),
  durationMinutes: (json['duration_minutes'] as num?)?.toInt(),
  passengerRating: decimalStringOrNull(json['passenger_rating']),
  passengerRatingCount: (json['passenger_rating_count'] as num?)?.toInt() ?? 0,
);

Map<String, dynamic> _$BookingRequestResponseToJson(
  _BookingRequestResponse instance,
) => <String, dynamic>{
  'offer_id': instance.offerId,
  'booking_id': instance.bookingId,
  'booking_reference': instance.bookingReference,
  'trip_id': instance.tripId,
  'trip_departure_at': instance.tripDepartureAt.toIso8601String(),
  'driver_id': ?instance.driverId,
  'expires_at': instance.expiresAt.toIso8601String(),
  'seconds_left': instance.secondsLeft,
  'passenger_count': instance.passengerCount,
  'passenger_name': ?instance.passengerName,
  'seat_numbers': instance.seatNumbers,
  'origin_stop_id': ?instance.originStopId,
  'origin_stop_name': ?instance.originStopName,
  'destination_stop_id': ?instance.destinationStopId,
  'destination_stop_name': ?instance.destinationStopName,
  'fare_amount': instance.fareAmount,
  'attempt': instance.attempt,
  'driver_earning': instance.driverEarning,
  'distance_km': ?instance.distanceKm,
  'duration_minutes': ?instance.durationMinutes,
  'passenger_rating': ?instance.passengerRating,
  'passenger_rating_count': instance.passengerRatingCount,
};

_DeclineRequest _$DeclineRequestFromJson(Map<String, dynamic> json) =>
    _DeclineRequest(reason: json['reason'] as String);

Map<String, dynamic> _$DeclineRequestToJson(_DeclineRequest instance) =>
    <String, dynamic>{'reason': instance.reason};

_PauseTripRequest _$PauseTripRequestFromJson(Map<String, dynamic> json) =>
    _PauseTripRequest(reason: json['reason'] as String?);

Map<String, dynamic> _$PauseTripRequestToJson(_PauseTripRequest instance) =>
    <String, dynamic>{'reason': ?instance.reason};

_DriverAvailabilityRequest _$DriverAvailabilityRequestFromJson(
  Map<String, dynamic> json,
) => _DriverAvailabilityRequest(online: json['online'] as bool);

Map<String, dynamic> _$DriverAvailabilityRequestToJson(
  _DriverAvailabilityRequest instance,
) => <String, dynamic>{'online': instance.online};

_DriverAvailabilityResponse _$DriverAvailabilityResponseFromJson(
  Map<String, dynamic> json,
) => _DriverAvailabilityResponse(
  online: json['online'] as bool,
  changedAt: json['changed_at'] == null
      ? null
      : DateTime.parse(json['changed_at'] as String),
);

Map<String, dynamic> _$DriverAvailabilityResponseToJson(
  _DriverAvailabilityResponse instance,
) => <String, dynamic>{
  'online': instance.online,
  'changed_at': ?instance.changedAt?.toIso8601String(),
};

_BoardingCodeResponse _$BoardingCodeResponseFromJson(
  Map<String, dynamic> json,
) => _BoardingCodeResponse(
  code: json['code'] as String,
  expiresAt: DateTime.parse(json['expires_at'] as String),
  refreshAfterSeconds: (json['refresh_after_seconds'] as num).toInt(),
);

Map<String, dynamic> _$BoardingCodeResponseToJson(
  _BoardingCodeResponse instance,
) => <String, dynamic>{
  'code': instance.code,
  'expires_at': instance.expiresAt.toIso8601String(),
  'refresh_after_seconds': instance.refreshAfterSeconds,
};

_EndTripRequest _$EndTripRequestFromJson(Map<String, dynamic> json) =>
    _EndTripRequest(
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
    );

Map<String, dynamic> _$EndTripRequestToJson(_EndTripRequest instance) =>
    <String, dynamic>{
      'latitude': ?_coordinate(instance.latitude),
      'longitude': ?_coordinate(instance.longitude),
    };

_LocationPingRequest _$LocationPingRequestFromJson(Map<String, dynamic> json) =>
    _LocationPingRequest(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      speedKmh: (json['speed_kmh'] as num?)?.toDouble(),
      headingDegrees: (json['heading_degrees'] as num?)?.toDouble(),
      accuracyMeters: (json['accuracy_meters'] as num?)?.toDouble(),
      recordedAt: json['recorded_at'] == null
          ? null
          : DateTime.parse(json['recorded_at'] as String),
    );

Map<String, dynamic> _$LocationPingRequestToJson(
  _LocationPingRequest instance,
) => <String, dynamic>{
  'latitude': instance.latitude,
  'longitude': instance.longitude,
  'speed_kmh': ?_twoPlaces(instance.speedKmh),
  'heading_degrees': ?_twoPlaces(instance.headingDegrees),
  'accuracy_meters': ?_twoPlaces(instance.accuracyMeters),
  'recorded_at': ?_utc(instance.recordedAt),
};

_ValidateTicketRequest _$ValidateTicketRequestFromJson(
  Map<String, dynamic> json,
) => _ValidateTicketRequest(
  qrToken: json['qr_token'] as String?,
  ticketReference: json['ticket_reference'] as String?,
);

Map<String, dynamic> _$ValidateTicketRequestToJson(
  _ValidateTicketRequest instance,
) => <String, dynamic>{
  'qr_token': ?instance.qrToken,
  'ticket_reference': ?instance.ticketReference,
};

_ManifestEntryResponse _$ManifestEntryResponseFromJson(
  Map<String, dynamic> json,
) => _ManifestEntryResponse(
  ticketId: json['ticket_id'] as String,
  bookingPassengerId: json['booking_passenger_id'] as String,
  bookingReference: json['booking_reference'] as String,
  seatId: json['seat_id'] as String,
  seatLabel: json['seat_label'] as String,
  passengerFullName: json['passenger_full_name'] as String,
  phoneNumber: json['phone_number'] as String,
  pickupStopName: json['pickup_stop_name'] as String,
  dropoffStopName: json['dropoff_stop_name'] as String,
  boarded: json['boarded'] as bool,
  boardedAt: json['boarded_at'] == null
      ? null
      : DateTime.parse(json['boarded_at'] as String),
  alightedAt: json['alighted_at'] == null
      ? null
      : DateTime.parse(json['alighted_at'] as String),
  bookingId: json['booking_id'] as String?,
  canRate: json['can_rate'] as bool? ?? false,
  cashAmount: decimalStringOrNull(json['cash_amount']),
  cashStatus: $enumDecodeNullable(
    _$CashStatusEnumMap,
    json['cash_status'],
    unknownValue: JsonKey.nullForUndefinedEnumValue,
  ),
);

Map<String, dynamic> _$ManifestEntryResponseToJson(
  _ManifestEntryResponse instance,
) => <String, dynamic>{
  'ticket_id': instance.ticketId,
  'booking_passenger_id': instance.bookingPassengerId,
  'booking_reference': instance.bookingReference,
  'seat_id': instance.seatId,
  'seat_label': instance.seatLabel,
  'passenger_full_name': instance.passengerFullName,
  'phone_number': instance.phoneNumber,
  'pickup_stop_name': instance.pickupStopName,
  'dropoff_stop_name': instance.dropoffStopName,
  'boarded': instance.boarded,
  'boarded_at': ?instance.boardedAt?.toIso8601String(),
  'alighted_at': ?instance.alightedAt?.toIso8601String(),
  'booking_id': ?instance.bookingId,
  'can_rate': instance.canRate,
  'cash_amount': ?instance.cashAmount,
  'cash_status': ?_$CashStatusEnumMap[instance.cashStatus],
};

const _$CashStatusEnumMap = {
  CashStatus.due: 'due',
  CashStatus.received: 'received',
  CashStatus.notReceived: 'not_received',
};

_CashAnswerResponse _$CashAnswerResponseFromJson(Map<String, dynamic> json) =>
    _CashAnswerResponse(
      bookingId: json['booking_id'] as String,
      amount: decimalString(json['amount']),
      received: json['received'] as bool,
    );

Map<String, dynamic> _$CashAnswerResponseToJson(_CashAnswerResponse instance) =>
    <String, dynamic>{
      'booking_id': instance.bookingId,
      'amount': instance.amount,
      'received': instance.received,
    };

_AlightResponse _$AlightResponseFromJson(Map<String, dynamic> json) =>
    _AlightResponse(
      bookingPassengerId: json['booking_passenger_id'] as String,
      bookingId: json['booking_id'] as String,
      alightedAt: json['alighted_at'] == null
          ? null
          : DateTime.parse(json['alighted_at'] as String),
      alightedStopId: json['alighted_stop_id'] as String?,
      alightedHow: $enumDecodeNullable(
        _$AlightedHowEnumMap,
        json['alighted_how'],
        unknownValue: AlightedHow.driver,
      ),
      bookingStatus: $enumDecode(
        _$BookingStatusEnumMap,
        json['booking_status'],
        unknownValue: BookingStatus.confirmed,
      ),
    );

Map<String, dynamic> _$AlightResponseToJson(_AlightResponse instance) =>
    <String, dynamic>{
      'booking_passenger_id': instance.bookingPassengerId,
      'booking_id': instance.bookingId,
      'alighted_at': ?instance.alightedAt?.toIso8601String(),
      'alighted_stop_id': ?instance.alightedStopId,
      'alighted_how': ?_$AlightedHowEnumMap[instance.alightedHow],
      'booking_status': _$BookingStatusEnumMap[instance.bookingStatus]!,
    };

const _$AlightedHowEnumMap = {
  AlightedHow.driver: 'driver',
  AlightedHow.admin: 'admin',
  AlightedHow.arrival: 'arrival',
};

const _$BookingStatusEnumMap = {
  BookingStatus.awaitingAcceptance: 'awaiting_acceptance',
  BookingStatus.pending: 'pending',
  BookingStatus.paymentPending: 'payment_pending',
  BookingStatus.confirmed: 'confirmed',
  BookingStatus.cancelled: 'cancelled',
  BookingStatus.expired: 'expired',
  BookingStatus.completed: 'completed',
  BookingStatus.refundPending: 'refund_pending',
  BookingStatus.refunded: 'refunded',
};

_NoShowResponse _$NoShowResponseFromJson(Map<String, dynamic> json) =>
    _NoShowResponse(
      bookingPassengerId: json['booking_passenger_id'] as String,
      bookingId: json['booking_id'] as String,
      bookingStatus: $enumDecode(
        _$BookingStatusEnumMap,
        json['booking_status'],
        unknownValue: BookingStatus.confirmed,
      ),
      movedToNextVehicle: json['moved_to_next_vehicle'] as bool,
      awaitingNextVehicle: json['awaiting_next_vehicle'] as bool,
    );

Map<String, dynamic> _$NoShowResponseToJson(_NoShowResponse instance) =>
    <String, dynamic>{
      'booking_passenger_id': instance.bookingPassengerId,
      'booking_id': instance.bookingId,
      'booking_status': _$BookingStatusEnumMap[instance.bookingStatus]!,
      'moved_to_next_vehicle': instance.movedToNextVehicle,
      'awaiting_next_vehicle': instance.awaitingNextVehicle,
    };

_RatePassengerRequest _$RatePassengerRequestFromJson(
  Map<String, dynamic> json,
) => _RatePassengerRequest(
  score: (json['score'] as num).toInt(),
  comment: json['comment'] as String?,
);

Map<String, dynamic> _$RatePassengerRequestToJson(
  _RatePassengerRequest instance,
) => <String, dynamic>{'score': instance.score, 'comment': ?instance.comment};

_DriverPerformanceResponse _$DriverPerformanceResponseFromJson(
  Map<String, dynamic> json,
) => _DriverPerformanceResponse(
  days: (json['days'] as num).toInt(),
  requestsReceived: (json['requests_received'] as num).toInt(),
  requestsAccepted: (json['requests_accepted'] as num).toInt(),
  acceptanceRate: (json['acceptance_rate'] as num?)?.toInt(),
  tripsAccepted: (json['trips_accepted'] as num).toInt(),
  tripsCancelled: (json['trips_cancelled'] as num).toInt(),
  cancellationRate: (json['cancellation_rate'] as num?)?.toInt(),
);

Map<String, dynamic> _$DriverPerformanceResponseToJson(
  _DriverPerformanceResponse instance,
) => <String, dynamic>{
  'days': instance.days,
  'requests_received': instance.requestsReceived,
  'requests_accepted': instance.requestsAccepted,
  'acceptance_rate': ?instance.acceptanceRate,
  'trips_accepted': instance.tripsAccepted,
  'trips_cancelled': instance.tripsCancelled,
  'cancellation_rate': ?instance.cancellationRate,
};

_EarningsBucketResponse _$EarningsBucketResponseFromJson(
  Map<String, dynamic> json,
) => _EarningsBucketResponse(
  start: DateTime.parse(json['start'] as String),
  total: decimalString(json['total']),
  tripsCount: (json['trips_count'] as num).toInt(),
);

Map<String, dynamic> _$EarningsBucketResponseToJson(
  _EarningsBucketResponse instance,
) => <String, dynamic>{
  'start': instance.start.toIso8601String(),
  'total': instance.total,
  'trips_count': instance.tripsCount,
};

_EarningsSummaryResponse _$EarningsSummaryResponseFromJson(
  Map<String, dynamic> json,
) => _EarningsSummaryResponse(
  period: $enumDecode(
    _$EarningsPeriodEnumMap,
    json['period'],
    unknownValue: EarningsPeriod.week,
  ),
  currency: json['currency'] as String,
  total: decimalString(json['total']),
  tripsCount: (json['trips_count'] as num).toInt(),
  pendingWithdrawalsTotal: decimalString(json['pending_withdrawals_total']),
  buckets: (json['buckets'] as List<dynamic>)
      .map((e) => EarningsBucketResponse.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$EarningsSummaryResponseToJson(
  _EarningsSummaryResponse instance,
) => <String, dynamic>{
  'period': _$EarningsPeriodEnumMap[instance.period]!,
  'currency': instance.currency,
  'total': instance.total,
  'trips_count': instance.tripsCount,
  'pending_withdrawals_total': instance.pendingWithdrawalsTotal,
  'buckets': instance.buckets.map((e) => e.toJson()).toList(),
};

const _$EarningsPeriodEnumMap = {
  EarningsPeriod.day: 'day',
  EarningsPeriod.week: 'week',
  EarningsPeriod.month: 'month',
};

_EarningsTripResponse _$EarningsTripResponseFromJson(
  Map<String, dynamic> json,
) => _EarningsTripResponse(
  tripId: json['trip_id'] as String,
  routeName: json['route_name'] as String,
  originStopName: json['origin_stop_name'] as String,
  destinationStopName: json['destination_stop_name'] as String,
  departureAt: DateTime.parse(json['departure_at'] as String),
  passengers: (json['passengers'] as num).toInt(),
  amount: decimalString(json['amount']),
);

Map<String, dynamic> _$EarningsTripResponseToJson(
  _EarningsTripResponse instance,
) => <String, dynamic>{
  'trip_id': instance.tripId,
  'route_name': instance.routeName,
  'origin_stop_name': instance.originStopName,
  'destination_stop_name': instance.destinationStopName,
  'departure_at': instance.departureAt.toIso8601String(),
  'passengers': instance.passengers,
  'amount': instance.amount,
};

_DriverRatingSummaryResponse _$DriverRatingSummaryResponseFromJson(
  Map<String, dynamic> json,
) => _DriverRatingSummaryResponse(
  driverId: json['driver_id'] as String,
  averageScore: decimalStringOrNull(json['average_score']),
  ratingCount: (json['rating_count'] as num).toInt(),
  safetyAverage: decimalStringOrNull(json['safety_average']),
  cleanlinessAverage: decimalStringOrNull(json['cleanliness_average']),
  professionalismAverage: decimalStringOrNull(json['professionalism_average']),
  timelinessAverage: decimalStringOrNull(json['timeliness_average']),
);

Map<String, dynamic> _$DriverRatingSummaryResponseToJson(
  _DriverRatingSummaryResponse instance,
) => <String, dynamic>{
  'driver_id': instance.driverId,
  'average_score': ?instance.averageScore,
  'rating_count': instance.ratingCount,
  'safety_average': ?instance.safetyAverage,
  'cleanliness_average': ?instance.cleanlinessAverage,
  'professionalism_average': ?instance.professionalismAverage,
  'timeliness_average': ?instance.timelinessAverage,
};

_ChannelTotalResponse _$ChannelTotalResponseFromJson(
  Map<String, dynamic> json,
) => _ChannelTotalResponse(
  channel: $enumDecode(
    _$PaymentChannelEnumMap,
    json['channel'],
    unknownValue: PaymentChannel.card,
  ),
  passengers: (json['passengers'] as num).toInt(),
  amount: decimalString(json['amount']),
);

Map<String, dynamic> _$ChannelTotalResponseToJson(
  _ChannelTotalResponse instance,
) => <String, dynamic>{
  'channel': _$PaymentChannelEnumMap[instance.channel]!,
  'passengers': instance.passengers,
  'amount': instance.amount,
};

const _$PaymentChannelEnumMap = {
  PaymentChannel.mtnMomo: 'mtn_momo',
  PaymentChannel.telecelCash: 'telecel_cash',
  PaymentChannel.airteltigoMoney: 'airteltigo_money',
  PaymentChannel.card: 'card',
  PaymentChannel.wallet: 'wallet',
  PaymentChannel.cash: 'cash',
};

_SeatReceiptResponse _$SeatReceiptResponseFromJson(Map<String, dynamic> json) =>
    _SeatReceiptResponse(
      bookingReference: json['booking_reference'] as String,
      passengerName: json['passenger_name'] as String,
      seatLabel: json['seat_label'] as String,
      amount: decimalString(json['amount']),
      channel: $enumDecode(
        _$PaymentChannelEnumMap,
        json['channel'],
        unknownValue: PaymentChannel.card,
      ),
      paidAt: json['paid_at'] == null
          ? null
          : DateTime.parse(json['paid_at'] as String),
    );

Map<String, dynamic> _$SeatReceiptResponseToJson(
  _SeatReceiptResponse instance,
) => <String, dynamic>{
  'booking_reference': instance.bookingReference,
  'passenger_name': instance.passengerName,
  'seat_label': instance.seatLabel,
  'amount': instance.amount,
  'channel': _$PaymentChannelEnumMap[instance.channel]!,
  'paid_at': ?instance.paidAt?.toIso8601String(),
};

_TripPaymentsResponse _$TripPaymentsResponseFromJson(
  Map<String, dynamic> json,
) => _TripPaymentsResponse(
  tripId: json['trip_id'] as String,
  currency: json['currency'] as String,
  farePerSeat: decimalString(json['fare_per_seat']),
  totalCollected: decimalString(json['total_collected']),
  byChannel: (json['by_channel'] as List<dynamic>)
      .map((e) => ChannelTotalResponse.fromJson(e as Map<String, dynamic>))
      .toList(),
  receipts: (json['receipts'] as List<dynamic>)
      .map((e) => SeatReceiptResponse.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$TripPaymentsResponseToJson(
  _TripPaymentsResponse instance,
) => <String, dynamic>{
  'trip_id': instance.tripId,
  'currency': instance.currency,
  'fare_per_seat': instance.farePerSeat,
  'total_collected': instance.totalCollected,
  'by_channel': instance.byChannel.map((e) => e.toJson()).toList(),
  'receipts': instance.receipts.map((e) => e.toJson()).toList(),
};
