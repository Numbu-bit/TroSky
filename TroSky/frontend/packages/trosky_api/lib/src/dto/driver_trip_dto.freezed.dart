// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_trip_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverRegisterRequest {

 String get licenseNumber;@JsonKey(toJson: _dateOnly) DateTime get licenseExpiry; String? get licenseClass; int? get yearsOfExperience;
/// Create a copy of DriverRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverRegisterRequestCopyWith<DriverRegisterRequest> get copyWith => _$DriverRegisterRequestCopyWithImpl<DriverRegisterRequest>(this as DriverRegisterRequest, _$identity);

  /// Serializes this DriverRegisterRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverRegisterRequest&&(identical(other.licenseNumber, licenseNumber) || other.licenseNumber == licenseNumber)&&(identical(other.licenseExpiry, licenseExpiry) || other.licenseExpiry == licenseExpiry)&&(identical(other.licenseClass, licenseClass) || other.licenseClass == licenseClass)&&(identical(other.yearsOfExperience, yearsOfExperience) || other.yearsOfExperience == yearsOfExperience));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,licenseNumber,licenseExpiry,licenseClass,yearsOfExperience);



}

/// @nodoc
abstract mixin class $DriverRegisterRequestCopyWith<$Res>  {
  factory $DriverRegisterRequestCopyWith(DriverRegisterRequest value, $Res Function(DriverRegisterRequest) _then) = _$DriverRegisterRequestCopyWithImpl;
@useResult
$Res call({
 String licenseNumber,@JsonKey(toJson: _dateOnly) DateTime licenseExpiry, String? licenseClass, int? yearsOfExperience
});




}
/// @nodoc
class _$DriverRegisterRequestCopyWithImpl<$Res>
    implements $DriverRegisterRequestCopyWith<$Res> {
  _$DriverRegisterRequestCopyWithImpl(this._self, this._then);

  final DriverRegisterRequest _self;
  final $Res Function(DriverRegisterRequest) _then;

/// Create a copy of DriverRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? licenseNumber = null,Object? licenseExpiry = null,Object? licenseClass = freezed,Object? yearsOfExperience = freezed,}) {
  return _then(DriverRegisterRequest(
licenseNumber: null == licenseNumber ? _self.licenseNumber : licenseNumber // ignore: cast_nullable_to_non_nullable
as String,licenseExpiry: null == licenseExpiry ? _self.licenseExpiry : licenseExpiry // ignore: cast_nullable_to_non_nullable
as DateTime,licenseClass: freezed == licenseClass ? _self.licenseClass : licenseClass // ignore: cast_nullable_to_non_nullable
as String?,yearsOfExperience: freezed == yearsOfExperience ? _self.yearsOfExperience : yearsOfExperience // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverRegisterRequest].
extension DriverRegisterRequestPatterns on DriverRegisterRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverRegisterRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverRegisterRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverRegisterRequest value)  $default,){
final _that = this;
switch (_that) {
case _DriverRegisterRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverRegisterRequest value)?  $default,){
final _that = this;
switch (_that) {
case _DriverRegisterRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String licenseNumber, @JsonKey(toJson: _dateOnly)  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverRegisterRequest() when $default != null:
return $default(_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String licenseNumber, @JsonKey(toJson: _dateOnly)  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience)  $default,) {final _that = this;
switch (_that) {
case _DriverRegisterRequest():
return $default(_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String licenseNumber, @JsonKey(toJson: _dateOnly)  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience)?  $default,) {final _that = this;
switch (_that) {
case _DriverRegisterRequest() when $default != null:
return $default(_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverRegisterRequest implements DriverRegisterRequest {
  const _DriverRegisterRequest({required this.licenseNumber, @JsonKey(toJson: _dateOnly) required this.licenseExpiry, this.licenseClass, this.yearsOfExperience});
  factory _DriverRegisterRequest.fromJson(Map<String, dynamic> json) => _$DriverRegisterRequestFromJson(json);

@override final  String licenseNumber;
@override@JsonKey(toJson: _dateOnly) final  DateTime licenseExpiry;
@override final  String? licenseClass;
@override final  int? yearsOfExperience;

/// Create a copy of DriverRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverRegisterRequestCopyWith<_DriverRegisterRequest> get copyWith => __$DriverRegisterRequestCopyWithImpl<_DriverRegisterRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverRegisterRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverRegisterRequest&&(identical(other.licenseNumber, licenseNumber) || other.licenseNumber == licenseNumber)&&(identical(other.licenseExpiry, licenseExpiry) || other.licenseExpiry == licenseExpiry)&&(identical(other.licenseClass, licenseClass) || other.licenseClass == licenseClass)&&(identical(other.yearsOfExperience, yearsOfExperience) || other.yearsOfExperience == yearsOfExperience));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,licenseNumber,licenseExpiry,licenseClass,yearsOfExperience);



}

/// @nodoc
abstract mixin class _$DriverRegisterRequestCopyWith<$Res> implements $DriverRegisterRequestCopyWith<$Res> {
  factory _$DriverRegisterRequestCopyWith(_DriverRegisterRequest value, $Res Function(_DriverRegisterRequest) _then) = __$DriverRegisterRequestCopyWithImpl;
@override @useResult
$Res call({
 String licenseNumber,@JsonKey(toJson: _dateOnly) DateTime licenseExpiry, String? licenseClass, int? yearsOfExperience
});




}
/// @nodoc
class __$DriverRegisterRequestCopyWithImpl<$Res>
    implements _$DriverRegisterRequestCopyWith<$Res> {
  __$DriverRegisterRequestCopyWithImpl(this._self, this._then);

  final _DriverRegisterRequest _self;
  final $Res Function(_DriverRegisterRequest) _then;

/// Create a copy of DriverRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? licenseNumber = null,Object? licenseExpiry = null,Object? licenseClass = freezed,Object? yearsOfExperience = freezed,}) {
  return _then(_DriverRegisterRequest(
licenseNumber: null == licenseNumber ? _self.licenseNumber : licenseNumber // ignore: cast_nullable_to_non_nullable
as String,licenseExpiry: null == licenseExpiry ? _self.licenseExpiry : licenseExpiry // ignore: cast_nullable_to_non_nullable
as DateTime,licenseClass: freezed == licenseClass ? _self.licenseClass : licenseClass // ignore: cast_nullable_to_non_nullable
as String?,yearsOfExperience: freezed == yearsOfExperience ? _self.yearsOfExperience : yearsOfExperience // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$DriverTripSummary {

 String get tripId; String get routeId; String get routeName; String get originStopName; String get destinationStopName; DateTime get scheduledDepartureAt; DateTime? get scheduledArrivalAt;@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus get status; String? get vehicleId; String? get vehicleRegistrationNumber; int get seatsTotal;/// Paid seats on the manifest, including passengers who got off.
 int get seatsBooked;/// Tickets scanned so far.
 int get boardedCount;/// The driver's answer; null when no driver is assigned.
@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer? get driverResponse;
/// Create a copy of DriverTripSummary
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverTripSummaryCopyWith<DriverTripSummary> get copyWith => _$DriverTripSummaryCopyWithImpl<DriverTripSummary>(this as DriverTripSummary, _$identity);

  /// Serializes this DriverTripSummary to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverTripSummary&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeId, routeId) || other.routeId == routeId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.scheduledDepartureAt, scheduledDepartureAt) || other.scheduledDepartureAt == scheduledDepartureAt)&&(identical(other.scheduledArrivalAt, scheduledArrivalAt) || other.scheduledArrivalAt == scheduledArrivalAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.vehicleRegistrationNumber, vehicleRegistrationNumber) || other.vehicleRegistrationNumber == vehicleRegistrationNumber)&&(identical(other.seatsTotal, seatsTotal) || other.seatsTotal == seatsTotal)&&(identical(other.seatsBooked, seatsBooked) || other.seatsBooked == seatsBooked)&&(identical(other.boardedCount, boardedCount) || other.boardedCount == boardedCount)&&(identical(other.driverResponse, driverResponse) || other.driverResponse == driverResponse));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeId,routeName,originStopName,destinationStopName,scheduledDepartureAt,scheduledArrivalAt,status,vehicleId,vehicleRegistrationNumber,seatsTotal,seatsBooked,boardedCount,driverResponse);



}

/// @nodoc
abstract mixin class $DriverTripSummaryCopyWith<$Res>  {
  factory $DriverTripSummaryCopyWith(DriverTripSummary value, $Res Function(DriverTripSummary) _then) = _$DriverTripSummaryCopyWithImpl;
@useResult
$Res call({
 String tripId, String routeId, String routeName, String originStopName, String destinationStopName, DateTime scheduledDepartureAt, DateTime? scheduledArrivalAt,@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus status, String? vehicleId, String? vehicleRegistrationNumber, int seatsTotal, int seatsBooked, int boardedCount,@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer? driverResponse
});




}
/// @nodoc
class _$DriverTripSummaryCopyWithImpl<$Res>
    implements $DriverTripSummaryCopyWith<$Res> {
  _$DriverTripSummaryCopyWithImpl(this._self, this._then);

  final DriverTripSummary _self;
  final $Res Function(DriverTripSummary) _then;

/// Create a copy of DriverTripSummary
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tripId = null,Object? routeId = null,Object? routeName = null,Object? originStopName = null,Object? destinationStopName = null,Object? scheduledDepartureAt = null,Object? scheduledArrivalAt = freezed,Object? status = null,Object? vehicleId = freezed,Object? vehicleRegistrationNumber = freezed,Object? seatsTotal = null,Object? seatsBooked = null,Object? boardedCount = null,Object? driverResponse = freezed,}) {
  return _then(DriverTripSummary(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeId: null == routeId ? _self.routeId : routeId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,originStopName: null == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String,destinationStopName: null == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String,scheduledDepartureAt: null == scheduledDepartureAt ? _self.scheduledDepartureAt : scheduledDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledArrivalAt: freezed == scheduledArrivalAt ? _self.scheduledArrivalAt : scheduledArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,vehicleId: freezed == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String?,vehicleRegistrationNumber: freezed == vehicleRegistrationNumber ? _self.vehicleRegistrationNumber : vehicleRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,seatsTotal: null == seatsTotal ? _self.seatsTotal : seatsTotal // ignore: cast_nullable_to_non_nullable
as int,seatsBooked: null == seatsBooked ? _self.seatsBooked : seatsBooked // ignore: cast_nullable_to_non_nullable
as int,boardedCount: null == boardedCount ? _self.boardedCount : boardedCount // ignore: cast_nullable_to_non_nullable
as int,driverResponse: freezed == driverResponse ? _self.driverResponse : driverResponse // ignore: cast_nullable_to_non_nullable
as TripAnswer?,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverTripSummary].
extension DriverTripSummaryPatterns on DriverTripSummary {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverTripSummary value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverTripSummary() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverTripSummary value)  $default,){
final _that = this;
switch (_that) {
case _DriverTripSummary():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverTripSummary value)?  $default,){
final _that = this;
switch (_that) {
case _DriverTripSummary() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tripId,  String routeId,  String routeName,  String originStopName,  String destinationStopName,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status,  String? vehicleId,  String? vehicleRegistrationNumber,  int seatsTotal,  int seatsBooked,  int boardedCount, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer? driverResponse)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverTripSummary() when $default != null:
return $default(_that.tripId,_that.routeId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.status,_that.vehicleId,_that.vehicleRegistrationNumber,_that.seatsTotal,_that.seatsBooked,_that.boardedCount,_that.driverResponse);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tripId,  String routeId,  String routeName,  String originStopName,  String destinationStopName,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status,  String? vehicleId,  String? vehicleRegistrationNumber,  int seatsTotal,  int seatsBooked,  int boardedCount, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer? driverResponse)  $default,) {final _that = this;
switch (_that) {
case _DriverTripSummary():
return $default(_that.tripId,_that.routeId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.status,_that.vehicleId,_that.vehicleRegistrationNumber,_that.seatsTotal,_that.seatsBooked,_that.boardedCount,_that.driverResponse);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tripId,  String routeId,  String routeName,  String originStopName,  String destinationStopName,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status,  String? vehicleId,  String? vehicleRegistrationNumber,  int seatsTotal,  int seatsBooked,  int boardedCount, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer? driverResponse)?  $default,) {final _that = this;
switch (_that) {
case _DriverTripSummary() when $default != null:
return $default(_that.tripId,_that.routeId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.status,_that.vehicleId,_that.vehicleRegistrationNumber,_that.seatsTotal,_that.seatsBooked,_that.boardedCount,_that.driverResponse);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverTripSummary implements DriverTripSummary {
  const _DriverTripSummary({required this.tripId, required this.routeId, required this.routeName, required this.originStopName, required this.destinationStopName, required this.scheduledDepartureAt, this.scheduledArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled) required this.status, this.vehicleId, this.vehicleRegistrationNumber, required this.seatsTotal, required this.seatsBooked, required this.boardedCount, @JsonKey(unknownEnumValue: TripAnswer.pending) this.driverResponse});
  factory _DriverTripSummary.fromJson(Map<String, dynamic> json) => _$DriverTripSummaryFromJson(json);

@override final  String tripId;
@override final  String routeId;
@override final  String routeName;
@override final  String originStopName;
@override final  String destinationStopName;
@override final  DateTime scheduledDepartureAt;
@override final  DateTime? scheduledArrivalAt;
@override@JsonKey(unknownEnumValue: TripStatus.scheduled) final  TripStatus status;
@override final  String? vehicleId;
@override final  String? vehicleRegistrationNumber;
@override final  int seatsTotal;
/// Paid seats on the manifest, including passengers who got off.
@override final  int seatsBooked;
/// Tickets scanned so far.
@override final  int boardedCount;
/// The driver's answer; null when no driver is assigned.
@override@JsonKey(unknownEnumValue: TripAnswer.pending) final  TripAnswer? driverResponse;

/// Create a copy of DriverTripSummary
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverTripSummaryCopyWith<_DriverTripSummary> get copyWith => __$DriverTripSummaryCopyWithImpl<_DriverTripSummary>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverTripSummaryToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverTripSummary&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeId, routeId) || other.routeId == routeId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.scheduledDepartureAt, scheduledDepartureAt) || other.scheduledDepartureAt == scheduledDepartureAt)&&(identical(other.scheduledArrivalAt, scheduledArrivalAt) || other.scheduledArrivalAt == scheduledArrivalAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.vehicleRegistrationNumber, vehicleRegistrationNumber) || other.vehicleRegistrationNumber == vehicleRegistrationNumber)&&(identical(other.seatsTotal, seatsTotal) || other.seatsTotal == seatsTotal)&&(identical(other.seatsBooked, seatsBooked) || other.seatsBooked == seatsBooked)&&(identical(other.boardedCount, boardedCount) || other.boardedCount == boardedCount)&&(identical(other.driverResponse, driverResponse) || other.driverResponse == driverResponse));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeId,routeName,originStopName,destinationStopName,scheduledDepartureAt,scheduledArrivalAt,status,vehicleId,vehicleRegistrationNumber,seatsTotal,seatsBooked,boardedCount,driverResponse);



}

/// @nodoc
abstract mixin class _$DriverTripSummaryCopyWith<$Res> implements $DriverTripSummaryCopyWith<$Res> {
  factory _$DriverTripSummaryCopyWith(_DriverTripSummary value, $Res Function(_DriverTripSummary) _then) = __$DriverTripSummaryCopyWithImpl;
@override @useResult
$Res call({
 String tripId, String routeId, String routeName, String originStopName, String destinationStopName, DateTime scheduledDepartureAt, DateTime? scheduledArrivalAt,@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus status, String? vehicleId, String? vehicleRegistrationNumber, int seatsTotal, int seatsBooked, int boardedCount,@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer? driverResponse
});




}
/// @nodoc
class __$DriverTripSummaryCopyWithImpl<$Res>
    implements _$DriverTripSummaryCopyWith<$Res> {
  __$DriverTripSummaryCopyWithImpl(this._self, this._then);

  final _DriverTripSummary _self;
  final $Res Function(_DriverTripSummary) _then;

/// Create a copy of DriverTripSummary
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tripId = null,Object? routeId = null,Object? routeName = null,Object? originStopName = null,Object? destinationStopName = null,Object? scheduledDepartureAt = null,Object? scheduledArrivalAt = freezed,Object? status = null,Object? vehicleId = freezed,Object? vehicleRegistrationNumber = freezed,Object? seatsTotal = null,Object? seatsBooked = null,Object? boardedCount = null,Object? driverResponse = freezed,}) {
  return _then(_DriverTripSummary(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeId: null == routeId ? _self.routeId : routeId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,originStopName: null == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String,destinationStopName: null == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String,scheduledDepartureAt: null == scheduledDepartureAt ? _self.scheduledDepartureAt : scheduledDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledArrivalAt: freezed == scheduledArrivalAt ? _self.scheduledArrivalAt : scheduledArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,vehicleId: freezed == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String?,vehicleRegistrationNumber: freezed == vehicleRegistrationNumber ? _self.vehicleRegistrationNumber : vehicleRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,seatsTotal: null == seatsTotal ? _self.seatsTotal : seatsTotal // ignore: cast_nullable_to_non_nullable
as int,seatsBooked: null == seatsBooked ? _self.seatsBooked : seatsBooked // ignore: cast_nullable_to_non_nullable
as int,boardedCount: null == boardedCount ? _self.boardedCount : boardedCount // ignore: cast_nullable_to_non_nullable
as int,driverResponse: freezed == driverResponse ? _self.driverResponse : driverResponse // ignore: cast_nullable_to_non_nullable
as TripAnswer?,
  ));
}


}


/// @nodoc
mixin _$TripStateResponse {

 String get id; String get routeId; String? get routeScheduleId; DateTime get scheduledDepartureAt; DateTime? get scheduledArrivalAt; DateTime? get actualDepartureAt; DateTime? get actualArrivalAt;@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus get status;@JsonKey(fromJson: decimalString) String get fareAmount; DateTime get createdAt;
/// Create a copy of TripStateResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TripStateResponseCopyWith<TripStateResponse> get copyWith => _$TripStateResponseCopyWithImpl<TripStateResponse>(this as TripStateResponse, _$identity);

  /// Serializes this TripStateResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TripStateResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.routeId, routeId) || other.routeId == routeId)&&(identical(other.routeScheduleId, routeScheduleId) || other.routeScheduleId == routeScheduleId)&&(identical(other.scheduledDepartureAt, scheduledDepartureAt) || other.scheduledDepartureAt == scheduledDepartureAt)&&(identical(other.scheduledArrivalAt, scheduledArrivalAt) || other.scheduledArrivalAt == scheduledArrivalAt)&&(identical(other.actualDepartureAt, actualDepartureAt) || other.actualDepartureAt == actualDepartureAt)&&(identical(other.actualArrivalAt, actualArrivalAt) || other.actualArrivalAt == actualArrivalAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.fareAmount, fareAmount) || other.fareAmount == fareAmount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,routeId,routeScheduleId,scheduledDepartureAt,scheduledArrivalAt,actualDepartureAt,actualArrivalAt,status,fareAmount,createdAt);



}

/// @nodoc
abstract mixin class $TripStateResponseCopyWith<$Res>  {
  factory $TripStateResponseCopyWith(TripStateResponse value, $Res Function(TripStateResponse) _then) = _$TripStateResponseCopyWithImpl;
@useResult
$Res call({
 String id, String routeId, String? routeScheduleId, DateTime scheduledDepartureAt, DateTime? scheduledArrivalAt, DateTime? actualDepartureAt, DateTime? actualArrivalAt,@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus status,@JsonKey(fromJson: decimalString) String fareAmount, DateTime createdAt
});




}
/// @nodoc
class _$TripStateResponseCopyWithImpl<$Res>
    implements $TripStateResponseCopyWith<$Res> {
  _$TripStateResponseCopyWithImpl(this._self, this._then);

  final TripStateResponse _self;
  final $Res Function(TripStateResponse) _then;

/// Create a copy of TripStateResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? routeId = null,Object? routeScheduleId = freezed,Object? scheduledDepartureAt = null,Object? scheduledArrivalAt = freezed,Object? actualDepartureAt = freezed,Object? actualArrivalAt = freezed,Object? status = null,Object? fareAmount = null,Object? createdAt = null,}) {
  return _then(TripStateResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,routeId: null == routeId ? _self.routeId : routeId // ignore: cast_nullable_to_non_nullable
as String,routeScheduleId: freezed == routeScheduleId ? _self.routeScheduleId : routeScheduleId // ignore: cast_nullable_to_non_nullable
as String?,scheduledDepartureAt: null == scheduledDepartureAt ? _self.scheduledDepartureAt : scheduledDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledArrivalAt: freezed == scheduledArrivalAt ? _self.scheduledArrivalAt : scheduledArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,actualDepartureAt: freezed == actualDepartureAt ? _self.actualDepartureAt : actualDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime?,actualArrivalAt: freezed == actualArrivalAt ? _self.actualArrivalAt : actualArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,fareAmount: null == fareAmount ? _self.fareAmount : fareAmount // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [TripStateResponse].
extension TripStateResponsePatterns on TripStateResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TripStateResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TripStateResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TripStateResponse value)  $default,){
final _that = this;
switch (_that) {
case _TripStateResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TripStateResponse value)?  $default,){
final _that = this;
switch (_that) {
case _TripStateResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String routeId,  String? routeScheduleId,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt,  DateTime? actualDepartureAt,  DateTime? actualArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status, @JsonKey(fromJson: decimalString)  String fareAmount,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TripStateResponse() when $default != null:
return $default(_that.id,_that.routeId,_that.routeScheduleId,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.actualDepartureAt,_that.actualArrivalAt,_that.status,_that.fareAmount,_that.createdAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String routeId,  String? routeScheduleId,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt,  DateTime? actualDepartureAt,  DateTime? actualArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status, @JsonKey(fromJson: decimalString)  String fareAmount,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _TripStateResponse():
return $default(_that.id,_that.routeId,_that.routeScheduleId,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.actualDepartureAt,_that.actualArrivalAt,_that.status,_that.fareAmount,_that.createdAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String routeId,  String? routeScheduleId,  DateTime scheduledDepartureAt,  DateTime? scheduledArrivalAt,  DateTime? actualDepartureAt,  DateTime? actualArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled)  TripStatus status, @JsonKey(fromJson: decimalString)  String fareAmount,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _TripStateResponse() when $default != null:
return $default(_that.id,_that.routeId,_that.routeScheduleId,_that.scheduledDepartureAt,_that.scheduledArrivalAt,_that.actualDepartureAt,_that.actualArrivalAt,_that.status,_that.fareAmount,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TripStateResponse implements TripStateResponse {
  const _TripStateResponse({required this.id, required this.routeId, this.routeScheduleId, required this.scheduledDepartureAt, this.scheduledArrivalAt, this.actualDepartureAt, this.actualArrivalAt, @JsonKey(unknownEnumValue: TripStatus.scheduled) required this.status, @JsonKey(fromJson: decimalString) required this.fareAmount, required this.createdAt});
  factory _TripStateResponse.fromJson(Map<String, dynamic> json) => _$TripStateResponseFromJson(json);

@override final  String id;
@override final  String routeId;
@override final  String? routeScheduleId;
@override final  DateTime scheduledDepartureAt;
@override final  DateTime? scheduledArrivalAt;
@override final  DateTime? actualDepartureAt;
@override final  DateTime? actualArrivalAt;
@override@JsonKey(unknownEnumValue: TripStatus.scheduled) final  TripStatus status;
@override@JsonKey(fromJson: decimalString) final  String fareAmount;
@override final  DateTime createdAt;

/// Create a copy of TripStateResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TripStateResponseCopyWith<_TripStateResponse> get copyWith => __$TripStateResponseCopyWithImpl<_TripStateResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TripStateResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TripStateResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.routeId, routeId) || other.routeId == routeId)&&(identical(other.routeScheduleId, routeScheduleId) || other.routeScheduleId == routeScheduleId)&&(identical(other.scheduledDepartureAt, scheduledDepartureAt) || other.scheduledDepartureAt == scheduledDepartureAt)&&(identical(other.scheduledArrivalAt, scheduledArrivalAt) || other.scheduledArrivalAt == scheduledArrivalAt)&&(identical(other.actualDepartureAt, actualDepartureAt) || other.actualDepartureAt == actualDepartureAt)&&(identical(other.actualArrivalAt, actualArrivalAt) || other.actualArrivalAt == actualArrivalAt)&&(identical(other.status, status) || other.status == status)&&(identical(other.fareAmount, fareAmount) || other.fareAmount == fareAmount)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,routeId,routeScheduleId,scheduledDepartureAt,scheduledArrivalAt,actualDepartureAt,actualArrivalAt,status,fareAmount,createdAt);



}

/// @nodoc
abstract mixin class _$TripStateResponseCopyWith<$Res> implements $TripStateResponseCopyWith<$Res> {
  factory _$TripStateResponseCopyWith(_TripStateResponse value, $Res Function(_TripStateResponse) _then) = __$TripStateResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String routeId, String? routeScheduleId, DateTime scheduledDepartureAt, DateTime? scheduledArrivalAt, DateTime? actualDepartureAt, DateTime? actualArrivalAt,@JsonKey(unknownEnumValue: TripStatus.scheduled) TripStatus status,@JsonKey(fromJson: decimalString) String fareAmount, DateTime createdAt
});




}
/// @nodoc
class __$TripStateResponseCopyWithImpl<$Res>
    implements _$TripStateResponseCopyWith<$Res> {
  __$TripStateResponseCopyWithImpl(this._self, this._then);

  final _TripStateResponse _self;
  final $Res Function(_TripStateResponse) _then;

/// Create a copy of TripStateResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? routeId = null,Object? routeScheduleId = freezed,Object? scheduledDepartureAt = null,Object? scheduledArrivalAt = freezed,Object? actualDepartureAt = freezed,Object? actualArrivalAt = freezed,Object? status = null,Object? fareAmount = null,Object? createdAt = null,}) {
  return _then(_TripStateResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,routeId: null == routeId ? _self.routeId : routeId // ignore: cast_nullable_to_non_nullable
as String,routeScheduleId: freezed == routeScheduleId ? _self.routeScheduleId : routeScheduleId // ignore: cast_nullable_to_non_nullable
as String?,scheduledDepartureAt: null == scheduledDepartureAt ? _self.scheduledDepartureAt : scheduledDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,scheduledArrivalAt: freezed == scheduledArrivalAt ? _self.scheduledArrivalAt : scheduledArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,actualDepartureAt: freezed == actualDepartureAt ? _self.actualDepartureAt : actualDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime?,actualArrivalAt: freezed == actualArrivalAt ? _self.actualArrivalAt : actualArrivalAt // ignore: cast_nullable_to_non_nullable
as DateTime?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,fareAmount: null == fareAmount ? _self.fareAmount : fareAmount // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$TripAnswerResponse {

 String get tripId; String get driverId;@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer get response; DateTime? get respondedAt; String? get responseReason;/// False once declined: the trip has no driver.
 bool get isActive;
/// Create a copy of TripAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TripAnswerResponseCopyWith<TripAnswerResponse> get copyWith => _$TripAnswerResponseCopyWithImpl<TripAnswerResponse>(this as TripAnswerResponse, _$identity);

  /// Serializes this TripAnswerResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TripAnswerResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.response, response) || other.response == response)&&(identical(other.respondedAt, respondedAt) || other.respondedAt == respondedAt)&&(identical(other.responseReason, responseReason) || other.responseReason == responseReason)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,driverId,response,respondedAt,responseReason,isActive);



}

/// @nodoc
abstract mixin class $TripAnswerResponseCopyWith<$Res>  {
  factory $TripAnswerResponseCopyWith(TripAnswerResponse value, $Res Function(TripAnswerResponse) _then) = _$TripAnswerResponseCopyWithImpl;
@useResult
$Res call({
 String tripId, String driverId,@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer response, DateTime? respondedAt, String? responseReason, bool isActive
});




}
/// @nodoc
class _$TripAnswerResponseCopyWithImpl<$Res>
    implements $TripAnswerResponseCopyWith<$Res> {
  _$TripAnswerResponseCopyWithImpl(this._self, this._then);

  final TripAnswerResponse _self;
  final $Res Function(TripAnswerResponse) _then;

/// Create a copy of TripAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tripId = null,Object? driverId = null,Object? response = null,Object? respondedAt = freezed,Object? responseReason = freezed,Object? isActive = null,}) {
  return _then(TripAnswerResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,response: null == response ? _self.response : response // ignore: cast_nullable_to_non_nullable
as TripAnswer,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,responseReason: freezed == responseReason ? _self.responseReason : responseReason // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [TripAnswerResponse].
extension TripAnswerResponsePatterns on TripAnswerResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TripAnswerResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TripAnswerResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TripAnswerResponse value)  $default,){
final _that = this;
switch (_that) {
case _TripAnswerResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TripAnswerResponse value)?  $default,){
final _that = this;
switch (_that) {
case _TripAnswerResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tripId,  String driverId, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer response,  DateTime? respondedAt,  String? responseReason,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TripAnswerResponse() when $default != null:
return $default(_that.tripId,_that.driverId,_that.response,_that.respondedAt,_that.responseReason,_that.isActive);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tripId,  String driverId, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer response,  DateTime? respondedAt,  String? responseReason,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _TripAnswerResponse():
return $default(_that.tripId,_that.driverId,_that.response,_that.respondedAt,_that.responseReason,_that.isActive);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tripId,  String driverId, @JsonKey(unknownEnumValue: TripAnswer.pending)  TripAnswer response,  DateTime? respondedAt,  String? responseReason,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _TripAnswerResponse() when $default != null:
return $default(_that.tripId,_that.driverId,_that.response,_that.respondedAt,_that.responseReason,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TripAnswerResponse implements TripAnswerResponse {
  const _TripAnswerResponse({required this.tripId, required this.driverId, @JsonKey(unknownEnumValue: TripAnswer.pending) required this.response, this.respondedAt, this.responseReason, required this.isActive});
  factory _TripAnswerResponse.fromJson(Map<String, dynamic> json) => _$TripAnswerResponseFromJson(json);

@override final  String tripId;
@override final  String driverId;
@override@JsonKey(unknownEnumValue: TripAnswer.pending) final  TripAnswer response;
@override final  DateTime? respondedAt;
@override final  String? responseReason;
/// False once declined: the trip has no driver.
@override final  bool isActive;

/// Create a copy of TripAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TripAnswerResponseCopyWith<_TripAnswerResponse> get copyWith => __$TripAnswerResponseCopyWithImpl<_TripAnswerResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TripAnswerResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TripAnswerResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.response, response) || other.response == response)&&(identical(other.respondedAt, respondedAt) || other.respondedAt == respondedAt)&&(identical(other.responseReason, responseReason) || other.responseReason == responseReason)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,driverId,response,respondedAt,responseReason,isActive);



}

/// @nodoc
abstract mixin class _$TripAnswerResponseCopyWith<$Res> implements $TripAnswerResponseCopyWith<$Res> {
  factory _$TripAnswerResponseCopyWith(_TripAnswerResponse value, $Res Function(_TripAnswerResponse) _then) = __$TripAnswerResponseCopyWithImpl;
@override @useResult
$Res call({
 String tripId, String driverId,@JsonKey(unknownEnumValue: TripAnswer.pending) TripAnswer response, DateTime? respondedAt, String? responseReason, bool isActive
});




}
/// @nodoc
class __$TripAnswerResponseCopyWithImpl<$Res>
    implements _$TripAnswerResponseCopyWith<$Res> {
  __$TripAnswerResponseCopyWithImpl(this._self, this._then);

  final _TripAnswerResponse _self;
  final $Res Function(_TripAnswerResponse) _then;

/// Create a copy of TripAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tripId = null,Object? driverId = null,Object? response = null,Object? respondedAt = freezed,Object? responseReason = freezed,Object? isActive = null,}) {
  return _then(_TripAnswerResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,response: null == response ? _self.response : response // ignore: cast_nullable_to_non_nullable
as TripAnswer,respondedAt: freezed == respondedAt ? _self.respondedAt : respondedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,responseReason: freezed == responseReason ? _self.responseReason : responseReason // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$BookingRequestResponse {

 String get offerId; String get bookingId; String get bookingReference; String get tripId; DateTime get tripDepartureAt; String? get driverId; DateTime get expiresAt; int get secondsLeft; int get passengerCount; String? get passengerName; List<String> get seatNumbers; String? get originStopId;/// Null: from the route's first stop.
 String? get originStopName; String? get destinationStopId;/// Null: to the route's last stop.
 String? get destinationStopName;@JsonKey(fromJson: decimalString) String get fareAmount;/// 1 on the trip the passenger chose; 2 or more once moved.
 int get attempt;/// The driver's share, an estimate until the ride ends.
@JsonKey(fromJson: decimalString) String get driverEarning;@JsonKey(fromJson: decimalStringOrNull) String? get distanceKm; int? get durationMinutes;/// How drivers rated whoever booked, on average; null: not rated yet.
@JsonKey(fromJson: decimalStringOrNull) String? get passengerRating; int get passengerRatingCount;
/// Create a copy of BookingRequestResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BookingRequestResponseCopyWith<BookingRequestResponse> get copyWith => _$BookingRequestResponseCopyWithImpl<BookingRequestResponse>(this as BookingRequestResponse, _$identity);

  /// Serializes this BookingRequestResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BookingRequestResponse&&(identical(other.offerId, offerId) || other.offerId == offerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.tripDepartureAt, tripDepartureAt) || other.tripDepartureAt == tripDepartureAt)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.secondsLeft, secondsLeft) || other.secondsLeft == secondsLeft)&&(identical(other.passengerCount, passengerCount) || other.passengerCount == passengerCount)&&(identical(other.passengerName, passengerName) || other.passengerName == passengerName)&&const DeepCollectionEquality().equals(other.seatNumbers, seatNumbers)&&(identical(other.originStopId, originStopId) || other.originStopId == originStopId)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopId, destinationStopId) || other.destinationStopId == destinationStopId)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.fareAmount, fareAmount) || other.fareAmount == fareAmount)&&(identical(other.attempt, attempt) || other.attempt == attempt)&&(identical(other.driverEarning, driverEarning) || other.driverEarning == driverEarning)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.passengerRating, passengerRating) || other.passengerRating == passengerRating)&&(identical(other.passengerRatingCount, passengerRatingCount) || other.passengerRatingCount == passengerRatingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,offerId,bookingId,bookingReference,tripId,tripDepartureAt,driverId,expiresAt,secondsLeft,passengerCount,passengerName,const DeepCollectionEquality().hash(seatNumbers),originStopId,originStopName,destinationStopId,destinationStopName,fareAmount,attempt,driverEarning,distanceKm,durationMinutes,passengerRating,passengerRatingCount]);



}

/// @nodoc
abstract mixin class $BookingRequestResponseCopyWith<$Res>  {
  factory $BookingRequestResponseCopyWith(BookingRequestResponse value, $Res Function(BookingRequestResponse) _then) = _$BookingRequestResponseCopyWithImpl;
@useResult
$Res call({
 String offerId, String bookingId, String bookingReference, String tripId, DateTime tripDepartureAt, String? driverId, DateTime expiresAt, int secondsLeft, int passengerCount, String? passengerName, List<String> seatNumbers, String? originStopId, String? originStopName, String? destinationStopId, String? destinationStopName,@JsonKey(fromJson: decimalString) String fareAmount, int attempt,@JsonKey(fromJson: decimalString) String driverEarning,@JsonKey(fromJson: decimalStringOrNull) String? distanceKm, int? durationMinutes,@JsonKey(fromJson: decimalStringOrNull) String? passengerRating, int passengerRatingCount
});




}
/// @nodoc
class _$BookingRequestResponseCopyWithImpl<$Res>
    implements $BookingRequestResponseCopyWith<$Res> {
  _$BookingRequestResponseCopyWithImpl(this._self, this._then);

  final BookingRequestResponse _self;
  final $Res Function(BookingRequestResponse) _then;

/// Create a copy of BookingRequestResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? offerId = null,Object? bookingId = null,Object? bookingReference = null,Object? tripId = null,Object? tripDepartureAt = null,Object? driverId = freezed,Object? expiresAt = null,Object? secondsLeft = null,Object? passengerCount = null,Object? passengerName = freezed,Object? seatNumbers = null,Object? originStopId = freezed,Object? originStopName = freezed,Object? destinationStopId = freezed,Object? destinationStopName = freezed,Object? fareAmount = null,Object? attempt = null,Object? driverEarning = null,Object? distanceKm = freezed,Object? durationMinutes = freezed,Object? passengerRating = freezed,Object? passengerRatingCount = null,}) {
  return _then(BookingRequestResponse(
offerId: null == offerId ? _self.offerId : offerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,tripDepartureAt: null == tripDepartureAt ? _self.tripDepartureAt : tripDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,driverId: freezed == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,secondsLeft: null == secondsLeft ? _self.secondsLeft : secondsLeft // ignore: cast_nullable_to_non_nullable
as int,passengerCount: null == passengerCount ? _self.passengerCount : passengerCount // ignore: cast_nullable_to_non_nullable
as int,passengerName: freezed == passengerName ? _self.passengerName : passengerName // ignore: cast_nullable_to_non_nullable
as String?,seatNumbers: null == seatNumbers ? _self.seatNumbers : seatNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,originStopId: freezed == originStopId ? _self.originStopId : originStopId // ignore: cast_nullable_to_non_nullable
as String?,originStopName: freezed == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String?,destinationStopId: freezed == destinationStopId ? _self.destinationStopId : destinationStopId // ignore: cast_nullable_to_non_nullable
as String?,destinationStopName: freezed == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String?,fareAmount: null == fareAmount ? _self.fareAmount : fareAmount // ignore: cast_nullable_to_non_nullable
as String,attempt: null == attempt ? _self.attempt : attempt // ignore: cast_nullable_to_non_nullable
as int,driverEarning: null == driverEarning ? _self.driverEarning : driverEarning // ignore: cast_nullable_to_non_nullable
as String,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as String?,durationMinutes: freezed == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int?,passengerRating: freezed == passengerRating ? _self.passengerRating : passengerRating // ignore: cast_nullable_to_non_nullable
as String?,passengerRatingCount: null == passengerRatingCount ? _self.passengerRatingCount : passengerRatingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BookingRequestResponse].
extension BookingRequestResponsePatterns on BookingRequestResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BookingRequestResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BookingRequestResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BookingRequestResponse value)  $default,){
final _that = this;
switch (_that) {
case _BookingRequestResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BookingRequestResponse value)?  $default,){
final _that = this;
switch (_that) {
case _BookingRequestResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String offerId,  String bookingId,  String bookingReference,  String tripId,  DateTime tripDepartureAt,  String? driverId,  DateTime expiresAt,  int secondsLeft,  int passengerCount,  String? passengerName,  List<String> seatNumbers,  String? originStopId,  String? originStopName,  String? destinationStopId,  String? destinationStopName, @JsonKey(fromJson: decimalString)  String fareAmount,  int attempt, @JsonKey(fromJson: decimalString)  String driverEarning, @JsonKey(fromJson: decimalStringOrNull)  String? distanceKm,  int? durationMinutes, @JsonKey(fromJson: decimalStringOrNull)  String? passengerRating,  int passengerRatingCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BookingRequestResponse() when $default != null:
return $default(_that.offerId,_that.bookingId,_that.bookingReference,_that.tripId,_that.tripDepartureAt,_that.driverId,_that.expiresAt,_that.secondsLeft,_that.passengerCount,_that.passengerName,_that.seatNumbers,_that.originStopId,_that.originStopName,_that.destinationStopId,_that.destinationStopName,_that.fareAmount,_that.attempt,_that.driverEarning,_that.distanceKm,_that.durationMinutes,_that.passengerRating,_that.passengerRatingCount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String offerId,  String bookingId,  String bookingReference,  String tripId,  DateTime tripDepartureAt,  String? driverId,  DateTime expiresAt,  int secondsLeft,  int passengerCount,  String? passengerName,  List<String> seatNumbers,  String? originStopId,  String? originStopName,  String? destinationStopId,  String? destinationStopName, @JsonKey(fromJson: decimalString)  String fareAmount,  int attempt, @JsonKey(fromJson: decimalString)  String driverEarning, @JsonKey(fromJson: decimalStringOrNull)  String? distanceKm,  int? durationMinutes, @JsonKey(fromJson: decimalStringOrNull)  String? passengerRating,  int passengerRatingCount)  $default,) {final _that = this;
switch (_that) {
case _BookingRequestResponse():
return $default(_that.offerId,_that.bookingId,_that.bookingReference,_that.tripId,_that.tripDepartureAt,_that.driverId,_that.expiresAt,_that.secondsLeft,_that.passengerCount,_that.passengerName,_that.seatNumbers,_that.originStopId,_that.originStopName,_that.destinationStopId,_that.destinationStopName,_that.fareAmount,_that.attempt,_that.driverEarning,_that.distanceKm,_that.durationMinutes,_that.passengerRating,_that.passengerRatingCount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String offerId,  String bookingId,  String bookingReference,  String tripId,  DateTime tripDepartureAt,  String? driverId,  DateTime expiresAt,  int secondsLeft,  int passengerCount,  String? passengerName,  List<String> seatNumbers,  String? originStopId,  String? originStopName,  String? destinationStopId,  String? destinationStopName, @JsonKey(fromJson: decimalString)  String fareAmount,  int attempt, @JsonKey(fromJson: decimalString)  String driverEarning, @JsonKey(fromJson: decimalStringOrNull)  String? distanceKm,  int? durationMinutes, @JsonKey(fromJson: decimalStringOrNull)  String? passengerRating,  int passengerRatingCount)?  $default,) {final _that = this;
switch (_that) {
case _BookingRequestResponse() when $default != null:
return $default(_that.offerId,_that.bookingId,_that.bookingReference,_that.tripId,_that.tripDepartureAt,_that.driverId,_that.expiresAt,_that.secondsLeft,_that.passengerCount,_that.passengerName,_that.seatNumbers,_that.originStopId,_that.originStopName,_that.destinationStopId,_that.destinationStopName,_that.fareAmount,_that.attempt,_that.driverEarning,_that.distanceKm,_that.durationMinutes,_that.passengerRating,_that.passengerRatingCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BookingRequestResponse implements BookingRequestResponse {
  const _BookingRequestResponse({required this.offerId, required this.bookingId, required this.bookingReference, required this.tripId, required this.tripDepartureAt, this.driverId, required this.expiresAt, required this.secondsLeft, required this.passengerCount, this.passengerName, required  List<String> seatNumbers, this.originStopId, this.originStopName, this.destinationStopId, this.destinationStopName, @JsonKey(fromJson: decimalString) required this.fareAmount, required this.attempt, @JsonKey(fromJson: decimalString) required this.driverEarning, @JsonKey(fromJson: decimalStringOrNull) this.distanceKm, this.durationMinutes, @JsonKey(fromJson: decimalStringOrNull) this.passengerRating, this.passengerRatingCount = 0}): _seatNumbers = seatNumbers;
  factory _BookingRequestResponse.fromJson(Map<String, dynamic> json) => _$BookingRequestResponseFromJson(json);

@override final  String offerId;
@override final  String bookingId;
@override final  String bookingReference;
@override final  String tripId;
@override final  DateTime tripDepartureAt;
@override final  String? driverId;
@override final  DateTime expiresAt;
@override final  int secondsLeft;
@override final  int passengerCount;
@override final  String? passengerName;
 final  List<String> _seatNumbers;
@override List<String> get seatNumbers {
  if (_seatNumbers is EqualUnmodifiableListView) return _seatNumbers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_seatNumbers);
}

@override final  String? originStopId;
/// Null: from the route's first stop.
@override final  String? originStopName;
@override final  String? destinationStopId;
/// Null: to the route's last stop.
@override final  String? destinationStopName;
@override@JsonKey(fromJson: decimalString) final  String fareAmount;
/// 1 on the trip the passenger chose; 2 or more once moved.
@override final  int attempt;
/// The driver's share, an estimate until the ride ends.
@override@JsonKey(fromJson: decimalString) final  String driverEarning;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? distanceKm;
@override final  int? durationMinutes;
/// How drivers rated whoever booked, on average; null: not rated yet.
@override@JsonKey(fromJson: decimalStringOrNull) final  String? passengerRating;
@override@JsonKey() final  int passengerRatingCount;

/// Create a copy of BookingRequestResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BookingRequestResponseCopyWith<_BookingRequestResponse> get copyWith => __$BookingRequestResponseCopyWithImpl<_BookingRequestResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BookingRequestResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BookingRequestResponse&&(identical(other.offerId, offerId) || other.offerId == offerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.tripDepartureAt, tripDepartureAt) || other.tripDepartureAt == tripDepartureAt)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.secondsLeft, secondsLeft) || other.secondsLeft == secondsLeft)&&(identical(other.passengerCount, passengerCount) || other.passengerCount == passengerCount)&&(identical(other.passengerName, passengerName) || other.passengerName == passengerName)&&const DeepCollectionEquality().equals(other._seatNumbers, _seatNumbers)&&(identical(other.originStopId, originStopId) || other.originStopId == originStopId)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopId, destinationStopId) || other.destinationStopId == destinationStopId)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.fareAmount, fareAmount) || other.fareAmount == fareAmount)&&(identical(other.attempt, attempt) || other.attempt == attempt)&&(identical(other.driverEarning, driverEarning) || other.driverEarning == driverEarning)&&(identical(other.distanceKm, distanceKm) || other.distanceKm == distanceKm)&&(identical(other.durationMinutes, durationMinutes) || other.durationMinutes == durationMinutes)&&(identical(other.passengerRating, passengerRating) || other.passengerRating == passengerRating)&&(identical(other.passengerRatingCount, passengerRatingCount) || other.passengerRatingCount == passengerRatingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hashAll([runtimeType,offerId,bookingId,bookingReference,tripId,tripDepartureAt,driverId,expiresAt,secondsLeft,passengerCount,passengerName,const DeepCollectionEquality().hash(_seatNumbers),originStopId,originStopName,destinationStopId,destinationStopName,fareAmount,attempt,driverEarning,distanceKm,durationMinutes,passengerRating,passengerRatingCount]);



}

/// @nodoc
abstract mixin class _$BookingRequestResponseCopyWith<$Res> implements $BookingRequestResponseCopyWith<$Res> {
  factory _$BookingRequestResponseCopyWith(_BookingRequestResponse value, $Res Function(_BookingRequestResponse) _then) = __$BookingRequestResponseCopyWithImpl;
@override @useResult
$Res call({
 String offerId, String bookingId, String bookingReference, String tripId, DateTime tripDepartureAt, String? driverId, DateTime expiresAt, int secondsLeft, int passengerCount, String? passengerName, List<String> seatNumbers, String? originStopId, String? originStopName, String? destinationStopId, String? destinationStopName,@JsonKey(fromJson: decimalString) String fareAmount, int attempt,@JsonKey(fromJson: decimalString) String driverEarning,@JsonKey(fromJson: decimalStringOrNull) String? distanceKm, int? durationMinutes,@JsonKey(fromJson: decimalStringOrNull) String? passengerRating, int passengerRatingCount
});




}
/// @nodoc
class __$BookingRequestResponseCopyWithImpl<$Res>
    implements _$BookingRequestResponseCopyWith<$Res> {
  __$BookingRequestResponseCopyWithImpl(this._self, this._then);

  final _BookingRequestResponse _self;
  final $Res Function(_BookingRequestResponse) _then;

/// Create a copy of BookingRequestResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? offerId = null,Object? bookingId = null,Object? bookingReference = null,Object? tripId = null,Object? tripDepartureAt = null,Object? driverId = freezed,Object? expiresAt = null,Object? secondsLeft = null,Object? passengerCount = null,Object? passengerName = freezed,Object? seatNumbers = null,Object? originStopId = freezed,Object? originStopName = freezed,Object? destinationStopId = freezed,Object? destinationStopName = freezed,Object? fareAmount = null,Object? attempt = null,Object? driverEarning = null,Object? distanceKm = freezed,Object? durationMinutes = freezed,Object? passengerRating = freezed,Object? passengerRatingCount = null,}) {
  return _then(_BookingRequestResponse(
offerId: null == offerId ? _self.offerId : offerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,tripDepartureAt: null == tripDepartureAt ? _self.tripDepartureAt : tripDepartureAt // ignore: cast_nullable_to_non_nullable
as DateTime,driverId: freezed == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String?,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,secondsLeft: null == secondsLeft ? _self.secondsLeft : secondsLeft // ignore: cast_nullable_to_non_nullable
as int,passengerCount: null == passengerCount ? _self.passengerCount : passengerCount // ignore: cast_nullable_to_non_nullable
as int,passengerName: freezed == passengerName ? _self.passengerName : passengerName // ignore: cast_nullable_to_non_nullable
as String?,seatNumbers: null == seatNumbers ? _self._seatNumbers : seatNumbers // ignore: cast_nullable_to_non_nullable
as List<String>,originStopId: freezed == originStopId ? _self.originStopId : originStopId // ignore: cast_nullable_to_non_nullable
as String?,originStopName: freezed == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String?,destinationStopId: freezed == destinationStopId ? _self.destinationStopId : destinationStopId // ignore: cast_nullable_to_non_nullable
as String?,destinationStopName: freezed == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String?,fareAmount: null == fareAmount ? _self.fareAmount : fareAmount // ignore: cast_nullable_to_non_nullable
as String,attempt: null == attempt ? _self.attempt : attempt // ignore: cast_nullable_to_non_nullable
as int,driverEarning: null == driverEarning ? _self.driverEarning : driverEarning // ignore: cast_nullable_to_non_nullable
as String,distanceKm: freezed == distanceKm ? _self.distanceKm : distanceKm // ignore: cast_nullable_to_non_nullable
as String?,durationMinutes: freezed == durationMinutes ? _self.durationMinutes : durationMinutes // ignore: cast_nullable_to_non_nullable
as int?,passengerRating: freezed == passengerRating ? _self.passengerRating : passengerRating // ignore: cast_nullable_to_non_nullable
as String?,passengerRatingCount: null == passengerRatingCount ? _self.passengerRatingCount : passengerRatingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$DeclineRequest {

 String get reason;
/// Create a copy of DeclineRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeclineRequestCopyWith<DeclineRequest> get copyWith => _$DeclineRequestCopyWithImpl<DeclineRequest>(this as DeclineRequest, _$identity);

  /// Serializes this DeclineRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeclineRequest&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,reason);



}

/// @nodoc
abstract mixin class $DeclineRequestCopyWith<$Res>  {
  factory $DeclineRequestCopyWith(DeclineRequest value, $Res Function(DeclineRequest) _then) = _$DeclineRequestCopyWithImpl;
@useResult
$Res call({
 String reason
});




}
/// @nodoc
class _$DeclineRequestCopyWithImpl<$Res>
    implements $DeclineRequestCopyWith<$Res> {
  _$DeclineRequestCopyWithImpl(this._self, this._then);

  final DeclineRequest _self;
  final $Res Function(DeclineRequest) _then;

/// Create a copy of DeclineRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = null,}) {
  return _then(DeclineRequest(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [DeclineRequest].
extension DeclineRequestPatterns on DeclineRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeclineRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeclineRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeclineRequest value)  $default,){
final _that = this;
switch (_that) {
case _DeclineRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeclineRequest value)?  $default,){
final _that = this;
switch (_that) {
case _DeclineRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeclineRequest() when $default != null:
return $default(_that.reason);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String reason)  $default,) {final _that = this;
switch (_that) {
case _DeclineRequest():
return $default(_that.reason);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String reason)?  $default,) {final _that = this;
switch (_that) {
case _DeclineRequest() when $default != null:
return $default(_that.reason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DeclineRequest implements DeclineRequest {
  const _DeclineRequest({required this.reason});
  factory _DeclineRequest.fromJson(Map<String, dynamic> json) => _$DeclineRequestFromJson(json);

@override final  String reason;

/// Create a copy of DeclineRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeclineRequestCopyWith<_DeclineRequest> get copyWith => __$DeclineRequestCopyWithImpl<_DeclineRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DeclineRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeclineRequest&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,reason);



}

/// @nodoc
abstract mixin class _$DeclineRequestCopyWith<$Res> implements $DeclineRequestCopyWith<$Res> {
  factory _$DeclineRequestCopyWith(_DeclineRequest value, $Res Function(_DeclineRequest) _then) = __$DeclineRequestCopyWithImpl;
@override @useResult
$Res call({
 String reason
});




}
/// @nodoc
class __$DeclineRequestCopyWithImpl<$Res>
    implements _$DeclineRequestCopyWith<$Res> {
  __$DeclineRequestCopyWithImpl(this._self, this._then);

  final _DeclineRequest _self;
  final $Res Function(_DeclineRequest) _then;

/// Create a copy of DeclineRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(_DeclineRequest(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PauseTripRequest {

 String? get reason;
/// Create a copy of PauseTripRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PauseTripRequestCopyWith<PauseTripRequest> get copyWith => _$PauseTripRequestCopyWithImpl<PauseTripRequest>(this as PauseTripRequest, _$identity);

  /// Serializes this PauseTripRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PauseTripRequest&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,reason);



}

/// @nodoc
abstract mixin class $PauseTripRequestCopyWith<$Res>  {
  factory $PauseTripRequestCopyWith(PauseTripRequest value, $Res Function(PauseTripRequest) _then) = _$PauseTripRequestCopyWithImpl;
@useResult
$Res call({
 String? reason
});




}
/// @nodoc
class _$PauseTripRequestCopyWithImpl<$Res>
    implements $PauseTripRequestCopyWith<$Res> {
  _$PauseTripRequestCopyWithImpl(this._self, this._then);

  final PauseTripRequest _self;
  final $Res Function(PauseTripRequest) _then;

/// Create a copy of PauseTripRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? reason = freezed,}) {
  return _then(PauseTripRequest(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PauseTripRequest].
extension PauseTripRequestPatterns on PauseTripRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PauseTripRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PauseTripRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PauseTripRequest value)  $default,){
final _that = this;
switch (_that) {
case _PauseTripRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PauseTripRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PauseTripRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? reason)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PauseTripRequest() when $default != null:
return $default(_that.reason);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? reason)  $default,) {final _that = this;
switch (_that) {
case _PauseTripRequest():
return $default(_that.reason);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? reason)?  $default,) {final _that = this;
switch (_that) {
case _PauseTripRequest() when $default != null:
return $default(_that.reason);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PauseTripRequest implements PauseTripRequest {
  const _PauseTripRequest({this.reason});
  factory _PauseTripRequest.fromJson(Map<String, dynamic> json) => _$PauseTripRequestFromJson(json);

@override final  String? reason;

/// Create a copy of PauseTripRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PauseTripRequestCopyWith<_PauseTripRequest> get copyWith => __$PauseTripRequestCopyWithImpl<_PauseTripRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PauseTripRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PauseTripRequest&&(identical(other.reason, reason) || other.reason == reason));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,reason);



}

/// @nodoc
abstract mixin class _$PauseTripRequestCopyWith<$Res> implements $PauseTripRequestCopyWith<$Res> {
  factory _$PauseTripRequestCopyWith(_PauseTripRequest value, $Res Function(_PauseTripRequest) _then) = __$PauseTripRequestCopyWithImpl;
@override @useResult
$Res call({
 String? reason
});




}
/// @nodoc
class __$PauseTripRequestCopyWithImpl<$Res>
    implements _$PauseTripRequestCopyWith<$Res> {
  __$PauseTripRequestCopyWithImpl(this._self, this._then);

  final _PauseTripRequest _self;
  final $Res Function(_PauseTripRequest) _then;

/// Create a copy of PauseTripRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? reason = freezed,}) {
  return _then(_PauseTripRequest(
reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$DriverAvailabilityRequest {

 bool get online;
/// Create a copy of DriverAvailabilityRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverAvailabilityRequestCopyWith<DriverAvailabilityRequest> get copyWith => _$DriverAvailabilityRequestCopyWithImpl<DriverAvailabilityRequest>(this as DriverAvailabilityRequest, _$identity);

  /// Serializes this DriverAvailabilityRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverAvailabilityRequest&&(identical(other.online, online) || other.online == online));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,online);



}

/// @nodoc
abstract mixin class $DriverAvailabilityRequestCopyWith<$Res>  {
  factory $DriverAvailabilityRequestCopyWith(DriverAvailabilityRequest value, $Res Function(DriverAvailabilityRequest) _then) = _$DriverAvailabilityRequestCopyWithImpl;
@useResult
$Res call({
 bool online
});




}
/// @nodoc
class _$DriverAvailabilityRequestCopyWithImpl<$Res>
    implements $DriverAvailabilityRequestCopyWith<$Res> {
  _$DriverAvailabilityRequestCopyWithImpl(this._self, this._then);

  final DriverAvailabilityRequest _self;
  final $Res Function(DriverAvailabilityRequest) _then;

/// Create a copy of DriverAvailabilityRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? online = null,}) {
  return _then(DriverAvailabilityRequest(
online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverAvailabilityRequest].
extension DriverAvailabilityRequestPatterns on DriverAvailabilityRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverAvailabilityRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverAvailabilityRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverAvailabilityRequest value)  $default,){
final _that = this;
switch (_that) {
case _DriverAvailabilityRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverAvailabilityRequest value)?  $default,){
final _that = this;
switch (_that) {
case _DriverAvailabilityRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool online)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverAvailabilityRequest() when $default != null:
return $default(_that.online);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool online)  $default,) {final _that = this;
switch (_that) {
case _DriverAvailabilityRequest():
return $default(_that.online);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool online)?  $default,) {final _that = this;
switch (_that) {
case _DriverAvailabilityRequest() when $default != null:
return $default(_that.online);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverAvailabilityRequest implements DriverAvailabilityRequest {
  const _DriverAvailabilityRequest({required this.online});
  factory _DriverAvailabilityRequest.fromJson(Map<String, dynamic> json) => _$DriverAvailabilityRequestFromJson(json);

@override final  bool online;

/// Create a copy of DriverAvailabilityRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverAvailabilityRequestCopyWith<_DriverAvailabilityRequest> get copyWith => __$DriverAvailabilityRequestCopyWithImpl<_DriverAvailabilityRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverAvailabilityRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverAvailabilityRequest&&(identical(other.online, online) || other.online == online));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,online);



}

/// @nodoc
abstract mixin class _$DriverAvailabilityRequestCopyWith<$Res> implements $DriverAvailabilityRequestCopyWith<$Res> {
  factory _$DriverAvailabilityRequestCopyWith(_DriverAvailabilityRequest value, $Res Function(_DriverAvailabilityRequest) _then) = __$DriverAvailabilityRequestCopyWithImpl;
@override @useResult
$Res call({
 bool online
});




}
/// @nodoc
class __$DriverAvailabilityRequestCopyWithImpl<$Res>
    implements _$DriverAvailabilityRequestCopyWith<$Res> {
  __$DriverAvailabilityRequestCopyWithImpl(this._self, this._then);

  final _DriverAvailabilityRequest _self;
  final $Res Function(_DriverAvailabilityRequest) _then;

/// Create a copy of DriverAvailabilityRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? online = null,}) {
  return _then(_DriverAvailabilityRequest(
online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$DriverAvailabilityResponse {

 bool get online; DateTime? get changedAt;
/// Create a copy of DriverAvailabilityResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverAvailabilityResponseCopyWith<DriverAvailabilityResponse> get copyWith => _$DriverAvailabilityResponseCopyWithImpl<DriverAvailabilityResponse>(this as DriverAvailabilityResponse, _$identity);

  /// Serializes this DriverAvailabilityResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverAvailabilityResponse&&(identical(other.online, online) || other.online == online)&&(identical(other.changedAt, changedAt) || other.changedAt == changedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,online,changedAt);



}

/// @nodoc
abstract mixin class $DriverAvailabilityResponseCopyWith<$Res>  {
  factory $DriverAvailabilityResponseCopyWith(DriverAvailabilityResponse value, $Res Function(DriverAvailabilityResponse) _then) = _$DriverAvailabilityResponseCopyWithImpl;
@useResult
$Res call({
 bool online, DateTime? changedAt
});




}
/// @nodoc
class _$DriverAvailabilityResponseCopyWithImpl<$Res>
    implements $DriverAvailabilityResponseCopyWith<$Res> {
  _$DriverAvailabilityResponseCopyWithImpl(this._self, this._then);

  final DriverAvailabilityResponse _self;
  final $Res Function(DriverAvailabilityResponse) _then;

/// Create a copy of DriverAvailabilityResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? online = null,Object? changedAt = freezed,}) {
  return _then(DriverAvailabilityResponse(
online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,changedAt: freezed == changedAt ? _self.changedAt : changedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverAvailabilityResponse].
extension DriverAvailabilityResponsePatterns on DriverAvailabilityResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverAvailabilityResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverAvailabilityResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverAvailabilityResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverAvailabilityResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverAvailabilityResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverAvailabilityResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool online,  DateTime? changedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverAvailabilityResponse() when $default != null:
return $default(_that.online,_that.changedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool online,  DateTime? changedAt)  $default,) {final _that = this;
switch (_that) {
case _DriverAvailabilityResponse():
return $default(_that.online,_that.changedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool online,  DateTime? changedAt)?  $default,) {final _that = this;
switch (_that) {
case _DriverAvailabilityResponse() when $default != null:
return $default(_that.online,_that.changedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverAvailabilityResponse implements DriverAvailabilityResponse {
  const _DriverAvailabilityResponse({required this.online, this.changedAt});
  factory _DriverAvailabilityResponse.fromJson(Map<String, dynamic> json) => _$DriverAvailabilityResponseFromJson(json);

@override final  bool online;
@override final  DateTime? changedAt;

/// Create a copy of DriverAvailabilityResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverAvailabilityResponseCopyWith<_DriverAvailabilityResponse> get copyWith => __$DriverAvailabilityResponseCopyWithImpl<_DriverAvailabilityResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverAvailabilityResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverAvailabilityResponse&&(identical(other.online, online) || other.online == online)&&(identical(other.changedAt, changedAt) || other.changedAt == changedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,online,changedAt);



}

/// @nodoc
abstract mixin class _$DriverAvailabilityResponseCopyWith<$Res> implements $DriverAvailabilityResponseCopyWith<$Res> {
  factory _$DriverAvailabilityResponseCopyWith(_DriverAvailabilityResponse value, $Res Function(_DriverAvailabilityResponse) _then) = __$DriverAvailabilityResponseCopyWithImpl;
@override @useResult
$Res call({
 bool online, DateTime? changedAt
});




}
/// @nodoc
class __$DriverAvailabilityResponseCopyWithImpl<$Res>
    implements _$DriverAvailabilityResponseCopyWith<$Res> {
  __$DriverAvailabilityResponseCopyWithImpl(this._self, this._then);

  final _DriverAvailabilityResponse _self;
  final $Res Function(_DriverAvailabilityResponse) _then;

/// Create a copy of DriverAvailabilityResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? online = null,Object? changedAt = freezed,}) {
  return _then(_DriverAvailabilityResponse(
online: null == online ? _self.online : online // ignore: cast_nullable_to_non_nullable
as bool,changedAt: freezed == changedAt ? _self.changedAt : changedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$BoardingCodeResponse {

 String get code; DateTime get expiresAt; int get refreshAfterSeconds;
/// Create a copy of BoardingCodeResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BoardingCodeResponseCopyWith<BoardingCodeResponse> get copyWith => _$BoardingCodeResponseCopyWithImpl<BoardingCodeResponse>(this as BoardingCodeResponse, _$identity);

  /// Serializes this BoardingCodeResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BoardingCodeResponse&&(identical(other.code, code) || other.code == code)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.refreshAfterSeconds, refreshAfterSeconds) || other.refreshAfterSeconds == refreshAfterSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,expiresAt,refreshAfterSeconds);



}

/// @nodoc
abstract mixin class $BoardingCodeResponseCopyWith<$Res>  {
  factory $BoardingCodeResponseCopyWith(BoardingCodeResponse value, $Res Function(BoardingCodeResponse) _then) = _$BoardingCodeResponseCopyWithImpl;
@useResult
$Res call({
 String code, DateTime expiresAt, int refreshAfterSeconds
});




}
/// @nodoc
class _$BoardingCodeResponseCopyWithImpl<$Res>
    implements $BoardingCodeResponseCopyWith<$Res> {
  _$BoardingCodeResponseCopyWithImpl(this._self, this._then);

  final BoardingCodeResponse _self;
  final $Res Function(BoardingCodeResponse) _then;

/// Create a copy of BoardingCodeResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? code = null,Object? expiresAt = null,Object? refreshAfterSeconds = null,}) {
  return _then(BoardingCodeResponse(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,refreshAfterSeconds: null == refreshAfterSeconds ? _self.refreshAfterSeconds : refreshAfterSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [BoardingCodeResponse].
extension BoardingCodeResponsePatterns on BoardingCodeResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BoardingCodeResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BoardingCodeResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BoardingCodeResponse value)  $default,){
final _that = this;
switch (_that) {
case _BoardingCodeResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BoardingCodeResponse value)?  $default,){
final _that = this;
switch (_that) {
case _BoardingCodeResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String code,  DateTime expiresAt,  int refreshAfterSeconds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BoardingCodeResponse() when $default != null:
return $default(_that.code,_that.expiresAt,_that.refreshAfterSeconds);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String code,  DateTime expiresAt,  int refreshAfterSeconds)  $default,) {final _that = this;
switch (_that) {
case _BoardingCodeResponse():
return $default(_that.code,_that.expiresAt,_that.refreshAfterSeconds);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String code,  DateTime expiresAt,  int refreshAfterSeconds)?  $default,) {final _that = this;
switch (_that) {
case _BoardingCodeResponse() when $default != null:
return $default(_that.code,_that.expiresAt,_that.refreshAfterSeconds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _BoardingCodeResponse extends BoardingCodeResponse {
  const _BoardingCodeResponse({required this.code, required this.expiresAt, required this.refreshAfterSeconds}): super._();
  factory _BoardingCodeResponse.fromJson(Map<String, dynamic> json) => _$BoardingCodeResponseFromJson(json);

@override final  String code;
@override final  DateTime expiresAt;
@override final  int refreshAfterSeconds;

/// Create a copy of BoardingCodeResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BoardingCodeResponseCopyWith<_BoardingCodeResponse> get copyWith => __$BoardingCodeResponseCopyWithImpl<_BoardingCodeResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BoardingCodeResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BoardingCodeResponse&&(identical(other.code, code) || other.code == code)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.refreshAfterSeconds, refreshAfterSeconds) || other.refreshAfterSeconds == refreshAfterSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,code,expiresAt,refreshAfterSeconds);



}

/// @nodoc
abstract mixin class _$BoardingCodeResponseCopyWith<$Res> implements $BoardingCodeResponseCopyWith<$Res> {
  factory _$BoardingCodeResponseCopyWith(_BoardingCodeResponse value, $Res Function(_BoardingCodeResponse) _then) = __$BoardingCodeResponseCopyWithImpl;
@override @useResult
$Res call({
 String code, DateTime expiresAt, int refreshAfterSeconds
});




}
/// @nodoc
class __$BoardingCodeResponseCopyWithImpl<$Res>
    implements _$BoardingCodeResponseCopyWith<$Res> {
  __$BoardingCodeResponseCopyWithImpl(this._self, this._then);

  final _BoardingCodeResponse _self;
  final $Res Function(_BoardingCodeResponse) _then;

/// Create a copy of BoardingCodeResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? code = null,Object? expiresAt = null,Object? refreshAfterSeconds = null,}) {
  return _then(_BoardingCodeResponse(
code: null == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String,expiresAt: null == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime,refreshAfterSeconds: null == refreshAfterSeconds ? _self.refreshAfterSeconds : refreshAfterSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$EndTripRequest {

@JsonKey(toJson: _coordinate) double? get latitude;@JsonKey(toJson: _coordinate) double? get longitude;
/// Create a copy of EndTripRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EndTripRequestCopyWith<EndTripRequest> get copyWith => _$EndTripRequestCopyWithImpl<EndTripRequest>(this as EndTripRequest, _$identity);

  /// Serializes this EndTripRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EndTripRequest&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);



}

/// @nodoc
abstract mixin class $EndTripRequestCopyWith<$Res>  {
  factory $EndTripRequestCopyWith(EndTripRequest value, $Res Function(EndTripRequest) _then) = _$EndTripRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(toJson: _coordinate) double? latitude,@JsonKey(toJson: _coordinate) double? longitude
});




}
/// @nodoc
class _$EndTripRequestCopyWithImpl<$Res>
    implements $EndTripRequestCopyWith<$Res> {
  _$EndTripRequestCopyWithImpl(this._self, this._then);

  final EndTripRequest _self;
  final $Res Function(EndTripRequest) _then;

/// Create a copy of EndTripRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latitude = freezed,Object? longitude = freezed,}) {
  return _then(EndTripRequest(
latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}

}


/// Adds pattern-matching-related methods to [EndTripRequest].
extension EndTripRequestPatterns on EndTripRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EndTripRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EndTripRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EndTripRequest value)  $default,){
final _that = this;
switch (_that) {
case _EndTripRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EndTripRequest value)?  $default,){
final _that = this;
switch (_that) {
case _EndTripRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(toJson: _coordinate)  double? latitude, @JsonKey(toJson: _coordinate)  double? longitude)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EndTripRequest() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(toJson: _coordinate)  double? latitude, @JsonKey(toJson: _coordinate)  double? longitude)  $default,) {final _that = this;
switch (_that) {
case _EndTripRequest():
return $default(_that.latitude,_that.longitude);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(toJson: _coordinate)  double? latitude, @JsonKey(toJson: _coordinate)  double? longitude)?  $default,) {final _that = this;
switch (_that) {
case _EndTripRequest() when $default != null:
return $default(_that.latitude,_that.longitude);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EndTripRequest implements EndTripRequest {
  const _EndTripRequest({@JsonKey(toJson: _coordinate) this.latitude, @JsonKey(toJson: _coordinate) this.longitude});
  factory _EndTripRequest.fromJson(Map<String, dynamic> json) => _$EndTripRequestFromJson(json);

@override@JsonKey(toJson: _coordinate) final  double? latitude;
@override@JsonKey(toJson: _coordinate) final  double? longitude;

/// Create a copy of EndTripRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EndTripRequestCopyWith<_EndTripRequest> get copyWith => __$EndTripRequestCopyWithImpl<_EndTripRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EndTripRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EndTripRequest&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude);



}

/// @nodoc
abstract mixin class _$EndTripRequestCopyWith<$Res> implements $EndTripRequestCopyWith<$Res> {
  factory _$EndTripRequestCopyWith(_EndTripRequest value, $Res Function(_EndTripRequest) _then) = __$EndTripRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(toJson: _coordinate) double? latitude,@JsonKey(toJson: _coordinate) double? longitude
});




}
/// @nodoc
class __$EndTripRequestCopyWithImpl<$Res>
    implements _$EndTripRequestCopyWith<$Res> {
  __$EndTripRequestCopyWithImpl(this._self, this._then);

  final _EndTripRequest _self;
  final $Res Function(_EndTripRequest) _then;

/// Create a copy of EndTripRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latitude = freezed,Object? longitude = freezed,}) {
  return _then(_EndTripRequest(
latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,
  ));
}


}


/// @nodoc
mixin _$LocationPingRequest {

 double get latitude; double get longitude;@JsonKey(toJson: _twoPlaces) double? get speedKmh;@JsonKey(toJson: _twoPlaces) double? get headingDegrees;@JsonKey(toJson: _twoPlaces) double? get accuracyMeters;@JsonKey(toJson: _utc) DateTime? get recordedAt;
/// Create a copy of LocationPingRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LocationPingRequestCopyWith<LocationPingRequest> get copyWith => _$LocationPingRequestCopyWithImpl<LocationPingRequest>(this as LocationPingRequest, _$identity);

  /// Serializes this LocationPingRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LocationPingRequest&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.speedKmh, speedKmh) || other.speedKmh == speedKmh)&&(identical(other.headingDegrees, headingDegrees) || other.headingDegrees == headingDegrees)&&(identical(other.accuracyMeters, accuracyMeters) || other.accuracyMeters == accuracyMeters)&&(identical(other.recordedAt, recordedAt) || other.recordedAt == recordedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude,speedKmh,headingDegrees,accuracyMeters,recordedAt);



}

/// @nodoc
abstract mixin class $LocationPingRequestCopyWith<$Res>  {
  factory $LocationPingRequestCopyWith(LocationPingRequest value, $Res Function(LocationPingRequest) _then) = _$LocationPingRequestCopyWithImpl;
@useResult
$Res call({
 double latitude, double longitude,@JsonKey(toJson: _twoPlaces) double? speedKmh,@JsonKey(toJson: _twoPlaces) double? headingDegrees,@JsonKey(toJson: _twoPlaces) double? accuracyMeters,@JsonKey(toJson: _utc) DateTime? recordedAt
});




}
/// @nodoc
class _$LocationPingRequestCopyWithImpl<$Res>
    implements $LocationPingRequestCopyWith<$Res> {
  _$LocationPingRequestCopyWithImpl(this._self, this._then);

  final LocationPingRequest _self;
  final $Res Function(LocationPingRequest) _then;

/// Create a copy of LocationPingRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? latitude = null,Object? longitude = null,Object? speedKmh = freezed,Object? headingDegrees = freezed,Object? accuracyMeters = freezed,Object? recordedAt = freezed,}) {
  return _then(LocationPingRequest(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,speedKmh: freezed == speedKmh ? _self.speedKmh : speedKmh // ignore: cast_nullable_to_non_nullable
as double?,headingDegrees: freezed == headingDegrees ? _self.headingDegrees : headingDegrees // ignore: cast_nullable_to_non_nullable
as double?,accuracyMeters: freezed == accuracyMeters ? _self.accuracyMeters : accuracyMeters // ignore: cast_nullable_to_non_nullable
as double?,recordedAt: freezed == recordedAt ? _self.recordedAt : recordedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [LocationPingRequest].
extension LocationPingRequestPatterns on LocationPingRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LocationPingRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LocationPingRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LocationPingRequest value)  $default,){
final _that = this;
switch (_that) {
case _LocationPingRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LocationPingRequest value)?  $default,){
final _that = this;
switch (_that) {
case _LocationPingRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( double latitude,  double longitude, @JsonKey(toJson: _twoPlaces)  double? speedKmh, @JsonKey(toJson: _twoPlaces)  double? headingDegrees, @JsonKey(toJson: _twoPlaces)  double? accuracyMeters, @JsonKey(toJson: _utc)  DateTime? recordedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LocationPingRequest() when $default != null:
return $default(_that.latitude,_that.longitude,_that.speedKmh,_that.headingDegrees,_that.accuracyMeters,_that.recordedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( double latitude,  double longitude, @JsonKey(toJson: _twoPlaces)  double? speedKmh, @JsonKey(toJson: _twoPlaces)  double? headingDegrees, @JsonKey(toJson: _twoPlaces)  double? accuracyMeters, @JsonKey(toJson: _utc)  DateTime? recordedAt)  $default,) {final _that = this;
switch (_that) {
case _LocationPingRequest():
return $default(_that.latitude,_that.longitude,_that.speedKmh,_that.headingDegrees,_that.accuracyMeters,_that.recordedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( double latitude,  double longitude, @JsonKey(toJson: _twoPlaces)  double? speedKmh, @JsonKey(toJson: _twoPlaces)  double? headingDegrees, @JsonKey(toJson: _twoPlaces)  double? accuracyMeters, @JsonKey(toJson: _utc)  DateTime? recordedAt)?  $default,) {final _that = this;
switch (_that) {
case _LocationPingRequest() when $default != null:
return $default(_that.latitude,_that.longitude,_that.speedKmh,_that.headingDegrees,_that.accuracyMeters,_that.recordedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LocationPingRequest implements LocationPingRequest {
  const _LocationPingRequest({required this.latitude, required this.longitude, @JsonKey(toJson: _twoPlaces) this.speedKmh, @JsonKey(toJson: _twoPlaces) this.headingDegrees, @JsonKey(toJson: _twoPlaces) this.accuracyMeters, @JsonKey(toJson: _utc) this.recordedAt});
  factory _LocationPingRequest.fromJson(Map<String, dynamic> json) => _$LocationPingRequestFromJson(json);

@override final  double latitude;
@override final  double longitude;
@override@JsonKey(toJson: _twoPlaces) final  double? speedKmh;
@override@JsonKey(toJson: _twoPlaces) final  double? headingDegrees;
@override@JsonKey(toJson: _twoPlaces) final  double? accuracyMeters;
@override@JsonKey(toJson: _utc) final  DateTime? recordedAt;

/// Create a copy of LocationPingRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LocationPingRequestCopyWith<_LocationPingRequest> get copyWith => __$LocationPingRequestCopyWithImpl<_LocationPingRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LocationPingRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LocationPingRequest&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.speedKmh, speedKmh) || other.speedKmh == speedKmh)&&(identical(other.headingDegrees, headingDegrees) || other.headingDegrees == headingDegrees)&&(identical(other.accuracyMeters, accuracyMeters) || other.accuracyMeters == accuracyMeters)&&(identical(other.recordedAt, recordedAt) || other.recordedAt == recordedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,latitude,longitude,speedKmh,headingDegrees,accuracyMeters,recordedAt);



}

/// @nodoc
abstract mixin class _$LocationPingRequestCopyWith<$Res> implements $LocationPingRequestCopyWith<$Res> {
  factory _$LocationPingRequestCopyWith(_LocationPingRequest value, $Res Function(_LocationPingRequest) _then) = __$LocationPingRequestCopyWithImpl;
@override @useResult
$Res call({
 double latitude, double longitude,@JsonKey(toJson: _twoPlaces) double? speedKmh,@JsonKey(toJson: _twoPlaces) double? headingDegrees,@JsonKey(toJson: _twoPlaces) double? accuracyMeters,@JsonKey(toJson: _utc) DateTime? recordedAt
});




}
/// @nodoc
class __$LocationPingRequestCopyWithImpl<$Res>
    implements _$LocationPingRequestCopyWith<$Res> {
  __$LocationPingRequestCopyWithImpl(this._self, this._then);

  final _LocationPingRequest _self;
  final $Res Function(_LocationPingRequest) _then;

/// Create a copy of LocationPingRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? latitude = null,Object? longitude = null,Object? speedKmh = freezed,Object? headingDegrees = freezed,Object? accuracyMeters = freezed,Object? recordedAt = freezed,}) {
  return _then(_LocationPingRequest(
latitude: null == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double,longitude: null == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double,speedKmh: freezed == speedKmh ? _self.speedKmh : speedKmh // ignore: cast_nullable_to_non_nullable
as double?,headingDegrees: freezed == headingDegrees ? _self.headingDegrees : headingDegrees // ignore: cast_nullable_to_non_nullable
as double?,accuracyMeters: freezed == accuracyMeters ? _self.accuracyMeters : accuracyMeters // ignore: cast_nullable_to_non_nullable
as double?,recordedAt: freezed == recordedAt ? _self.recordedAt : recordedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$ValidateTicketRequest {

 String? get qrToken; String? get ticketReference;
/// Create a copy of ValidateTicketRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ValidateTicketRequestCopyWith<ValidateTicketRequest> get copyWith => _$ValidateTicketRequestCopyWithImpl<ValidateTicketRequest>(this as ValidateTicketRequest, _$identity);

  /// Serializes this ValidateTicketRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ValidateTicketRequest&&(identical(other.qrToken, qrToken) || other.qrToken == qrToken)&&(identical(other.ticketReference, ticketReference) || other.ticketReference == ticketReference));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,qrToken,ticketReference);



}

/// @nodoc
abstract mixin class $ValidateTicketRequestCopyWith<$Res>  {
  factory $ValidateTicketRequestCopyWith(ValidateTicketRequest value, $Res Function(ValidateTicketRequest) _then) = _$ValidateTicketRequestCopyWithImpl;
@useResult
$Res call({
 String? qrToken, String? ticketReference
});




}
/// @nodoc
class _$ValidateTicketRequestCopyWithImpl<$Res>
    implements $ValidateTicketRequestCopyWith<$Res> {
  _$ValidateTicketRequestCopyWithImpl(this._self, this._then);

  final ValidateTicketRequest _self;
  final $Res Function(ValidateTicketRequest) _then;

/// Create a copy of ValidateTicketRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? qrToken = freezed,Object? ticketReference = freezed,}) {
  return _then(ValidateTicketRequest(
qrToken: freezed == qrToken ? _self.qrToken : qrToken // ignore: cast_nullable_to_non_nullable
as String?,ticketReference: freezed == ticketReference ? _self.ticketReference : ticketReference // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ValidateTicketRequest].
extension ValidateTicketRequestPatterns on ValidateTicketRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ValidateTicketRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ValidateTicketRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ValidateTicketRequest value)  $default,){
final _that = this;
switch (_that) {
case _ValidateTicketRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ValidateTicketRequest value)?  $default,){
final _that = this;
switch (_that) {
case _ValidateTicketRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? qrToken,  String? ticketReference)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ValidateTicketRequest() when $default != null:
return $default(_that.qrToken,_that.ticketReference);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? qrToken,  String? ticketReference)  $default,) {final _that = this;
switch (_that) {
case _ValidateTicketRequest():
return $default(_that.qrToken,_that.ticketReference);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? qrToken,  String? ticketReference)?  $default,) {final _that = this;
switch (_that) {
case _ValidateTicketRequest() when $default != null:
return $default(_that.qrToken,_that.ticketReference);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ValidateTicketRequest extends ValidateTicketRequest {
  const _ValidateTicketRequest({this.qrToken, this.ticketReference}): super._();
  factory _ValidateTicketRequest.fromJson(Map<String, dynamic> json) => _$ValidateTicketRequestFromJson(json);

@override final  String? qrToken;
@override final  String? ticketReference;

/// Create a copy of ValidateTicketRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ValidateTicketRequestCopyWith<_ValidateTicketRequest> get copyWith => __$ValidateTicketRequestCopyWithImpl<_ValidateTicketRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ValidateTicketRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ValidateTicketRequest&&(identical(other.qrToken, qrToken) || other.qrToken == qrToken)&&(identical(other.ticketReference, ticketReference) || other.ticketReference == ticketReference));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,qrToken,ticketReference);



}

/// @nodoc
abstract mixin class _$ValidateTicketRequestCopyWith<$Res> implements $ValidateTicketRequestCopyWith<$Res> {
  factory _$ValidateTicketRequestCopyWith(_ValidateTicketRequest value, $Res Function(_ValidateTicketRequest) _then) = __$ValidateTicketRequestCopyWithImpl;
@override @useResult
$Res call({
 String? qrToken, String? ticketReference
});




}
/// @nodoc
class __$ValidateTicketRequestCopyWithImpl<$Res>
    implements _$ValidateTicketRequestCopyWith<$Res> {
  __$ValidateTicketRequestCopyWithImpl(this._self, this._then);

  final _ValidateTicketRequest _self;
  final $Res Function(_ValidateTicketRequest) _then;

/// Create a copy of ValidateTicketRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? qrToken = freezed,Object? ticketReference = freezed,}) {
  return _then(_ValidateTicketRequest(
qrToken: freezed == qrToken ? _self.qrToken : qrToken // ignore: cast_nullable_to_non_nullable
as String?,ticketReference: freezed == ticketReference ? _self.ticketReference : ticketReference // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ManifestEntryResponse {

 String get ticketId;/// Who to mark off with `.../passengers/{id}/alight`.
 String get bookingPassengerId; String get bookingReference; String get seatId; String get seatLabel; String get passengerFullName;/// What the driver calls them by, through the app, and answers for their
/// cash by. Null in a list the phone saved before the app knew it.
 String? get bookingId;/// Whether the driver may call them now.
 bool get canCall; String get pickupStopName; String get dropoffStopName; bool get boarded; DateTime? get boardedAt;/// Null: still aboard (or not yet boarded).
 DateTime? get alightedAt;/// Their ride is over and the driver hasn't rated them for it yet.
 bool get canRate;/// What the whole booking owes in cash, not each seat; null when it was
/// paid in the app.
@JsonKey(fromJson: decimalStringOrNull) String? get cashAmount;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) CashStatus? get cashStatus;
/// Create a copy of ManifestEntryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ManifestEntryResponseCopyWith<ManifestEntryResponse> get copyWith => _$ManifestEntryResponseCopyWithImpl<ManifestEntryResponse>(this as ManifestEntryResponse, _$identity);

  /// Serializes this ManifestEntryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ManifestEntryResponse&&(identical(other.ticketId, ticketId) || other.ticketId == ticketId)&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.seatId, seatId) || other.seatId == seatId)&&(identical(other.seatLabel, seatLabel) || other.seatLabel == seatLabel)&&(identical(other.passengerFullName, passengerFullName) || other.passengerFullName == passengerFullName)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.canCall, canCall) || other.canCall == canCall)&&(identical(other.pickupStopName, pickupStopName) || other.pickupStopName == pickupStopName)&&(identical(other.dropoffStopName, dropoffStopName) || other.dropoffStopName == dropoffStopName)&&(identical(other.boarded, boarded) || other.boarded == boarded)&&(identical(other.boardedAt, boardedAt) || other.boardedAt == boardedAt)&&(identical(other.alightedAt, alightedAt) || other.alightedAt == alightedAt)&&(identical(other.canRate, canRate) || other.canRate == canRate)&&(identical(other.cashAmount, cashAmount) || other.cashAmount == cashAmount)&&(identical(other.cashStatus, cashStatus) || other.cashStatus == cashStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ticketId,bookingPassengerId,bookingReference,seatId,seatLabel,passengerFullName,bookingId,canCall,pickupStopName,dropoffStopName,boarded,boardedAt,alightedAt,canRate,cashAmount,cashStatus);



}

/// @nodoc
abstract mixin class $ManifestEntryResponseCopyWith<$Res>  {
  factory $ManifestEntryResponseCopyWith(ManifestEntryResponse value, $Res Function(ManifestEntryResponse) _then) = _$ManifestEntryResponseCopyWithImpl;
@useResult
$Res call({
 String ticketId, String bookingPassengerId, String bookingReference, String seatId, String seatLabel, String passengerFullName, String? bookingId, bool canCall, String pickupStopName, String dropoffStopName, bool boarded, DateTime? boardedAt, DateTime? alightedAt, bool canRate,@JsonKey(fromJson: decimalStringOrNull) String? cashAmount,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) CashStatus? cashStatus
});




}
/// @nodoc
class _$ManifestEntryResponseCopyWithImpl<$Res>
    implements $ManifestEntryResponseCopyWith<$Res> {
  _$ManifestEntryResponseCopyWithImpl(this._self, this._then);

  final ManifestEntryResponse _self;
  final $Res Function(ManifestEntryResponse) _then;

/// Create a copy of ManifestEntryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ticketId = null,Object? bookingPassengerId = null,Object? bookingReference = null,Object? seatId = null,Object? seatLabel = null,Object? passengerFullName = null,Object? bookingId = freezed,Object? canCall = null,Object? pickupStopName = null,Object? dropoffStopName = null,Object? boarded = null,Object? boardedAt = freezed,Object? alightedAt = freezed,Object? canRate = null,Object? cashAmount = freezed,Object? cashStatus = freezed,}) {
  return _then(ManifestEntryResponse(
ticketId: null == ticketId ? _self.ticketId : ticketId // ignore: cast_nullable_to_non_nullable
as String,bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,seatId: null == seatId ? _self.seatId : seatId // ignore: cast_nullable_to_non_nullable
as String,seatLabel: null == seatLabel ? _self.seatLabel : seatLabel // ignore: cast_nullable_to_non_nullable
as String,passengerFullName: null == passengerFullName ? _self.passengerFullName : passengerFullName // ignore: cast_nullable_to_non_nullable
as String,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,canCall: null == canCall ? _self.canCall : canCall // ignore: cast_nullable_to_non_nullable
as bool,pickupStopName: null == pickupStopName ? _self.pickupStopName : pickupStopName // ignore: cast_nullable_to_non_nullable
as String,dropoffStopName: null == dropoffStopName ? _self.dropoffStopName : dropoffStopName // ignore: cast_nullable_to_non_nullable
as String,boarded: null == boarded ? _self.boarded : boarded // ignore: cast_nullable_to_non_nullable
as bool,boardedAt: freezed == boardedAt ? _self.boardedAt : boardedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,alightedAt: freezed == alightedAt ? _self.alightedAt : alightedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,canRate: null == canRate ? _self.canRate : canRate // ignore: cast_nullable_to_non_nullable
as bool,cashAmount: freezed == cashAmount ? _self.cashAmount : cashAmount // ignore: cast_nullable_to_non_nullable
as String?,cashStatus: freezed == cashStatus ? _self.cashStatus : cashStatus // ignore: cast_nullable_to_non_nullable
as CashStatus?,
  ));
}

}


/// Adds pattern-matching-related methods to [ManifestEntryResponse].
extension ManifestEntryResponsePatterns on ManifestEntryResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ManifestEntryResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ManifestEntryResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ManifestEntryResponse value)  $default,){
final _that = this;
switch (_that) {
case _ManifestEntryResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ManifestEntryResponse value)?  $default,){
final _that = this;
switch (_that) {
case _ManifestEntryResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String ticketId,  String bookingPassengerId,  String bookingReference,  String seatId,  String seatLabel,  String passengerFullName,  String? bookingId,  bool canCall,  String pickupStopName,  String dropoffStopName,  bool boarded,  DateTime? boardedAt,  DateTime? alightedAt,  bool canRate, @JsonKey(fromJson: decimalStringOrNull)  String? cashAmount, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  CashStatus? cashStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ManifestEntryResponse() when $default != null:
return $default(_that.ticketId,_that.bookingPassengerId,_that.bookingReference,_that.seatId,_that.seatLabel,_that.passengerFullName,_that.bookingId,_that.canCall,_that.pickupStopName,_that.dropoffStopName,_that.boarded,_that.boardedAt,_that.alightedAt,_that.canRate,_that.cashAmount,_that.cashStatus);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String ticketId,  String bookingPassengerId,  String bookingReference,  String seatId,  String seatLabel,  String passengerFullName,  String? bookingId,  bool canCall,  String pickupStopName,  String dropoffStopName,  bool boarded,  DateTime? boardedAt,  DateTime? alightedAt,  bool canRate, @JsonKey(fromJson: decimalStringOrNull)  String? cashAmount, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  CashStatus? cashStatus)  $default,) {final _that = this;
switch (_that) {
case _ManifestEntryResponse():
return $default(_that.ticketId,_that.bookingPassengerId,_that.bookingReference,_that.seatId,_that.seatLabel,_that.passengerFullName,_that.bookingId,_that.canCall,_that.pickupStopName,_that.dropoffStopName,_that.boarded,_that.boardedAt,_that.alightedAt,_that.canRate,_that.cashAmount,_that.cashStatus);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String ticketId,  String bookingPassengerId,  String bookingReference,  String seatId,  String seatLabel,  String passengerFullName,  String? bookingId,  bool canCall,  String pickupStopName,  String dropoffStopName,  bool boarded,  DateTime? boardedAt,  DateTime? alightedAt,  bool canRate, @JsonKey(fromJson: decimalStringOrNull)  String? cashAmount, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  CashStatus? cashStatus)?  $default,) {final _that = this;
switch (_that) {
case _ManifestEntryResponse() when $default != null:
return $default(_that.ticketId,_that.bookingPassengerId,_that.bookingReference,_that.seatId,_that.seatLabel,_that.passengerFullName,_that.bookingId,_that.canCall,_that.pickupStopName,_that.dropoffStopName,_that.boarded,_that.boardedAt,_that.alightedAt,_that.canRate,_that.cashAmount,_that.cashStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ManifestEntryResponse implements ManifestEntryResponse {
  const _ManifestEntryResponse({required this.ticketId, required this.bookingPassengerId, required this.bookingReference, required this.seatId, required this.seatLabel, required this.passengerFullName, this.bookingId, this.canCall = false, required this.pickupStopName, required this.dropoffStopName, required this.boarded, this.boardedAt, this.alightedAt, this.canRate = false, @JsonKey(fromJson: decimalStringOrNull) this.cashAmount, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.cashStatus});
  factory _ManifestEntryResponse.fromJson(Map<String, dynamic> json) => _$ManifestEntryResponseFromJson(json);

@override final  String ticketId;
/// Who to mark off with `.../passengers/{id}/alight`.
@override final  String bookingPassengerId;
@override final  String bookingReference;
@override final  String seatId;
@override final  String seatLabel;
@override final  String passengerFullName;
/// What the driver calls them by, through the app, and answers for their
/// cash by. Null in a list the phone saved before the app knew it.
@override final  String? bookingId;
/// Whether the driver may call them now.
@override@JsonKey() final  bool canCall;
@override final  String pickupStopName;
@override final  String dropoffStopName;
@override final  bool boarded;
@override final  DateTime? boardedAt;
/// Null: still aboard (or not yet boarded).
@override final  DateTime? alightedAt;
/// Their ride is over and the driver hasn't rated them for it yet.
@override@JsonKey() final  bool canRate;
/// What the whole booking owes in cash, not each seat; null when it was
/// paid in the app.
@override@JsonKey(fromJson: decimalStringOrNull) final  String? cashAmount;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  CashStatus? cashStatus;

/// Create a copy of ManifestEntryResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ManifestEntryResponseCopyWith<_ManifestEntryResponse> get copyWith => __$ManifestEntryResponseCopyWithImpl<_ManifestEntryResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ManifestEntryResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ManifestEntryResponse&&(identical(other.ticketId, ticketId) || other.ticketId == ticketId)&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.seatId, seatId) || other.seatId == seatId)&&(identical(other.seatLabel, seatLabel) || other.seatLabel == seatLabel)&&(identical(other.passengerFullName, passengerFullName) || other.passengerFullName == passengerFullName)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.canCall, canCall) || other.canCall == canCall)&&(identical(other.pickupStopName, pickupStopName) || other.pickupStopName == pickupStopName)&&(identical(other.dropoffStopName, dropoffStopName) || other.dropoffStopName == dropoffStopName)&&(identical(other.boarded, boarded) || other.boarded == boarded)&&(identical(other.boardedAt, boardedAt) || other.boardedAt == boardedAt)&&(identical(other.alightedAt, alightedAt) || other.alightedAt == alightedAt)&&(identical(other.canRate, canRate) || other.canRate == canRate)&&(identical(other.cashAmount, cashAmount) || other.cashAmount == cashAmount)&&(identical(other.cashStatus, cashStatus) || other.cashStatus == cashStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ticketId,bookingPassengerId,bookingReference,seatId,seatLabel,passengerFullName,bookingId,canCall,pickupStopName,dropoffStopName,boarded,boardedAt,alightedAt,canRate,cashAmount,cashStatus);



}

/// @nodoc
abstract mixin class _$ManifestEntryResponseCopyWith<$Res> implements $ManifestEntryResponseCopyWith<$Res> {
  factory _$ManifestEntryResponseCopyWith(_ManifestEntryResponse value, $Res Function(_ManifestEntryResponse) _then) = __$ManifestEntryResponseCopyWithImpl;
@override @useResult
$Res call({
 String ticketId, String bookingPassengerId, String bookingReference, String seatId, String seatLabel, String passengerFullName, String? bookingId, bool canCall, String pickupStopName, String dropoffStopName, bool boarded, DateTime? boardedAt, DateTime? alightedAt, bool canRate,@JsonKey(fromJson: decimalStringOrNull) String? cashAmount,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) CashStatus? cashStatus
});




}
/// @nodoc
class __$ManifestEntryResponseCopyWithImpl<$Res>
    implements _$ManifestEntryResponseCopyWith<$Res> {
  __$ManifestEntryResponseCopyWithImpl(this._self, this._then);

  final _ManifestEntryResponse _self;
  final $Res Function(_ManifestEntryResponse) _then;

/// Create a copy of ManifestEntryResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ticketId = null,Object? bookingPassengerId = null,Object? bookingReference = null,Object? seatId = null,Object? seatLabel = null,Object? passengerFullName = null,Object? bookingId = freezed,Object? canCall = null,Object? pickupStopName = null,Object? dropoffStopName = null,Object? boarded = null,Object? boardedAt = freezed,Object? alightedAt = freezed,Object? canRate = null,Object? cashAmount = freezed,Object? cashStatus = freezed,}) {
  return _then(_ManifestEntryResponse(
ticketId: null == ticketId ? _self.ticketId : ticketId // ignore: cast_nullable_to_non_nullable
as String,bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,seatId: null == seatId ? _self.seatId : seatId // ignore: cast_nullable_to_non_nullable
as String,seatLabel: null == seatLabel ? _self.seatLabel : seatLabel // ignore: cast_nullable_to_non_nullable
as String,passengerFullName: null == passengerFullName ? _self.passengerFullName : passengerFullName // ignore: cast_nullable_to_non_nullable
as String,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,canCall: null == canCall ? _self.canCall : canCall // ignore: cast_nullable_to_non_nullable
as bool,pickupStopName: null == pickupStopName ? _self.pickupStopName : pickupStopName // ignore: cast_nullable_to_non_nullable
as String,dropoffStopName: null == dropoffStopName ? _self.dropoffStopName : dropoffStopName // ignore: cast_nullable_to_non_nullable
as String,boarded: null == boarded ? _self.boarded : boarded // ignore: cast_nullable_to_non_nullable
as bool,boardedAt: freezed == boardedAt ? _self.boardedAt : boardedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,alightedAt: freezed == alightedAt ? _self.alightedAt : alightedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,canRate: null == canRate ? _self.canRate : canRate // ignore: cast_nullable_to_non_nullable
as bool,cashAmount: freezed == cashAmount ? _self.cashAmount : cashAmount // ignore: cast_nullable_to_non_nullable
as String?,cashStatus: freezed == cashStatus ? _self.cashStatus : cashStatus // ignore: cast_nullable_to_non_nullable
as CashStatus?,
  ));
}


}


/// @nodoc
mixin _$CashAnswerResponse {

 String get bookingId;@JsonKey(fromJson: decimalString) String get amount; bool get received;
/// Create a copy of CashAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CashAnswerResponseCopyWith<CashAnswerResponse> get copyWith => _$CashAnswerResponseCopyWithImpl<CashAnswerResponse>(this as CashAnswerResponse, _$identity);

  /// Serializes this CashAnswerResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CashAnswerResponse&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.received, received) || other.received == received));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingId,amount,received);



}

/// @nodoc
abstract mixin class $CashAnswerResponseCopyWith<$Res>  {
  factory $CashAnswerResponseCopyWith(CashAnswerResponse value, $Res Function(CashAnswerResponse) _then) = _$CashAnswerResponseCopyWithImpl;
@useResult
$Res call({
 String bookingId,@JsonKey(fromJson: decimalString) String amount, bool received
});




}
/// @nodoc
class _$CashAnswerResponseCopyWithImpl<$Res>
    implements $CashAnswerResponseCopyWith<$Res> {
  _$CashAnswerResponseCopyWithImpl(this._self, this._then);

  final CashAnswerResponse _self;
  final $Res Function(CashAnswerResponse) _then;

/// Create a copy of CashAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingId = null,Object? amount = null,Object? received = null,}) {
  return _then(CashAnswerResponse(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,received: null == received ? _self.received : received // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [CashAnswerResponse].
extension CashAnswerResponsePatterns on CashAnswerResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CashAnswerResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CashAnswerResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CashAnswerResponse value)  $default,){
final _that = this;
switch (_that) {
case _CashAnswerResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CashAnswerResponse value)?  $default,){
final _that = this;
switch (_that) {
case _CashAnswerResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingId, @JsonKey(fromJson: decimalString)  String amount,  bool received)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CashAnswerResponse() when $default != null:
return $default(_that.bookingId,_that.amount,_that.received);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingId, @JsonKey(fromJson: decimalString)  String amount,  bool received)  $default,) {final _that = this;
switch (_that) {
case _CashAnswerResponse():
return $default(_that.bookingId,_that.amount,_that.received);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingId, @JsonKey(fromJson: decimalString)  String amount,  bool received)?  $default,) {final _that = this;
switch (_that) {
case _CashAnswerResponse() when $default != null:
return $default(_that.bookingId,_that.amount,_that.received);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CashAnswerResponse implements CashAnswerResponse {
  const _CashAnswerResponse({required this.bookingId, @JsonKey(fromJson: decimalString) required this.amount, required this.received});
  factory _CashAnswerResponse.fromJson(Map<String, dynamic> json) => _$CashAnswerResponseFromJson(json);

@override final  String bookingId;
@override@JsonKey(fromJson: decimalString) final  String amount;
@override final  bool received;

/// Create a copy of CashAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CashAnswerResponseCopyWith<_CashAnswerResponse> get copyWith => __$CashAnswerResponseCopyWithImpl<_CashAnswerResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CashAnswerResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CashAnswerResponse&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.received, received) || other.received == received));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingId,amount,received);



}

/// @nodoc
abstract mixin class _$CashAnswerResponseCopyWith<$Res> implements $CashAnswerResponseCopyWith<$Res> {
  factory _$CashAnswerResponseCopyWith(_CashAnswerResponse value, $Res Function(_CashAnswerResponse) _then) = __$CashAnswerResponseCopyWithImpl;
@override @useResult
$Res call({
 String bookingId,@JsonKey(fromJson: decimalString) String amount, bool received
});




}
/// @nodoc
class __$CashAnswerResponseCopyWithImpl<$Res>
    implements _$CashAnswerResponseCopyWith<$Res> {
  __$CashAnswerResponseCopyWithImpl(this._self, this._then);

  final _CashAnswerResponse _self;
  final $Res Function(_CashAnswerResponse) _then;

/// Create a copy of CashAnswerResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingId = null,Object? amount = null,Object? received = null,}) {
  return _then(_CashAnswerResponse(
bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,received: null == received ? _self.received : received // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$AlightResponse {

 String get bookingPassengerId; String get bookingId; DateTime? get alightedAt; String? get alightedStopId;@JsonKey(unknownEnumValue: AlightedHow.driver) AlightedHow? get alightedHow;@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus get bookingStatus;
/// Create a copy of AlightResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AlightResponseCopyWith<AlightResponse> get copyWith => _$AlightResponseCopyWithImpl<AlightResponse>(this as AlightResponse, _$identity);

  /// Serializes this AlightResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AlightResponse&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.alightedAt, alightedAt) || other.alightedAt == alightedAt)&&(identical(other.alightedStopId, alightedStopId) || other.alightedStopId == alightedStopId)&&(identical(other.alightedHow, alightedHow) || other.alightedHow == alightedHow)&&(identical(other.bookingStatus, bookingStatus) || other.bookingStatus == bookingStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingPassengerId,bookingId,alightedAt,alightedStopId,alightedHow,bookingStatus);



}

/// @nodoc
abstract mixin class $AlightResponseCopyWith<$Res>  {
  factory $AlightResponseCopyWith(AlightResponse value, $Res Function(AlightResponse) _then) = _$AlightResponseCopyWithImpl;
@useResult
$Res call({
 String bookingPassengerId, String bookingId, DateTime? alightedAt, String? alightedStopId,@JsonKey(unknownEnumValue: AlightedHow.driver) AlightedHow? alightedHow,@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus bookingStatus
});




}
/// @nodoc
class _$AlightResponseCopyWithImpl<$Res>
    implements $AlightResponseCopyWith<$Res> {
  _$AlightResponseCopyWithImpl(this._self, this._then);

  final AlightResponse _self;
  final $Res Function(AlightResponse) _then;

/// Create a copy of AlightResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingPassengerId = null,Object? bookingId = null,Object? alightedAt = freezed,Object? alightedStopId = freezed,Object? alightedHow = freezed,Object? bookingStatus = null,}) {
  return _then(AlightResponse(
bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,alightedAt: freezed == alightedAt ? _self.alightedAt : alightedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,alightedStopId: freezed == alightedStopId ? _self.alightedStopId : alightedStopId // ignore: cast_nullable_to_non_nullable
as String?,alightedHow: freezed == alightedHow ? _self.alightedHow : alightedHow // ignore: cast_nullable_to_non_nullable
as AlightedHow?,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as BookingStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [AlightResponse].
extension AlightResponsePatterns on AlightResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AlightResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AlightResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AlightResponse value)  $default,){
final _that = this;
switch (_that) {
case _AlightResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AlightResponse value)?  $default,){
final _that = this;
switch (_that) {
case _AlightResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingPassengerId,  String bookingId,  DateTime? alightedAt,  String? alightedStopId, @JsonKey(unknownEnumValue: AlightedHow.driver)  AlightedHow? alightedHow, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AlightResponse() when $default != null:
return $default(_that.bookingPassengerId,_that.bookingId,_that.alightedAt,_that.alightedStopId,_that.alightedHow,_that.bookingStatus);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingPassengerId,  String bookingId,  DateTime? alightedAt,  String? alightedStopId, @JsonKey(unknownEnumValue: AlightedHow.driver)  AlightedHow? alightedHow, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus)  $default,) {final _that = this;
switch (_that) {
case _AlightResponse():
return $default(_that.bookingPassengerId,_that.bookingId,_that.alightedAt,_that.alightedStopId,_that.alightedHow,_that.bookingStatus);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingPassengerId,  String bookingId,  DateTime? alightedAt,  String? alightedStopId, @JsonKey(unknownEnumValue: AlightedHow.driver)  AlightedHow? alightedHow, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus)?  $default,) {final _that = this;
switch (_that) {
case _AlightResponse() when $default != null:
return $default(_that.bookingPassengerId,_that.bookingId,_that.alightedAt,_that.alightedStopId,_that.alightedHow,_that.bookingStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AlightResponse implements AlightResponse {
  const _AlightResponse({required this.bookingPassengerId, required this.bookingId, this.alightedAt, this.alightedStopId, @JsonKey(unknownEnumValue: AlightedHow.driver) this.alightedHow, @JsonKey(unknownEnumValue: BookingStatus.confirmed) required this.bookingStatus});
  factory _AlightResponse.fromJson(Map<String, dynamic> json) => _$AlightResponseFromJson(json);

@override final  String bookingPassengerId;
@override final  String bookingId;
@override final  DateTime? alightedAt;
@override final  String? alightedStopId;
@override@JsonKey(unknownEnumValue: AlightedHow.driver) final  AlightedHow? alightedHow;
@override@JsonKey(unknownEnumValue: BookingStatus.confirmed) final  BookingStatus bookingStatus;

/// Create a copy of AlightResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AlightResponseCopyWith<_AlightResponse> get copyWith => __$AlightResponseCopyWithImpl<_AlightResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AlightResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AlightResponse&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.alightedAt, alightedAt) || other.alightedAt == alightedAt)&&(identical(other.alightedStopId, alightedStopId) || other.alightedStopId == alightedStopId)&&(identical(other.alightedHow, alightedHow) || other.alightedHow == alightedHow)&&(identical(other.bookingStatus, bookingStatus) || other.bookingStatus == bookingStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingPassengerId,bookingId,alightedAt,alightedStopId,alightedHow,bookingStatus);



}

/// @nodoc
abstract mixin class _$AlightResponseCopyWith<$Res> implements $AlightResponseCopyWith<$Res> {
  factory _$AlightResponseCopyWith(_AlightResponse value, $Res Function(_AlightResponse) _then) = __$AlightResponseCopyWithImpl;
@override @useResult
$Res call({
 String bookingPassengerId, String bookingId, DateTime? alightedAt, String? alightedStopId,@JsonKey(unknownEnumValue: AlightedHow.driver) AlightedHow? alightedHow,@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus bookingStatus
});




}
/// @nodoc
class __$AlightResponseCopyWithImpl<$Res>
    implements _$AlightResponseCopyWith<$Res> {
  __$AlightResponseCopyWithImpl(this._self, this._then);

  final _AlightResponse _self;
  final $Res Function(_AlightResponse) _then;

/// Create a copy of AlightResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingPassengerId = null,Object? bookingId = null,Object? alightedAt = freezed,Object? alightedStopId = freezed,Object? alightedHow = freezed,Object? bookingStatus = null,}) {
  return _then(_AlightResponse(
bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,alightedAt: freezed == alightedAt ? _self.alightedAt : alightedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,alightedStopId: freezed == alightedStopId ? _self.alightedStopId : alightedStopId // ignore: cast_nullable_to_non_nullable
as String?,alightedHow: freezed == alightedHow ? _self.alightedHow : alightedHow // ignore: cast_nullable_to_non_nullable
as AlightedHow?,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as BookingStatus,
  ));
}


}


/// @nodoc
mixin _$NoShowResponse {

 String get bookingPassengerId; String get bookingId;/// [BookingStatus.cancelled]: that was their last chance.
@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus get bookingStatus; bool get movedToNextVehicle; bool get awaitingNextVehicle;
/// Create a copy of NoShowResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$NoShowResponseCopyWith<NoShowResponse> get copyWith => _$NoShowResponseCopyWithImpl<NoShowResponse>(this as NoShowResponse, _$identity);

  /// Serializes this NoShowResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is NoShowResponse&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingStatus, bookingStatus) || other.bookingStatus == bookingStatus)&&(identical(other.movedToNextVehicle, movedToNextVehicle) || other.movedToNextVehicle == movedToNextVehicle)&&(identical(other.awaitingNextVehicle, awaitingNextVehicle) || other.awaitingNextVehicle == awaitingNextVehicle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingPassengerId,bookingId,bookingStatus,movedToNextVehicle,awaitingNextVehicle);



}

/// @nodoc
abstract mixin class $NoShowResponseCopyWith<$Res>  {
  factory $NoShowResponseCopyWith(NoShowResponse value, $Res Function(NoShowResponse) _then) = _$NoShowResponseCopyWithImpl;
@useResult
$Res call({
 String bookingPassengerId, String bookingId,@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus bookingStatus, bool movedToNextVehicle, bool awaitingNextVehicle
});




}
/// @nodoc
class _$NoShowResponseCopyWithImpl<$Res>
    implements $NoShowResponseCopyWith<$Res> {
  _$NoShowResponseCopyWithImpl(this._self, this._then);

  final NoShowResponse _self;
  final $Res Function(NoShowResponse) _then;

/// Create a copy of NoShowResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingPassengerId = null,Object? bookingId = null,Object? bookingStatus = null,Object? movedToNextVehicle = null,Object? awaitingNextVehicle = null,}) {
  return _then(NoShowResponse(
bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as BookingStatus,movedToNextVehicle: null == movedToNextVehicle ? _self.movedToNextVehicle : movedToNextVehicle // ignore: cast_nullable_to_non_nullable
as bool,awaitingNextVehicle: null == awaitingNextVehicle ? _self.awaitingNextVehicle : awaitingNextVehicle // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [NoShowResponse].
extension NoShowResponsePatterns on NoShowResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _NoShowResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _NoShowResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _NoShowResponse value)  $default,){
final _that = this;
switch (_that) {
case _NoShowResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _NoShowResponse value)?  $default,){
final _that = this;
switch (_that) {
case _NoShowResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingPassengerId,  String bookingId, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus,  bool movedToNextVehicle,  bool awaitingNextVehicle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _NoShowResponse() when $default != null:
return $default(_that.bookingPassengerId,_that.bookingId,_that.bookingStatus,_that.movedToNextVehicle,_that.awaitingNextVehicle);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingPassengerId,  String bookingId, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus,  bool movedToNextVehicle,  bool awaitingNextVehicle)  $default,) {final _that = this;
switch (_that) {
case _NoShowResponse():
return $default(_that.bookingPassengerId,_that.bookingId,_that.bookingStatus,_that.movedToNextVehicle,_that.awaitingNextVehicle);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingPassengerId,  String bookingId, @JsonKey(unknownEnumValue: BookingStatus.confirmed)  BookingStatus bookingStatus,  bool movedToNextVehicle,  bool awaitingNextVehicle)?  $default,) {final _that = this;
switch (_that) {
case _NoShowResponse() when $default != null:
return $default(_that.bookingPassengerId,_that.bookingId,_that.bookingStatus,_that.movedToNextVehicle,_that.awaitingNextVehicle);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _NoShowResponse implements NoShowResponse {
  const _NoShowResponse({required this.bookingPassengerId, required this.bookingId, @JsonKey(unknownEnumValue: BookingStatus.confirmed) required this.bookingStatus, required this.movedToNextVehicle, required this.awaitingNextVehicle});
  factory _NoShowResponse.fromJson(Map<String, dynamic> json) => _$NoShowResponseFromJson(json);

@override final  String bookingPassengerId;
@override final  String bookingId;
/// [BookingStatus.cancelled]: that was their last chance.
@override@JsonKey(unknownEnumValue: BookingStatus.confirmed) final  BookingStatus bookingStatus;
@override final  bool movedToNextVehicle;
@override final  bool awaitingNextVehicle;

/// Create a copy of NoShowResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$NoShowResponseCopyWith<_NoShowResponse> get copyWith => __$NoShowResponseCopyWithImpl<_NoShowResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$NoShowResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _NoShowResponse&&(identical(other.bookingPassengerId, bookingPassengerId) || other.bookingPassengerId == bookingPassengerId)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.bookingStatus, bookingStatus) || other.bookingStatus == bookingStatus)&&(identical(other.movedToNextVehicle, movedToNextVehicle) || other.movedToNextVehicle == movedToNextVehicle)&&(identical(other.awaitingNextVehicle, awaitingNextVehicle) || other.awaitingNextVehicle == awaitingNextVehicle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingPassengerId,bookingId,bookingStatus,movedToNextVehicle,awaitingNextVehicle);



}

/// @nodoc
abstract mixin class _$NoShowResponseCopyWith<$Res> implements $NoShowResponseCopyWith<$Res> {
  factory _$NoShowResponseCopyWith(_NoShowResponse value, $Res Function(_NoShowResponse) _then) = __$NoShowResponseCopyWithImpl;
@override @useResult
$Res call({
 String bookingPassengerId, String bookingId,@JsonKey(unknownEnumValue: BookingStatus.confirmed) BookingStatus bookingStatus, bool movedToNextVehicle, bool awaitingNextVehicle
});




}
/// @nodoc
class __$NoShowResponseCopyWithImpl<$Res>
    implements _$NoShowResponseCopyWith<$Res> {
  __$NoShowResponseCopyWithImpl(this._self, this._then);

  final _NoShowResponse _self;
  final $Res Function(_NoShowResponse) _then;

/// Create a copy of NoShowResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingPassengerId = null,Object? bookingId = null,Object? bookingStatus = null,Object? movedToNextVehicle = null,Object? awaitingNextVehicle = null,}) {
  return _then(_NoShowResponse(
bookingPassengerId: null == bookingPassengerId ? _self.bookingPassengerId : bookingPassengerId // ignore: cast_nullable_to_non_nullable
as String,bookingId: null == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String,bookingStatus: null == bookingStatus ? _self.bookingStatus : bookingStatus // ignore: cast_nullable_to_non_nullable
as BookingStatus,movedToNextVehicle: null == movedToNextVehicle ? _self.movedToNextVehicle : movedToNextVehicle // ignore: cast_nullable_to_non_nullable
as bool,awaitingNextVehicle: null == awaitingNextVehicle ? _self.awaitingNextVehicle : awaitingNextVehicle // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$RatePassengerRequest {

 int get score; String? get comment;
/// Create a copy of RatePassengerRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RatePassengerRequestCopyWith<RatePassengerRequest> get copyWith => _$RatePassengerRequestCopyWithImpl<RatePassengerRequest>(this as RatePassengerRequest, _$identity);

  /// Serializes this RatePassengerRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RatePassengerRequest&&(identical(other.score, score) || other.score == score)&&(identical(other.comment, comment) || other.comment == comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,score,comment);



}

/// @nodoc
abstract mixin class $RatePassengerRequestCopyWith<$Res>  {
  factory $RatePassengerRequestCopyWith(RatePassengerRequest value, $Res Function(RatePassengerRequest) _then) = _$RatePassengerRequestCopyWithImpl;
@useResult
$Res call({
 int score, String? comment
});




}
/// @nodoc
class _$RatePassengerRequestCopyWithImpl<$Res>
    implements $RatePassengerRequestCopyWith<$Res> {
  _$RatePassengerRequestCopyWithImpl(this._self, this._then);

  final RatePassengerRequest _self;
  final $Res Function(RatePassengerRequest) _then;

/// Create a copy of RatePassengerRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? score = null,Object? comment = freezed,}) {
  return _then(RatePassengerRequest(
score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [RatePassengerRequest].
extension RatePassengerRequestPatterns on RatePassengerRequest {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RatePassengerRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RatePassengerRequest() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RatePassengerRequest value)  $default,){
final _that = this;
switch (_that) {
case _RatePassengerRequest():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RatePassengerRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RatePassengerRequest() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int score,  String? comment)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RatePassengerRequest() when $default != null:
return $default(_that.score,_that.comment);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int score,  String? comment)  $default,) {final _that = this;
switch (_that) {
case _RatePassengerRequest():
return $default(_that.score,_that.comment);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int score,  String? comment)?  $default,) {final _that = this;
switch (_that) {
case _RatePassengerRequest() when $default != null:
return $default(_that.score,_that.comment);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RatePassengerRequest implements RatePassengerRequest {
  const _RatePassengerRequest({required this.score, this.comment});
  factory _RatePassengerRequest.fromJson(Map<String, dynamic> json) => _$RatePassengerRequestFromJson(json);

@override final  int score;
@override final  String? comment;

/// Create a copy of RatePassengerRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RatePassengerRequestCopyWith<_RatePassengerRequest> get copyWith => __$RatePassengerRequestCopyWithImpl<_RatePassengerRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RatePassengerRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RatePassengerRequest&&(identical(other.score, score) || other.score == score)&&(identical(other.comment, comment) || other.comment == comment));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,score,comment);



}

/// @nodoc
abstract mixin class _$RatePassengerRequestCopyWith<$Res> implements $RatePassengerRequestCopyWith<$Res> {
  factory _$RatePassengerRequestCopyWith(_RatePassengerRequest value, $Res Function(_RatePassengerRequest) _then) = __$RatePassengerRequestCopyWithImpl;
@override @useResult
$Res call({
 int score, String? comment
});




}
/// @nodoc
class __$RatePassengerRequestCopyWithImpl<$Res>
    implements _$RatePassengerRequestCopyWith<$Res> {
  __$RatePassengerRequestCopyWithImpl(this._self, this._then);

  final _RatePassengerRequest _self;
  final $Res Function(_RatePassengerRequest) _then;

/// Create a copy of RatePassengerRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? score = null,Object? comment = freezed,}) {
  return _then(_RatePassengerRequest(
score: null == score ? _self.score : score // ignore: cast_nullable_to_non_nullable
as int,comment: freezed == comment ? _self.comment : comment // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$DriverPerformanceResponse {

 int get days; int get requestsReceived; int get requestsAccepted; int? get acceptanceRate; int get tripsAccepted; int get tripsCancelled; int? get cancellationRate;
/// Create a copy of DriverPerformanceResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverPerformanceResponseCopyWith<DriverPerformanceResponse> get copyWith => _$DriverPerformanceResponseCopyWithImpl<DriverPerformanceResponse>(this as DriverPerformanceResponse, _$identity);

  /// Serializes this DriverPerformanceResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverPerformanceResponse&&(identical(other.days, days) || other.days == days)&&(identical(other.requestsReceived, requestsReceived) || other.requestsReceived == requestsReceived)&&(identical(other.requestsAccepted, requestsAccepted) || other.requestsAccepted == requestsAccepted)&&(identical(other.acceptanceRate, acceptanceRate) || other.acceptanceRate == acceptanceRate)&&(identical(other.tripsAccepted, tripsAccepted) || other.tripsAccepted == tripsAccepted)&&(identical(other.tripsCancelled, tripsCancelled) || other.tripsCancelled == tripsCancelled)&&(identical(other.cancellationRate, cancellationRate) || other.cancellationRate == cancellationRate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,days,requestsReceived,requestsAccepted,acceptanceRate,tripsAccepted,tripsCancelled,cancellationRate);



}

/// @nodoc
abstract mixin class $DriverPerformanceResponseCopyWith<$Res>  {
  factory $DriverPerformanceResponseCopyWith(DriverPerformanceResponse value, $Res Function(DriverPerformanceResponse) _then) = _$DriverPerformanceResponseCopyWithImpl;
@useResult
$Res call({
 int days, int requestsReceived, int requestsAccepted, int? acceptanceRate, int tripsAccepted, int tripsCancelled, int? cancellationRate
});




}
/// @nodoc
class _$DriverPerformanceResponseCopyWithImpl<$Res>
    implements $DriverPerformanceResponseCopyWith<$Res> {
  _$DriverPerformanceResponseCopyWithImpl(this._self, this._then);

  final DriverPerformanceResponse _self;
  final $Res Function(DriverPerformanceResponse) _then;

/// Create a copy of DriverPerformanceResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? days = null,Object? requestsReceived = null,Object? requestsAccepted = null,Object? acceptanceRate = freezed,Object? tripsAccepted = null,Object? tripsCancelled = null,Object? cancellationRate = freezed,}) {
  return _then(DriverPerformanceResponse(
days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int,requestsReceived: null == requestsReceived ? _self.requestsReceived : requestsReceived // ignore: cast_nullable_to_non_nullable
as int,requestsAccepted: null == requestsAccepted ? _self.requestsAccepted : requestsAccepted // ignore: cast_nullable_to_non_nullable
as int,acceptanceRate: freezed == acceptanceRate ? _self.acceptanceRate : acceptanceRate // ignore: cast_nullable_to_non_nullable
as int?,tripsAccepted: null == tripsAccepted ? _self.tripsAccepted : tripsAccepted // ignore: cast_nullable_to_non_nullable
as int,tripsCancelled: null == tripsCancelled ? _self.tripsCancelled : tripsCancelled // ignore: cast_nullable_to_non_nullable
as int,cancellationRate: freezed == cancellationRate ? _self.cancellationRate : cancellationRate // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverPerformanceResponse].
extension DriverPerformanceResponsePatterns on DriverPerformanceResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverPerformanceResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverPerformanceResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverPerformanceResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverPerformanceResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverPerformanceResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverPerformanceResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int days,  int requestsReceived,  int requestsAccepted,  int? acceptanceRate,  int tripsAccepted,  int tripsCancelled,  int? cancellationRate)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverPerformanceResponse() when $default != null:
return $default(_that.days,_that.requestsReceived,_that.requestsAccepted,_that.acceptanceRate,_that.tripsAccepted,_that.tripsCancelled,_that.cancellationRate);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int days,  int requestsReceived,  int requestsAccepted,  int? acceptanceRate,  int tripsAccepted,  int tripsCancelled,  int? cancellationRate)  $default,) {final _that = this;
switch (_that) {
case _DriverPerformanceResponse():
return $default(_that.days,_that.requestsReceived,_that.requestsAccepted,_that.acceptanceRate,_that.tripsAccepted,_that.tripsCancelled,_that.cancellationRate);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int days,  int requestsReceived,  int requestsAccepted,  int? acceptanceRate,  int tripsAccepted,  int tripsCancelled,  int? cancellationRate)?  $default,) {final _that = this;
switch (_that) {
case _DriverPerformanceResponse() when $default != null:
return $default(_that.days,_that.requestsReceived,_that.requestsAccepted,_that.acceptanceRate,_that.tripsAccepted,_that.tripsCancelled,_that.cancellationRate);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverPerformanceResponse implements DriverPerformanceResponse {
  const _DriverPerformanceResponse({required this.days, required this.requestsReceived, required this.requestsAccepted, this.acceptanceRate, required this.tripsAccepted, required this.tripsCancelled, this.cancellationRate});
  factory _DriverPerformanceResponse.fromJson(Map<String, dynamic> json) => _$DriverPerformanceResponseFromJson(json);

@override final  int days;
@override final  int requestsReceived;
@override final  int requestsAccepted;
@override final  int? acceptanceRate;
@override final  int tripsAccepted;
@override final  int tripsCancelled;
@override final  int? cancellationRate;

/// Create a copy of DriverPerformanceResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverPerformanceResponseCopyWith<_DriverPerformanceResponse> get copyWith => __$DriverPerformanceResponseCopyWithImpl<_DriverPerformanceResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverPerformanceResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverPerformanceResponse&&(identical(other.days, days) || other.days == days)&&(identical(other.requestsReceived, requestsReceived) || other.requestsReceived == requestsReceived)&&(identical(other.requestsAccepted, requestsAccepted) || other.requestsAccepted == requestsAccepted)&&(identical(other.acceptanceRate, acceptanceRate) || other.acceptanceRate == acceptanceRate)&&(identical(other.tripsAccepted, tripsAccepted) || other.tripsAccepted == tripsAccepted)&&(identical(other.tripsCancelled, tripsCancelled) || other.tripsCancelled == tripsCancelled)&&(identical(other.cancellationRate, cancellationRate) || other.cancellationRate == cancellationRate));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,days,requestsReceived,requestsAccepted,acceptanceRate,tripsAccepted,tripsCancelled,cancellationRate);



}

/// @nodoc
abstract mixin class _$DriverPerformanceResponseCopyWith<$Res> implements $DriverPerformanceResponseCopyWith<$Res> {
  factory _$DriverPerformanceResponseCopyWith(_DriverPerformanceResponse value, $Res Function(_DriverPerformanceResponse) _then) = __$DriverPerformanceResponseCopyWithImpl;
@override @useResult
$Res call({
 int days, int requestsReceived, int requestsAccepted, int? acceptanceRate, int tripsAccepted, int tripsCancelled, int? cancellationRate
});




}
/// @nodoc
class __$DriverPerformanceResponseCopyWithImpl<$Res>
    implements _$DriverPerformanceResponseCopyWith<$Res> {
  __$DriverPerformanceResponseCopyWithImpl(this._self, this._then);

  final _DriverPerformanceResponse _self;
  final $Res Function(_DriverPerformanceResponse) _then;

/// Create a copy of DriverPerformanceResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? days = null,Object? requestsReceived = null,Object? requestsAccepted = null,Object? acceptanceRate = freezed,Object? tripsAccepted = null,Object? tripsCancelled = null,Object? cancellationRate = freezed,}) {
  return _then(_DriverPerformanceResponse(
days: null == days ? _self.days : days // ignore: cast_nullable_to_non_nullable
as int,requestsReceived: null == requestsReceived ? _self.requestsReceived : requestsReceived // ignore: cast_nullable_to_non_nullable
as int,requestsAccepted: null == requestsAccepted ? _self.requestsAccepted : requestsAccepted // ignore: cast_nullable_to_non_nullable
as int,acceptanceRate: freezed == acceptanceRate ? _self.acceptanceRate : acceptanceRate // ignore: cast_nullable_to_non_nullable
as int?,tripsAccepted: null == tripsAccepted ? _self.tripsAccepted : tripsAccepted // ignore: cast_nullable_to_non_nullable
as int,tripsCancelled: null == tripsCancelled ? _self.tripsCancelled : tripsCancelled // ignore: cast_nullable_to_non_nullable
as int,cancellationRate: freezed == cancellationRate ? _self.cancellationRate : cancellationRate // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$EarningsBucketResponse {

 DateTime get start;@JsonKey(fromJson: decimalString) String get total; int get tripsCount;
/// Create a copy of EarningsBucketResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EarningsBucketResponseCopyWith<EarningsBucketResponse> get copyWith => _$EarningsBucketResponseCopyWithImpl<EarningsBucketResponse>(this as EarningsBucketResponse, _$identity);

  /// Serializes this EarningsBucketResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EarningsBucketResponse&&(identical(other.start, start) || other.start == start)&&(identical(other.total, total) || other.total == total)&&(identical(other.tripsCount, tripsCount) || other.tripsCount == tripsCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,start,total,tripsCount);



}

/// @nodoc
abstract mixin class $EarningsBucketResponseCopyWith<$Res>  {
  factory $EarningsBucketResponseCopyWith(EarningsBucketResponse value, $Res Function(EarningsBucketResponse) _then) = _$EarningsBucketResponseCopyWithImpl;
@useResult
$Res call({
 DateTime start,@JsonKey(fromJson: decimalString) String total, int tripsCount
});




}
/// @nodoc
class _$EarningsBucketResponseCopyWithImpl<$Res>
    implements $EarningsBucketResponseCopyWith<$Res> {
  _$EarningsBucketResponseCopyWithImpl(this._self, this._then);

  final EarningsBucketResponse _self;
  final $Res Function(EarningsBucketResponse) _then;

/// Create a copy of EarningsBucketResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? start = null,Object? total = null,Object? tripsCount = null,}) {
  return _then(EarningsBucketResponse(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,tripsCount: null == tripsCount ? _self.tripsCount : tripsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [EarningsBucketResponse].
extension EarningsBucketResponsePatterns on EarningsBucketResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EarningsBucketResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EarningsBucketResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EarningsBucketResponse value)  $default,){
final _that = this;
switch (_that) {
case _EarningsBucketResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EarningsBucketResponse value)?  $default,){
final _that = this;
switch (_that) {
case _EarningsBucketResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DateTime start, @JsonKey(fromJson: decimalString)  String total,  int tripsCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EarningsBucketResponse() when $default != null:
return $default(_that.start,_that.total,_that.tripsCount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DateTime start, @JsonKey(fromJson: decimalString)  String total,  int tripsCount)  $default,) {final _that = this;
switch (_that) {
case _EarningsBucketResponse():
return $default(_that.start,_that.total,_that.tripsCount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DateTime start, @JsonKey(fromJson: decimalString)  String total,  int tripsCount)?  $default,) {final _that = this;
switch (_that) {
case _EarningsBucketResponse() when $default != null:
return $default(_that.start,_that.total,_that.tripsCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EarningsBucketResponse implements EarningsBucketResponse {
  const _EarningsBucketResponse({required this.start, @JsonKey(fromJson: decimalString) required this.total, required this.tripsCount});
  factory _EarningsBucketResponse.fromJson(Map<String, dynamic> json) => _$EarningsBucketResponseFromJson(json);

@override final  DateTime start;
@override@JsonKey(fromJson: decimalString) final  String total;
@override final  int tripsCount;

/// Create a copy of EarningsBucketResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EarningsBucketResponseCopyWith<_EarningsBucketResponse> get copyWith => __$EarningsBucketResponseCopyWithImpl<_EarningsBucketResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EarningsBucketResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EarningsBucketResponse&&(identical(other.start, start) || other.start == start)&&(identical(other.total, total) || other.total == total)&&(identical(other.tripsCount, tripsCount) || other.tripsCount == tripsCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,start,total,tripsCount);



}

/// @nodoc
abstract mixin class _$EarningsBucketResponseCopyWith<$Res> implements $EarningsBucketResponseCopyWith<$Res> {
  factory _$EarningsBucketResponseCopyWith(_EarningsBucketResponse value, $Res Function(_EarningsBucketResponse) _then) = __$EarningsBucketResponseCopyWithImpl;
@override @useResult
$Res call({
 DateTime start,@JsonKey(fromJson: decimalString) String total, int tripsCount
});




}
/// @nodoc
class __$EarningsBucketResponseCopyWithImpl<$Res>
    implements _$EarningsBucketResponseCopyWith<$Res> {
  __$EarningsBucketResponseCopyWithImpl(this._self, this._then);

  final _EarningsBucketResponse _self;
  final $Res Function(_EarningsBucketResponse) _then;

/// Create a copy of EarningsBucketResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? start = null,Object? total = null,Object? tripsCount = null,}) {
  return _then(_EarningsBucketResponse(
start: null == start ? _self.start : start // ignore: cast_nullable_to_non_nullable
as DateTime,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,tripsCount: null == tripsCount ? _self.tripsCount : tripsCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$EarningsSummaryResponse {

@JsonKey(unknownEnumValue: EarningsPeriod.week) EarningsPeriod get period; String get currency;@JsonKey(fromJson: decimalString) String get total; int get tripsCount;/// Withdrawals requested but not yet paid out.
@JsonKey(fromJson: decimalString) String get pendingWithdrawalsTotal; List<EarningsBucketResponse> get buckets;
/// Create a copy of EarningsSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EarningsSummaryResponseCopyWith<EarningsSummaryResponse> get copyWith => _$EarningsSummaryResponseCopyWithImpl<EarningsSummaryResponse>(this as EarningsSummaryResponse, _$identity);

  /// Serializes this EarningsSummaryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EarningsSummaryResponse&&(identical(other.period, period) || other.period == period)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.total, total) || other.total == total)&&(identical(other.tripsCount, tripsCount) || other.tripsCount == tripsCount)&&(identical(other.pendingWithdrawalsTotal, pendingWithdrawalsTotal) || other.pendingWithdrawalsTotal == pendingWithdrawalsTotal)&&const DeepCollectionEquality().equals(other.buckets, buckets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,period,currency,total,tripsCount,pendingWithdrawalsTotal,const DeepCollectionEquality().hash(buckets));



}

/// @nodoc
abstract mixin class $EarningsSummaryResponseCopyWith<$Res>  {
  factory $EarningsSummaryResponseCopyWith(EarningsSummaryResponse value, $Res Function(EarningsSummaryResponse) _then) = _$EarningsSummaryResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: EarningsPeriod.week) EarningsPeriod period, String currency,@JsonKey(fromJson: decimalString) String total, int tripsCount,@JsonKey(fromJson: decimalString) String pendingWithdrawalsTotal, List<EarningsBucketResponse> buckets
});




}
/// @nodoc
class _$EarningsSummaryResponseCopyWithImpl<$Res>
    implements $EarningsSummaryResponseCopyWith<$Res> {
  _$EarningsSummaryResponseCopyWithImpl(this._self, this._then);

  final EarningsSummaryResponse _self;
  final $Res Function(EarningsSummaryResponse) _then;

/// Create a copy of EarningsSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? period = null,Object? currency = null,Object? total = null,Object? tripsCount = null,Object? pendingWithdrawalsTotal = null,Object? buckets = null,}) {
  return _then(EarningsSummaryResponse(
period: null == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as EarningsPeriod,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,tripsCount: null == tripsCount ? _self.tripsCount : tripsCount // ignore: cast_nullable_to_non_nullable
as int,pendingWithdrawalsTotal: null == pendingWithdrawalsTotal ? _self.pendingWithdrawalsTotal : pendingWithdrawalsTotal // ignore: cast_nullable_to_non_nullable
as String,buckets: null == buckets ? _self.buckets : buckets // ignore: cast_nullable_to_non_nullable
as List<EarningsBucketResponse>,
  ));
}

}


/// Adds pattern-matching-related methods to [EarningsSummaryResponse].
extension EarningsSummaryResponsePatterns on EarningsSummaryResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EarningsSummaryResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EarningsSummaryResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EarningsSummaryResponse value)  $default,){
final _that = this;
switch (_that) {
case _EarningsSummaryResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EarningsSummaryResponse value)?  $default,){
final _that = this;
switch (_that) {
case _EarningsSummaryResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: EarningsPeriod.week)  EarningsPeriod period,  String currency, @JsonKey(fromJson: decimalString)  String total,  int tripsCount, @JsonKey(fromJson: decimalString)  String pendingWithdrawalsTotal,  List<EarningsBucketResponse> buckets)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EarningsSummaryResponse() when $default != null:
return $default(_that.period,_that.currency,_that.total,_that.tripsCount,_that.pendingWithdrawalsTotal,_that.buckets);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: EarningsPeriod.week)  EarningsPeriod period,  String currency, @JsonKey(fromJson: decimalString)  String total,  int tripsCount, @JsonKey(fromJson: decimalString)  String pendingWithdrawalsTotal,  List<EarningsBucketResponse> buckets)  $default,) {final _that = this;
switch (_that) {
case _EarningsSummaryResponse():
return $default(_that.period,_that.currency,_that.total,_that.tripsCount,_that.pendingWithdrawalsTotal,_that.buckets);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: EarningsPeriod.week)  EarningsPeriod period,  String currency, @JsonKey(fromJson: decimalString)  String total,  int tripsCount, @JsonKey(fromJson: decimalString)  String pendingWithdrawalsTotal,  List<EarningsBucketResponse> buckets)?  $default,) {final _that = this;
switch (_that) {
case _EarningsSummaryResponse() when $default != null:
return $default(_that.period,_that.currency,_that.total,_that.tripsCount,_that.pendingWithdrawalsTotal,_that.buckets);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EarningsSummaryResponse implements EarningsSummaryResponse {
  const _EarningsSummaryResponse({@JsonKey(unknownEnumValue: EarningsPeriod.week) required this.period, required this.currency, @JsonKey(fromJson: decimalString) required this.total, required this.tripsCount, @JsonKey(fromJson: decimalString) required this.pendingWithdrawalsTotal, required  List<EarningsBucketResponse> buckets}): _buckets = buckets;
  factory _EarningsSummaryResponse.fromJson(Map<String, dynamic> json) => _$EarningsSummaryResponseFromJson(json);

@override@JsonKey(unknownEnumValue: EarningsPeriod.week) final  EarningsPeriod period;
@override final  String currency;
@override@JsonKey(fromJson: decimalString) final  String total;
@override final  int tripsCount;
/// Withdrawals requested but not yet paid out.
@override@JsonKey(fromJson: decimalString) final  String pendingWithdrawalsTotal;
 final  List<EarningsBucketResponse> _buckets;
@override List<EarningsBucketResponse> get buckets {
  if (_buckets is EqualUnmodifiableListView) return _buckets;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_buckets);
}


/// Create a copy of EarningsSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EarningsSummaryResponseCopyWith<_EarningsSummaryResponse> get copyWith => __$EarningsSummaryResponseCopyWithImpl<_EarningsSummaryResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EarningsSummaryResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EarningsSummaryResponse&&(identical(other.period, period) || other.period == period)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.total, total) || other.total == total)&&(identical(other.tripsCount, tripsCount) || other.tripsCount == tripsCount)&&(identical(other.pendingWithdrawalsTotal, pendingWithdrawalsTotal) || other.pendingWithdrawalsTotal == pendingWithdrawalsTotal)&&const DeepCollectionEquality().equals(other._buckets, _buckets));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,period,currency,total,tripsCount,pendingWithdrawalsTotal,const DeepCollectionEquality().hash(_buckets));



}

/// @nodoc
abstract mixin class _$EarningsSummaryResponseCopyWith<$Res> implements $EarningsSummaryResponseCopyWith<$Res> {
  factory _$EarningsSummaryResponseCopyWith(_EarningsSummaryResponse value, $Res Function(_EarningsSummaryResponse) _then) = __$EarningsSummaryResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: EarningsPeriod.week) EarningsPeriod period, String currency,@JsonKey(fromJson: decimalString) String total, int tripsCount,@JsonKey(fromJson: decimalString) String pendingWithdrawalsTotal, List<EarningsBucketResponse> buckets
});




}
/// @nodoc
class __$EarningsSummaryResponseCopyWithImpl<$Res>
    implements _$EarningsSummaryResponseCopyWith<$Res> {
  __$EarningsSummaryResponseCopyWithImpl(this._self, this._then);

  final _EarningsSummaryResponse _self;
  final $Res Function(_EarningsSummaryResponse) _then;

/// Create a copy of EarningsSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? period = null,Object? currency = null,Object? total = null,Object? tripsCount = null,Object? pendingWithdrawalsTotal = null,Object? buckets = null,}) {
  return _then(_EarningsSummaryResponse(
period: null == period ? _self.period : period // ignore: cast_nullable_to_non_nullable
as EarningsPeriod,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,tripsCount: null == tripsCount ? _self.tripsCount : tripsCount // ignore: cast_nullable_to_non_nullable
as int,pendingWithdrawalsTotal: null == pendingWithdrawalsTotal ? _self.pendingWithdrawalsTotal : pendingWithdrawalsTotal // ignore: cast_nullable_to_non_nullable
as String,buckets: null == buckets ? _self._buckets : buckets // ignore: cast_nullable_to_non_nullable
as List<EarningsBucketResponse>,
  ));
}


}


/// @nodoc
mixin _$EarningsTripResponse {

 String get tripId; String get routeName; String get originStopName; String get destinationStopName; DateTime get departureAt; int get passengers;@JsonKey(fromJson: decimalString) String get amount;
/// Create a copy of EarningsTripResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$EarningsTripResponseCopyWith<EarningsTripResponse> get copyWith => _$EarningsTripResponseCopyWithImpl<EarningsTripResponse>(this as EarningsTripResponse, _$identity);

  /// Serializes this EarningsTripResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is EarningsTripResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.departureAt, departureAt) || other.departureAt == departureAt)&&(identical(other.passengers, passengers) || other.passengers == passengers)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeName,originStopName,destinationStopName,departureAt,passengers,amount);



}

/// @nodoc
abstract mixin class $EarningsTripResponseCopyWith<$Res>  {
  factory $EarningsTripResponseCopyWith(EarningsTripResponse value, $Res Function(EarningsTripResponse) _then) = _$EarningsTripResponseCopyWithImpl;
@useResult
$Res call({
 String tripId, String routeName, String originStopName, String destinationStopName, DateTime departureAt, int passengers,@JsonKey(fromJson: decimalString) String amount
});




}
/// @nodoc
class _$EarningsTripResponseCopyWithImpl<$Res>
    implements $EarningsTripResponseCopyWith<$Res> {
  _$EarningsTripResponseCopyWithImpl(this._self, this._then);

  final EarningsTripResponse _self;
  final $Res Function(EarningsTripResponse) _then;

/// Create a copy of EarningsTripResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tripId = null,Object? routeName = null,Object? originStopName = null,Object? destinationStopName = null,Object? departureAt = null,Object? passengers = null,Object? amount = null,}) {
  return _then(EarningsTripResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,originStopName: null == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String,destinationStopName: null == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String,departureAt: null == departureAt ? _self.departureAt : departureAt // ignore: cast_nullable_to_non_nullable
as DateTime,passengers: null == passengers ? _self.passengers : passengers // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [EarningsTripResponse].
extension EarningsTripResponsePatterns on EarningsTripResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _EarningsTripResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _EarningsTripResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _EarningsTripResponse value)  $default,){
final _that = this;
switch (_that) {
case _EarningsTripResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _EarningsTripResponse value)?  $default,){
final _that = this;
switch (_that) {
case _EarningsTripResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tripId,  String routeName,  String originStopName,  String destinationStopName,  DateTime departureAt,  int passengers, @JsonKey(fromJson: decimalString)  String amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _EarningsTripResponse() when $default != null:
return $default(_that.tripId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.departureAt,_that.passengers,_that.amount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tripId,  String routeName,  String originStopName,  String destinationStopName,  DateTime departureAt,  int passengers, @JsonKey(fromJson: decimalString)  String amount)  $default,) {final _that = this;
switch (_that) {
case _EarningsTripResponse():
return $default(_that.tripId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.departureAt,_that.passengers,_that.amount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tripId,  String routeName,  String originStopName,  String destinationStopName,  DateTime departureAt,  int passengers, @JsonKey(fromJson: decimalString)  String amount)?  $default,) {final _that = this;
switch (_that) {
case _EarningsTripResponse() when $default != null:
return $default(_that.tripId,_that.routeName,_that.originStopName,_that.destinationStopName,_that.departureAt,_that.passengers,_that.amount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _EarningsTripResponse implements EarningsTripResponse {
  const _EarningsTripResponse({required this.tripId, required this.routeName, required this.originStopName, required this.destinationStopName, required this.departureAt, required this.passengers, @JsonKey(fromJson: decimalString) required this.amount});
  factory _EarningsTripResponse.fromJson(Map<String, dynamic> json) => _$EarningsTripResponseFromJson(json);

@override final  String tripId;
@override final  String routeName;
@override final  String originStopName;
@override final  String destinationStopName;
@override final  DateTime departureAt;
@override final  int passengers;
@override@JsonKey(fromJson: decimalString) final  String amount;

/// Create a copy of EarningsTripResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$EarningsTripResponseCopyWith<_EarningsTripResponse> get copyWith => __$EarningsTripResponseCopyWithImpl<_EarningsTripResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$EarningsTripResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _EarningsTripResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.originStopName, originStopName) || other.originStopName == originStopName)&&(identical(other.destinationStopName, destinationStopName) || other.destinationStopName == destinationStopName)&&(identical(other.departureAt, departureAt) || other.departureAt == departureAt)&&(identical(other.passengers, passengers) || other.passengers == passengers)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeName,originStopName,destinationStopName,departureAt,passengers,amount);



}

/// @nodoc
abstract mixin class _$EarningsTripResponseCopyWith<$Res> implements $EarningsTripResponseCopyWith<$Res> {
  factory _$EarningsTripResponseCopyWith(_EarningsTripResponse value, $Res Function(_EarningsTripResponse) _then) = __$EarningsTripResponseCopyWithImpl;
@override @useResult
$Res call({
 String tripId, String routeName, String originStopName, String destinationStopName, DateTime departureAt, int passengers,@JsonKey(fromJson: decimalString) String amount
});




}
/// @nodoc
class __$EarningsTripResponseCopyWithImpl<$Res>
    implements _$EarningsTripResponseCopyWith<$Res> {
  __$EarningsTripResponseCopyWithImpl(this._self, this._then);

  final _EarningsTripResponse _self;
  final $Res Function(_EarningsTripResponse) _then;

/// Create a copy of EarningsTripResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tripId = null,Object? routeName = null,Object? originStopName = null,Object? destinationStopName = null,Object? departureAt = null,Object? passengers = null,Object? amount = null,}) {
  return _then(_EarningsTripResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,originStopName: null == originStopName ? _self.originStopName : originStopName // ignore: cast_nullable_to_non_nullable
as String,destinationStopName: null == destinationStopName ? _self.destinationStopName : destinationStopName // ignore: cast_nullable_to_non_nullable
as String,departureAt: null == departureAt ? _self.departureAt : departureAt // ignore: cast_nullable_to_non_nullable
as DateTime,passengers: null == passengers ? _self.passengers : passengers // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$DriverRatingSummaryResponse {

 String get driverId;@JsonKey(fromJson: decimalStringOrNull) String? get averageScore; int get ratingCount;/// Per-aspect averages (D-10's rating bars); null until rated.
@JsonKey(fromJson: decimalStringOrNull) String? get safetyAverage;@JsonKey(fromJson: decimalStringOrNull) String? get cleanlinessAverage;@JsonKey(fromJson: decimalStringOrNull) String? get professionalismAverage;@JsonKey(fromJson: decimalStringOrNull) String? get timelinessAverage;
/// Create a copy of DriverRatingSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverRatingSummaryResponseCopyWith<DriverRatingSummaryResponse> get copyWith => _$DriverRatingSummaryResponseCopyWithImpl<DriverRatingSummaryResponse>(this as DriverRatingSummaryResponse, _$identity);

  /// Serializes this DriverRatingSummaryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverRatingSummaryResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.averageScore, averageScore) || other.averageScore == averageScore)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.safetyAverage, safetyAverage) || other.safetyAverage == safetyAverage)&&(identical(other.cleanlinessAverage, cleanlinessAverage) || other.cleanlinessAverage == cleanlinessAverage)&&(identical(other.professionalismAverage, professionalismAverage) || other.professionalismAverage == professionalismAverage)&&(identical(other.timelinessAverage, timelinessAverage) || other.timelinessAverage == timelinessAverage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,averageScore,ratingCount,safetyAverage,cleanlinessAverage,professionalismAverage,timelinessAverage);



}

/// @nodoc
abstract mixin class $DriverRatingSummaryResponseCopyWith<$Res>  {
  factory $DriverRatingSummaryResponseCopyWith(DriverRatingSummaryResponse value, $Res Function(DriverRatingSummaryResponse) _then) = _$DriverRatingSummaryResponseCopyWithImpl;
@useResult
$Res call({
 String driverId,@JsonKey(fromJson: decimalStringOrNull) String? averageScore, int ratingCount,@JsonKey(fromJson: decimalStringOrNull) String? safetyAverage,@JsonKey(fromJson: decimalStringOrNull) String? cleanlinessAverage,@JsonKey(fromJson: decimalStringOrNull) String? professionalismAverage,@JsonKey(fromJson: decimalStringOrNull) String? timelinessAverage
});




}
/// @nodoc
class _$DriverRatingSummaryResponseCopyWithImpl<$Res>
    implements $DriverRatingSummaryResponseCopyWith<$Res> {
  _$DriverRatingSummaryResponseCopyWithImpl(this._self, this._then);

  final DriverRatingSummaryResponse _self;
  final $Res Function(DriverRatingSummaryResponse) _then;

/// Create a copy of DriverRatingSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? driverId = null,Object? averageScore = freezed,Object? ratingCount = null,Object? safetyAverage = freezed,Object? cleanlinessAverage = freezed,Object? professionalismAverage = freezed,Object? timelinessAverage = freezed,}) {
  return _then(DriverRatingSummaryResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,averageScore: freezed == averageScore ? _self.averageScore : averageScore // ignore: cast_nullable_to_non_nullable
as String?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,safetyAverage: freezed == safetyAverage ? _self.safetyAverage : safetyAverage // ignore: cast_nullable_to_non_nullable
as String?,cleanlinessAverage: freezed == cleanlinessAverage ? _self.cleanlinessAverage : cleanlinessAverage // ignore: cast_nullable_to_non_nullable
as String?,professionalismAverage: freezed == professionalismAverage ? _self.professionalismAverage : professionalismAverage // ignore: cast_nullable_to_non_nullable
as String?,timelinessAverage: freezed == timelinessAverage ? _self.timelinessAverage : timelinessAverage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverRatingSummaryResponse].
extension DriverRatingSummaryResponsePatterns on DriverRatingSummaryResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverRatingSummaryResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverRatingSummaryResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverRatingSummaryResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String driverId, @JsonKey(fromJson: decimalStringOrNull)  String? averageScore,  int ratingCount, @JsonKey(fromJson: decimalStringOrNull)  String? safetyAverage, @JsonKey(fromJson: decimalStringOrNull)  String? cleanlinessAverage, @JsonKey(fromJson: decimalStringOrNull)  String? professionalismAverage, @JsonKey(fromJson: decimalStringOrNull)  String? timelinessAverage)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse() when $default != null:
return $default(_that.driverId,_that.averageScore,_that.ratingCount,_that.safetyAverage,_that.cleanlinessAverage,_that.professionalismAverage,_that.timelinessAverage);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String driverId, @JsonKey(fromJson: decimalStringOrNull)  String? averageScore,  int ratingCount, @JsonKey(fromJson: decimalStringOrNull)  String? safetyAverage, @JsonKey(fromJson: decimalStringOrNull)  String? cleanlinessAverage, @JsonKey(fromJson: decimalStringOrNull)  String? professionalismAverage, @JsonKey(fromJson: decimalStringOrNull)  String? timelinessAverage)  $default,) {final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse():
return $default(_that.driverId,_that.averageScore,_that.ratingCount,_that.safetyAverage,_that.cleanlinessAverage,_that.professionalismAverage,_that.timelinessAverage);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String driverId, @JsonKey(fromJson: decimalStringOrNull)  String? averageScore,  int ratingCount, @JsonKey(fromJson: decimalStringOrNull)  String? safetyAverage, @JsonKey(fromJson: decimalStringOrNull)  String? cleanlinessAverage, @JsonKey(fromJson: decimalStringOrNull)  String? professionalismAverage, @JsonKey(fromJson: decimalStringOrNull)  String? timelinessAverage)?  $default,) {final _that = this;
switch (_that) {
case _DriverRatingSummaryResponse() when $default != null:
return $default(_that.driverId,_that.averageScore,_that.ratingCount,_that.safetyAverage,_that.cleanlinessAverage,_that.professionalismAverage,_that.timelinessAverage);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverRatingSummaryResponse implements DriverRatingSummaryResponse {
  const _DriverRatingSummaryResponse({required this.driverId, @JsonKey(fromJson: decimalStringOrNull) this.averageScore, required this.ratingCount, @JsonKey(fromJson: decimalStringOrNull) this.safetyAverage, @JsonKey(fromJson: decimalStringOrNull) this.cleanlinessAverage, @JsonKey(fromJson: decimalStringOrNull) this.professionalismAverage, @JsonKey(fromJson: decimalStringOrNull) this.timelinessAverage});
  factory _DriverRatingSummaryResponse.fromJson(Map<String, dynamic> json) => _$DriverRatingSummaryResponseFromJson(json);

@override final  String driverId;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? averageScore;
@override final  int ratingCount;
/// Per-aspect averages (D-10's rating bars); null until rated.
@override@JsonKey(fromJson: decimalStringOrNull) final  String? safetyAverage;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? cleanlinessAverage;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? professionalismAverage;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? timelinessAverage;

/// Create a copy of DriverRatingSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverRatingSummaryResponseCopyWith<_DriverRatingSummaryResponse> get copyWith => __$DriverRatingSummaryResponseCopyWithImpl<_DriverRatingSummaryResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverRatingSummaryResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverRatingSummaryResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.averageScore, averageScore) || other.averageScore == averageScore)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount)&&(identical(other.safetyAverage, safetyAverage) || other.safetyAverage == safetyAverage)&&(identical(other.cleanlinessAverage, cleanlinessAverage) || other.cleanlinessAverage == cleanlinessAverage)&&(identical(other.professionalismAverage, professionalismAverage) || other.professionalismAverage == professionalismAverage)&&(identical(other.timelinessAverage, timelinessAverage) || other.timelinessAverage == timelinessAverage));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,averageScore,ratingCount,safetyAverage,cleanlinessAverage,professionalismAverage,timelinessAverage);



}

/// @nodoc
abstract mixin class _$DriverRatingSummaryResponseCopyWith<$Res> implements $DriverRatingSummaryResponseCopyWith<$Res> {
  factory _$DriverRatingSummaryResponseCopyWith(_DriverRatingSummaryResponse value, $Res Function(_DriverRatingSummaryResponse) _then) = __$DriverRatingSummaryResponseCopyWithImpl;
@override @useResult
$Res call({
 String driverId,@JsonKey(fromJson: decimalStringOrNull) String? averageScore, int ratingCount,@JsonKey(fromJson: decimalStringOrNull) String? safetyAverage,@JsonKey(fromJson: decimalStringOrNull) String? cleanlinessAverage,@JsonKey(fromJson: decimalStringOrNull) String? professionalismAverage,@JsonKey(fromJson: decimalStringOrNull) String? timelinessAverage
});




}
/// @nodoc
class __$DriverRatingSummaryResponseCopyWithImpl<$Res>
    implements _$DriverRatingSummaryResponseCopyWith<$Res> {
  __$DriverRatingSummaryResponseCopyWithImpl(this._self, this._then);

  final _DriverRatingSummaryResponse _self;
  final $Res Function(_DriverRatingSummaryResponse) _then;

/// Create a copy of DriverRatingSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? driverId = null,Object? averageScore = freezed,Object? ratingCount = null,Object? safetyAverage = freezed,Object? cleanlinessAverage = freezed,Object? professionalismAverage = freezed,Object? timelinessAverage = freezed,}) {
  return _then(_DriverRatingSummaryResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,averageScore: freezed == averageScore ? _self.averageScore : averageScore // ignore: cast_nullable_to_non_nullable
as String?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,safetyAverage: freezed == safetyAverage ? _self.safetyAverage : safetyAverage // ignore: cast_nullable_to_non_nullable
as String?,cleanlinessAverage: freezed == cleanlinessAverage ? _self.cleanlinessAverage : cleanlinessAverage // ignore: cast_nullable_to_non_nullable
as String?,professionalismAverage: freezed == professionalismAverage ? _self.professionalismAverage : professionalismAverage // ignore: cast_nullable_to_non_nullable
as String?,timelinessAverage: freezed == timelinessAverage ? _self.timelinessAverage : timelinessAverage // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$ChannelTotalResponse {

@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel get channel; int get passengers;@JsonKey(fromJson: decimalString) String get amount;
/// Create a copy of ChannelTotalResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ChannelTotalResponseCopyWith<ChannelTotalResponse> get copyWith => _$ChannelTotalResponseCopyWithImpl<ChannelTotalResponse>(this as ChannelTotalResponse, _$identity);

  /// Serializes this ChannelTotalResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ChannelTotalResponse&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.passengers, passengers) || other.passengers == passengers)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,passengers,amount);



}

/// @nodoc
abstract mixin class $ChannelTotalResponseCopyWith<$Res>  {
  factory $ChannelTotalResponseCopyWith(ChannelTotalResponse value, $Res Function(ChannelTotalResponse) _then) = _$ChannelTotalResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, int passengers,@JsonKey(fromJson: decimalString) String amount
});




}
/// @nodoc
class _$ChannelTotalResponseCopyWithImpl<$Res>
    implements $ChannelTotalResponseCopyWith<$Res> {
  _$ChannelTotalResponseCopyWithImpl(this._self, this._then);

  final ChannelTotalResponse _self;
  final $Res Function(ChannelTotalResponse) _then;

/// Create a copy of ChannelTotalResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? channel = null,Object? passengers = null,Object? amount = null,}) {
  return _then(ChannelTotalResponse(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,passengers: null == passengers ? _self.passengers : passengers // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ChannelTotalResponse].
extension ChannelTotalResponsePatterns on ChannelTotalResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ChannelTotalResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ChannelTotalResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ChannelTotalResponse value)  $default,){
final _that = this;
switch (_that) {
case _ChannelTotalResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ChannelTotalResponse value)?  $default,){
final _that = this;
switch (_that) {
case _ChannelTotalResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  int passengers, @JsonKey(fromJson: decimalString)  String amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ChannelTotalResponse() when $default != null:
return $default(_that.channel,_that.passengers,_that.amount);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  int passengers, @JsonKey(fromJson: decimalString)  String amount)  $default,) {final _that = this;
switch (_that) {
case _ChannelTotalResponse():
return $default(_that.channel,_that.passengers,_that.amount);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  int passengers, @JsonKey(fromJson: decimalString)  String amount)?  $default,) {final _that = this;
switch (_that) {
case _ChannelTotalResponse() when $default != null:
return $default(_that.channel,_that.passengers,_that.amount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ChannelTotalResponse implements ChannelTotalResponse {
  const _ChannelTotalResponse({@JsonKey(unknownEnumValue: PaymentChannel.card) required this.channel, required this.passengers, @JsonKey(fromJson: decimalString) required this.amount});
  factory _ChannelTotalResponse.fromJson(Map<String, dynamic> json) => _$ChannelTotalResponseFromJson(json);

@override@JsonKey(unknownEnumValue: PaymentChannel.card) final  PaymentChannel channel;
@override final  int passengers;
@override@JsonKey(fromJson: decimalString) final  String amount;

/// Create a copy of ChannelTotalResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ChannelTotalResponseCopyWith<_ChannelTotalResponse> get copyWith => __$ChannelTotalResponseCopyWithImpl<_ChannelTotalResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ChannelTotalResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ChannelTotalResponse&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.passengers, passengers) || other.passengers == passengers)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,passengers,amount);



}

/// @nodoc
abstract mixin class _$ChannelTotalResponseCopyWith<$Res> implements $ChannelTotalResponseCopyWith<$Res> {
  factory _$ChannelTotalResponseCopyWith(_ChannelTotalResponse value, $Res Function(_ChannelTotalResponse) _then) = __$ChannelTotalResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, int passengers,@JsonKey(fromJson: decimalString) String amount
});




}
/// @nodoc
class __$ChannelTotalResponseCopyWithImpl<$Res>
    implements _$ChannelTotalResponseCopyWith<$Res> {
  __$ChannelTotalResponseCopyWithImpl(this._self, this._then);

  final _ChannelTotalResponse _self;
  final $Res Function(_ChannelTotalResponse) _then;

/// Create a copy of ChannelTotalResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? channel = null,Object? passengers = null,Object? amount = null,}) {
  return _then(_ChannelTotalResponse(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,passengers: null == passengers ? _self.passengers : passengers // ignore: cast_nullable_to_non_nullable
as int,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$SeatReceiptResponse {

 String get bookingReference; String get passengerName; String get seatLabel;@JsonKey(fromJson: decimalString) String get amount;@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel get channel; DateTime? get paidAt;
/// Create a copy of SeatReceiptResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatReceiptResponseCopyWith<SeatReceiptResponse> get copyWith => _$SeatReceiptResponseCopyWithImpl<SeatReceiptResponse>(this as SeatReceiptResponse, _$identity);

  /// Serializes this SeatReceiptResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatReceiptResponse&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.passengerName, passengerName) || other.passengerName == passengerName)&&(identical(other.seatLabel, seatLabel) || other.seatLabel == seatLabel)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingReference,passengerName,seatLabel,amount,channel,paidAt);



}

/// @nodoc
abstract mixin class $SeatReceiptResponseCopyWith<$Res>  {
  factory $SeatReceiptResponseCopyWith(SeatReceiptResponse value, $Res Function(SeatReceiptResponse) _then) = _$SeatReceiptResponseCopyWithImpl;
@useResult
$Res call({
 String bookingReference, String passengerName, String seatLabel,@JsonKey(fromJson: decimalString) String amount,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, DateTime? paidAt
});




}
/// @nodoc
class _$SeatReceiptResponseCopyWithImpl<$Res>
    implements $SeatReceiptResponseCopyWith<$Res> {
  _$SeatReceiptResponseCopyWithImpl(this._self, this._then);

  final SeatReceiptResponse _self;
  final $Res Function(SeatReceiptResponse) _then;

/// Create a copy of SeatReceiptResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? bookingReference = null,Object? passengerName = null,Object? seatLabel = null,Object? amount = null,Object? channel = null,Object? paidAt = freezed,}) {
  return _then(SeatReceiptResponse(
bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,passengerName: null == passengerName ? _self.passengerName : passengerName // ignore: cast_nullable_to_non_nullable
as String,seatLabel: null == seatLabel ? _self.seatLabel : seatLabel // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatReceiptResponse].
extension SeatReceiptResponsePatterns on SeatReceiptResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatReceiptResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatReceiptResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatReceiptResponse value)  $default,){
final _that = this;
switch (_that) {
case _SeatReceiptResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatReceiptResponse value)?  $default,){
final _that = this;
switch (_that) {
case _SeatReceiptResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String bookingReference,  String passengerName,  String seatLabel, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  DateTime? paidAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatReceiptResponse() when $default != null:
return $default(_that.bookingReference,_that.passengerName,_that.seatLabel,_that.amount,_that.channel,_that.paidAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String bookingReference,  String passengerName,  String seatLabel, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  DateTime? paidAt)  $default,) {final _that = this;
switch (_that) {
case _SeatReceiptResponse():
return $default(_that.bookingReference,_that.passengerName,_that.seatLabel,_that.amount,_that.channel,_that.paidAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String bookingReference,  String passengerName,  String seatLabel, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  DateTime? paidAt)?  $default,) {final _that = this;
switch (_that) {
case _SeatReceiptResponse() when $default != null:
return $default(_that.bookingReference,_that.passengerName,_that.seatLabel,_that.amount,_that.channel,_that.paidAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeatReceiptResponse implements SeatReceiptResponse {
  const _SeatReceiptResponse({required this.bookingReference, required this.passengerName, required this.seatLabel, @JsonKey(fromJson: decimalString) required this.amount, @JsonKey(unknownEnumValue: PaymentChannel.card) required this.channel, this.paidAt});
  factory _SeatReceiptResponse.fromJson(Map<String, dynamic> json) => _$SeatReceiptResponseFromJson(json);

@override final  String bookingReference;
@override final  String passengerName;
@override final  String seatLabel;
@override@JsonKey(fromJson: decimalString) final  String amount;
@override@JsonKey(unknownEnumValue: PaymentChannel.card) final  PaymentChannel channel;
@override final  DateTime? paidAt;

/// Create a copy of SeatReceiptResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatReceiptResponseCopyWith<_SeatReceiptResponse> get copyWith => __$SeatReceiptResponseCopyWithImpl<_SeatReceiptResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeatReceiptResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatReceiptResponse&&(identical(other.bookingReference, bookingReference) || other.bookingReference == bookingReference)&&(identical(other.passengerName, passengerName) || other.passengerName == passengerName)&&(identical(other.seatLabel, seatLabel) || other.seatLabel == seatLabel)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,bookingReference,passengerName,seatLabel,amount,channel,paidAt);



}

/// @nodoc
abstract mixin class _$SeatReceiptResponseCopyWith<$Res> implements $SeatReceiptResponseCopyWith<$Res> {
  factory _$SeatReceiptResponseCopyWith(_SeatReceiptResponse value, $Res Function(_SeatReceiptResponse) _then) = __$SeatReceiptResponseCopyWithImpl;
@override @useResult
$Res call({
 String bookingReference, String passengerName, String seatLabel,@JsonKey(fromJson: decimalString) String amount,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, DateTime? paidAt
});




}
/// @nodoc
class __$SeatReceiptResponseCopyWithImpl<$Res>
    implements _$SeatReceiptResponseCopyWith<$Res> {
  __$SeatReceiptResponseCopyWithImpl(this._self, this._then);

  final _SeatReceiptResponse _self;
  final $Res Function(_SeatReceiptResponse) _then;

/// Create a copy of SeatReceiptResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? bookingReference = null,Object? passengerName = null,Object? seatLabel = null,Object? amount = null,Object? channel = null,Object? paidAt = freezed,}) {
  return _then(_SeatReceiptResponse(
bookingReference: null == bookingReference ? _self.bookingReference : bookingReference // ignore: cast_nullable_to_non_nullable
as String,passengerName: null == passengerName ? _self.passengerName : passengerName // ignore: cast_nullable_to_non_nullable
as String,seatLabel: null == seatLabel ? _self.seatLabel : seatLabel // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,paidAt: freezed == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$TripPaymentsResponse {

 String get tripId; String get currency;/// The listed fare for the whole route; riders on part of it pay less.
@JsonKey(fromJson: decimalString) String get farePerSeat;/// Fares paid for this trip, fees excluded.
@JsonKey(fromJson: decimalString) String get totalCollected; List<ChannelTotalResponse> get byChannel; List<SeatReceiptResponse> get receipts;
/// Create a copy of TripPaymentsResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TripPaymentsResponseCopyWith<TripPaymentsResponse> get copyWith => _$TripPaymentsResponseCopyWithImpl<TripPaymentsResponse>(this as TripPaymentsResponse, _$identity);

  /// Serializes this TripPaymentsResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TripPaymentsResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.farePerSeat, farePerSeat) || other.farePerSeat == farePerSeat)&&(identical(other.totalCollected, totalCollected) || other.totalCollected == totalCollected)&&const DeepCollectionEquality().equals(other.byChannel, byChannel)&&const DeepCollectionEquality().equals(other.receipts, receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,currency,farePerSeat,totalCollected,const DeepCollectionEquality().hash(byChannel),const DeepCollectionEquality().hash(receipts));



}

/// @nodoc
abstract mixin class $TripPaymentsResponseCopyWith<$Res>  {
  factory $TripPaymentsResponseCopyWith(TripPaymentsResponse value, $Res Function(TripPaymentsResponse) _then) = _$TripPaymentsResponseCopyWithImpl;
@useResult
$Res call({
 String tripId, String currency,@JsonKey(fromJson: decimalString) String farePerSeat,@JsonKey(fromJson: decimalString) String totalCollected, List<ChannelTotalResponse> byChannel, List<SeatReceiptResponse> receipts
});




}
/// @nodoc
class _$TripPaymentsResponseCopyWithImpl<$Res>
    implements $TripPaymentsResponseCopyWith<$Res> {
  _$TripPaymentsResponseCopyWithImpl(this._self, this._then);

  final TripPaymentsResponse _self;
  final $Res Function(TripPaymentsResponse) _then;

/// Create a copy of TripPaymentsResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tripId = null,Object? currency = null,Object? farePerSeat = null,Object? totalCollected = null,Object? byChannel = null,Object? receipts = null,}) {
  return _then(TripPaymentsResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,farePerSeat: null == farePerSeat ? _self.farePerSeat : farePerSeat // ignore: cast_nullable_to_non_nullable
as String,totalCollected: null == totalCollected ? _self.totalCollected : totalCollected // ignore: cast_nullable_to_non_nullable
as String,byChannel: null == byChannel ? _self.byChannel : byChannel // ignore: cast_nullable_to_non_nullable
as List<ChannelTotalResponse>,receipts: null == receipts ? _self.receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<SeatReceiptResponse>,
  ));
}

}


/// Adds pattern-matching-related methods to [TripPaymentsResponse].
extension TripPaymentsResponsePatterns on TripPaymentsResponse {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TripPaymentsResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TripPaymentsResponse() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TripPaymentsResponse value)  $default,){
final _that = this;
switch (_that) {
case _TripPaymentsResponse():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TripPaymentsResponse value)?  $default,){
final _that = this;
switch (_that) {
case _TripPaymentsResponse() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tripId,  String currency, @JsonKey(fromJson: decimalString)  String farePerSeat, @JsonKey(fromJson: decimalString)  String totalCollected,  List<ChannelTotalResponse> byChannel,  List<SeatReceiptResponse> receipts)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TripPaymentsResponse() when $default != null:
return $default(_that.tripId,_that.currency,_that.farePerSeat,_that.totalCollected,_that.byChannel,_that.receipts);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tripId,  String currency, @JsonKey(fromJson: decimalString)  String farePerSeat, @JsonKey(fromJson: decimalString)  String totalCollected,  List<ChannelTotalResponse> byChannel,  List<SeatReceiptResponse> receipts)  $default,) {final _that = this;
switch (_that) {
case _TripPaymentsResponse():
return $default(_that.tripId,_that.currency,_that.farePerSeat,_that.totalCollected,_that.byChannel,_that.receipts);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tripId,  String currency, @JsonKey(fromJson: decimalString)  String farePerSeat, @JsonKey(fromJson: decimalString)  String totalCollected,  List<ChannelTotalResponse> byChannel,  List<SeatReceiptResponse> receipts)?  $default,) {final _that = this;
switch (_that) {
case _TripPaymentsResponse() when $default != null:
return $default(_that.tripId,_that.currency,_that.farePerSeat,_that.totalCollected,_that.byChannel,_that.receipts);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _TripPaymentsResponse implements TripPaymentsResponse {
  const _TripPaymentsResponse({required this.tripId, required this.currency, @JsonKey(fromJson: decimalString) required this.farePerSeat, @JsonKey(fromJson: decimalString) required this.totalCollected, required  List<ChannelTotalResponse> byChannel, required  List<SeatReceiptResponse> receipts}): _byChannel = byChannel,_receipts = receipts;
  factory _TripPaymentsResponse.fromJson(Map<String, dynamic> json) => _$TripPaymentsResponseFromJson(json);

@override final  String tripId;
@override final  String currency;
/// The listed fare for the whole route; riders on part of it pay less.
@override@JsonKey(fromJson: decimalString) final  String farePerSeat;
/// Fares paid for this trip, fees excluded.
@override@JsonKey(fromJson: decimalString) final  String totalCollected;
 final  List<ChannelTotalResponse> _byChannel;
@override List<ChannelTotalResponse> get byChannel {
  if (_byChannel is EqualUnmodifiableListView) return _byChannel;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_byChannel);
}

 final  List<SeatReceiptResponse> _receipts;
@override List<SeatReceiptResponse> get receipts {
  if (_receipts is EqualUnmodifiableListView) return _receipts;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_receipts);
}


/// Create a copy of TripPaymentsResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TripPaymentsResponseCopyWith<_TripPaymentsResponse> get copyWith => __$TripPaymentsResponseCopyWithImpl<_TripPaymentsResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$TripPaymentsResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TripPaymentsResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.farePerSeat, farePerSeat) || other.farePerSeat == farePerSeat)&&(identical(other.totalCollected, totalCollected) || other.totalCollected == totalCollected)&&const DeepCollectionEquality().equals(other._byChannel, _byChannel)&&const DeepCollectionEquality().equals(other._receipts, _receipts));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,currency,farePerSeat,totalCollected,const DeepCollectionEquality().hash(_byChannel),const DeepCollectionEquality().hash(_receipts));



}

/// @nodoc
abstract mixin class _$TripPaymentsResponseCopyWith<$Res> implements $TripPaymentsResponseCopyWith<$Res> {
  factory _$TripPaymentsResponseCopyWith(_TripPaymentsResponse value, $Res Function(_TripPaymentsResponse) _then) = __$TripPaymentsResponseCopyWithImpl;
@override @useResult
$Res call({
 String tripId, String currency,@JsonKey(fromJson: decimalString) String farePerSeat,@JsonKey(fromJson: decimalString) String totalCollected, List<ChannelTotalResponse> byChannel, List<SeatReceiptResponse> receipts
});




}
/// @nodoc
class __$TripPaymentsResponseCopyWithImpl<$Res>
    implements _$TripPaymentsResponseCopyWith<$Res> {
  __$TripPaymentsResponseCopyWithImpl(this._self, this._then);

  final _TripPaymentsResponse _self;
  final $Res Function(_TripPaymentsResponse) _then;

/// Create a copy of TripPaymentsResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tripId = null,Object? currency = null,Object? farePerSeat = null,Object? totalCollected = null,Object? byChannel = null,Object? receipts = null,}) {
  return _then(_TripPaymentsResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,farePerSeat: null == farePerSeat ? _self.farePerSeat : farePerSeat // ignore: cast_nullable_to_non_nullable
as String,totalCollected: null == totalCollected ? _self.totalCollected : totalCollected // ignore: cast_nullable_to_non_nullable
as String,byChannel: null == byChannel ? _self._byChannel : byChannel // ignore: cast_nullable_to_non_nullable
as List<ChannelTotalResponse>,receipts: null == receipts ? _self._receipts : receipts // ignore: cast_nullable_to_non_nullable
as List<SeatReceiptResponse>,
  ));
}


}

// dart format on
