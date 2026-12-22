// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'driver_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$DriverResponse {

 String get id; String get userId;/// The account's name and phone (PII: never log).
 String? get fullName; String? get phoneNumber; String get licenseNumber; DateTime get licenseExpiry; String? get licenseClass; int? get yearsOfExperience; ApprovalStatus get status;/// The Online/Offline switch (`PUT /drivers/me/availability`).
 bool get isOnline; DateTime get createdAt;
/// Create a copy of DriverResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverResponseCopyWith<DriverResponse> get copyWith => _$DriverResponseCopyWithImpl<DriverResponse>(this as DriverResponse, _$identity);

  /// Serializes this DriverResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.licenseNumber, licenseNumber) || other.licenseNumber == licenseNumber)&&(identical(other.licenseExpiry, licenseExpiry) || other.licenseExpiry == licenseExpiry)&&(identical(other.licenseClass, licenseClass) || other.licenseClass == licenseClass)&&(identical(other.yearsOfExperience, yearsOfExperience) || other.yearsOfExperience == yearsOfExperience)&&(identical(other.status, status) || other.status == status)&&(identical(other.isOnline, isOnline) || other.isOnline == isOnline)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,fullName,phoneNumber,licenseNumber,licenseExpiry,licenseClass,yearsOfExperience,status,isOnline,createdAt);



}

/// @nodoc
abstract mixin class $DriverResponseCopyWith<$Res>  {
  factory $DriverResponseCopyWith(DriverResponse value, $Res Function(DriverResponse) _then) = _$DriverResponseCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String? fullName, String? phoneNumber, String licenseNumber, DateTime licenseExpiry, String? licenseClass, int? yearsOfExperience, ApprovalStatus status, bool isOnline, DateTime createdAt
});




}
/// @nodoc
class _$DriverResponseCopyWithImpl<$Res>
    implements $DriverResponseCopyWith<$Res> {
  _$DriverResponseCopyWithImpl(this._self, this._then);

  final DriverResponse _self;
  final $Res Function(DriverResponse) _then;

/// Create a copy of DriverResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? fullName = freezed,Object? phoneNumber = freezed,Object? licenseNumber = null,Object? licenseExpiry = null,Object? licenseClass = freezed,Object? yearsOfExperience = freezed,Object? status = null,Object? isOnline = null,Object? createdAt = null,}) {
  return _then(DriverResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,licenseNumber: null == licenseNumber ? _self.licenseNumber : licenseNumber // ignore: cast_nullable_to_non_nullable
as String,licenseExpiry: null == licenseExpiry ? _self.licenseExpiry : licenseExpiry // ignore: cast_nullable_to_non_nullable
as DateTime,licenseClass: freezed == licenseClass ? _self.licenseClass : licenseClass // ignore: cast_nullable_to_non_nullable
as String?,yearsOfExperience: freezed == yearsOfExperience ? _self.yearsOfExperience : yearsOfExperience // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,isOnline: null == isOnline ? _self.isOnline : isOnline // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverResponse].
extension DriverResponsePatterns on DriverResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String? fullName,  String? phoneNumber,  String licenseNumber,  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience,  ApprovalStatus status,  bool isOnline,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverResponse() when $default != null:
return $default(_that.id,_that.userId,_that.fullName,_that.phoneNumber,_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience,_that.status,_that.isOnline,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String? fullName,  String? phoneNumber,  String licenseNumber,  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience,  ApprovalStatus status,  bool isOnline,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _DriverResponse():
return $default(_that.id,_that.userId,_that.fullName,_that.phoneNumber,_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience,_that.status,_that.isOnline,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String? fullName,  String? phoneNumber,  String licenseNumber,  DateTime licenseExpiry,  String? licenseClass,  int? yearsOfExperience,  ApprovalStatus status,  bool isOnline,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _DriverResponse() when $default != null:
return $default(_that.id,_that.userId,_that.fullName,_that.phoneNumber,_that.licenseNumber,_that.licenseExpiry,_that.licenseClass,_that.yearsOfExperience,_that.status,_that.isOnline,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverResponse implements DriverResponse {
  const _DriverResponse({required this.id, required this.userId, this.fullName, this.phoneNumber, required this.licenseNumber, required this.licenseExpiry, this.licenseClass, this.yearsOfExperience, required this.status, this.isOnline = false, required this.createdAt});
  factory _DriverResponse.fromJson(Map<String, dynamic> json) => _$DriverResponseFromJson(json);

@override final  String id;
@override final  String userId;
/// The account's name and phone (PII: never log).
@override final  String? fullName;
@override final  String? phoneNumber;
@override final  String licenseNumber;
@override final  DateTime licenseExpiry;
@override final  String? licenseClass;
@override final  int? yearsOfExperience;
@override final  ApprovalStatus status;
/// The Online/Offline switch (`PUT /drivers/me/availability`).
@override@JsonKey() final  bool isOnline;
@override final  DateTime createdAt;

/// Create a copy of DriverResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverResponseCopyWith<_DriverResponse> get copyWith => __$DriverResponseCopyWithImpl<_DriverResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.licenseNumber, licenseNumber) || other.licenseNumber == licenseNumber)&&(identical(other.licenseExpiry, licenseExpiry) || other.licenseExpiry == licenseExpiry)&&(identical(other.licenseClass, licenseClass) || other.licenseClass == licenseClass)&&(identical(other.yearsOfExperience, yearsOfExperience) || other.yearsOfExperience == yearsOfExperience)&&(identical(other.status, status) || other.status == status)&&(identical(other.isOnline, isOnline) || other.isOnline == isOnline)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,fullName,phoneNumber,licenseNumber,licenseExpiry,licenseClass,yearsOfExperience,status,isOnline,createdAt);



}

/// @nodoc
abstract mixin class _$DriverResponseCopyWith<$Res> implements $DriverResponseCopyWith<$Res> {
  factory _$DriverResponseCopyWith(_DriverResponse value, $Res Function(_DriverResponse) _then) = __$DriverResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String? fullName, String? phoneNumber, String licenseNumber, DateTime licenseExpiry, String? licenseClass, int? yearsOfExperience, ApprovalStatus status, bool isOnline, DateTime createdAt
});




}
/// @nodoc
class __$DriverResponseCopyWithImpl<$Res>
    implements _$DriverResponseCopyWith<$Res> {
  __$DriverResponseCopyWithImpl(this._self, this._then);

  final _DriverResponse _self;
  final $Res Function(_DriverResponse) _then;

/// Create a copy of DriverResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? fullName = freezed,Object? phoneNumber = freezed,Object? licenseNumber = null,Object? licenseExpiry = null,Object? licenseClass = freezed,Object? yearsOfExperience = freezed,Object? status = null,Object? isOnline = null,Object? createdAt = null,}) {
  return _then(_DriverResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: freezed == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String?,licenseNumber: null == licenseNumber ? _self.licenseNumber : licenseNumber // ignore: cast_nullable_to_non_nullable
as String,licenseExpiry: null == licenseExpiry ? _self.licenseExpiry : licenseExpiry // ignore: cast_nullable_to_non_nullable
as DateTime,licenseClass: freezed == licenseClass ? _self.licenseClass : licenseClass // ignore: cast_nullable_to_non_nullable
as String?,yearsOfExperience: freezed == yearsOfExperience ? _self.yearsOfExperience : yearsOfExperience // ignore: cast_nullable_to_non_nullable
as int?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,isOnline: null == isOnline ? _self.isOnline : isOnline // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$InsuranceStandingResponse {

@JsonKey(unknownEnumValue: InsuranceStatus.unknown) InsuranceStatus get status; DateTime? get expiryDate;/// Renew by this day to avoid being blocked. Only when expired.
 DateTime? get renewBy;
/// Create a copy of InsuranceStandingResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InsuranceStandingResponseCopyWith<InsuranceStandingResponse> get copyWith => _$InsuranceStandingResponseCopyWithImpl<InsuranceStandingResponse>(this as InsuranceStandingResponse, _$identity);

  /// Serializes this InsuranceStandingResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InsuranceStandingResponse&&(identical(other.status, status) || other.status == status)&&(identical(other.expiryDate, expiryDate) || other.expiryDate == expiryDate)&&(identical(other.renewBy, renewBy) || other.renewBy == renewBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,expiryDate,renewBy);



}

/// @nodoc
abstract mixin class $InsuranceStandingResponseCopyWith<$Res>  {
  factory $InsuranceStandingResponseCopyWith(InsuranceStandingResponse value, $Res Function(InsuranceStandingResponse) _then) = _$InsuranceStandingResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(unknownEnumValue: InsuranceStatus.unknown) InsuranceStatus status, DateTime? expiryDate, DateTime? renewBy
});




}
/// @nodoc
class _$InsuranceStandingResponseCopyWithImpl<$Res>
    implements $InsuranceStandingResponseCopyWith<$Res> {
  _$InsuranceStandingResponseCopyWithImpl(this._self, this._then);

  final InsuranceStandingResponse _self;
  final $Res Function(InsuranceStandingResponse) _then;

/// Create a copy of InsuranceStandingResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? expiryDate = freezed,Object? renewBy = freezed,}) {
  return _then(InsuranceStandingResponse(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InsuranceStatus,expiryDate: freezed == expiryDate ? _self.expiryDate : expiryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,renewBy: freezed == renewBy ? _self.renewBy : renewBy // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [InsuranceStandingResponse].
extension InsuranceStandingResponsePatterns on InsuranceStandingResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InsuranceStandingResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InsuranceStandingResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InsuranceStandingResponse value)  $default,){
final _that = this;
switch (_that) {
case _InsuranceStandingResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InsuranceStandingResponse value)?  $default,){
final _that = this;
switch (_that) {
case _InsuranceStandingResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: InsuranceStatus.unknown)  InsuranceStatus status,  DateTime? expiryDate,  DateTime? renewBy)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InsuranceStandingResponse() when $default != null:
return $default(_that.status,_that.expiryDate,_that.renewBy);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(unknownEnumValue: InsuranceStatus.unknown)  InsuranceStatus status,  DateTime? expiryDate,  DateTime? renewBy)  $default,) {final _that = this;
switch (_that) {
case _InsuranceStandingResponse():
return $default(_that.status,_that.expiryDate,_that.renewBy);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(unknownEnumValue: InsuranceStatus.unknown)  InsuranceStatus status,  DateTime? expiryDate,  DateTime? renewBy)?  $default,) {final _that = this;
switch (_that) {
case _InsuranceStandingResponse() when $default != null:
return $default(_that.status,_that.expiryDate,_that.renewBy);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _InsuranceStandingResponse implements InsuranceStandingResponse {
  const _InsuranceStandingResponse({@JsonKey(unknownEnumValue: InsuranceStatus.unknown) required this.status, this.expiryDate, this.renewBy});
  factory _InsuranceStandingResponse.fromJson(Map<String, dynamic> json) => _$InsuranceStandingResponseFromJson(json);

@override@JsonKey(unknownEnumValue: InsuranceStatus.unknown) final  InsuranceStatus status;
@override final  DateTime? expiryDate;
/// Renew by this day to avoid being blocked. Only when expired.
@override final  DateTime? renewBy;

/// Create a copy of InsuranceStandingResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InsuranceStandingResponseCopyWith<_InsuranceStandingResponse> get copyWith => __$InsuranceStandingResponseCopyWithImpl<_InsuranceStandingResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$InsuranceStandingResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InsuranceStandingResponse&&(identical(other.status, status) || other.status == status)&&(identical(other.expiryDate, expiryDate) || other.expiryDate == expiryDate)&&(identical(other.renewBy, renewBy) || other.renewBy == renewBy));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,expiryDate,renewBy);



}

/// @nodoc
abstract mixin class _$InsuranceStandingResponseCopyWith<$Res> implements $InsuranceStandingResponseCopyWith<$Res> {
  factory _$InsuranceStandingResponseCopyWith(_InsuranceStandingResponse value, $Res Function(_InsuranceStandingResponse) _then) = __$InsuranceStandingResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(unknownEnumValue: InsuranceStatus.unknown) InsuranceStatus status, DateTime? expiryDate, DateTime? renewBy
});




}
/// @nodoc
class __$InsuranceStandingResponseCopyWithImpl<$Res>
    implements _$InsuranceStandingResponseCopyWith<$Res> {
  __$InsuranceStandingResponseCopyWithImpl(this._self, this._then);

  final _InsuranceStandingResponse _self;
  final $Res Function(_InsuranceStandingResponse) _then;

/// Create a copy of InsuranceStandingResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? expiryDate = freezed,Object? renewBy = freezed,}) {
  return _then(_InsuranceStandingResponse(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as InsuranceStatus,expiryDate: freezed == expiryDate ? _self.expiryDate : expiryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,renewBy: freezed == renewBy ? _self.renewBy : renewBy // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}


/// @nodoc
mixin _$AssignedVehicleResponse {

 String get id; String get registrationNumber;@JsonKey(unknownEnumValue: VehicleType.other) VehicleType get vehicleType; String? get makeModel; int get capacity; ApprovalStatus get status;
/// Create a copy of AssignedVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AssignedVehicleResponseCopyWith<AssignedVehicleResponse> get copyWith => _$AssignedVehicleResponseCopyWithImpl<AssignedVehicleResponse>(this as AssignedVehicleResponse, _$identity);

  /// Serializes this AssignedVehicleResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AssignedVehicleResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.makeModel, makeModel) || other.makeModel == makeModel)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,registrationNumber,vehicleType,makeModel,capacity,status);



}

/// @nodoc
abstract mixin class $AssignedVehicleResponseCopyWith<$Res>  {
  factory $AssignedVehicleResponseCopyWith(AssignedVehicleResponse value, $Res Function(AssignedVehicleResponse) _then) = _$AssignedVehicleResponseCopyWithImpl;
@useResult
$Res call({
 String id, String registrationNumber,@JsonKey(unknownEnumValue: VehicleType.other) VehicleType vehicleType, String? makeModel, int capacity, ApprovalStatus status
});




}
/// @nodoc
class _$AssignedVehicleResponseCopyWithImpl<$Res>
    implements $AssignedVehicleResponseCopyWith<$Res> {
  _$AssignedVehicleResponseCopyWithImpl(this._self, this._then);

  final AssignedVehicleResponse _self;
  final $Res Function(AssignedVehicleResponse) _then;

/// Create a copy of AssignedVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? registrationNumber = null,Object? vehicleType = null,Object? makeModel = freezed,Object? capacity = null,Object? status = null,}) {
  return _then(AssignedVehicleResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,makeModel: freezed == makeModel ? _self.makeModel : makeModel // ignore: cast_nullable_to_non_nullable
as String?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [AssignedVehicleResponse].
extension AssignedVehicleResponsePatterns on AssignedVehicleResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AssignedVehicleResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AssignedVehicleResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AssignedVehicleResponse value)  $default,){
final _that = this;
switch (_that) {
case _AssignedVehicleResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AssignedVehicleResponse value)?  $default,){
final _that = this;
switch (_that) {
case _AssignedVehicleResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String registrationNumber, @JsonKey(unknownEnumValue: VehicleType.other)  VehicleType vehicleType,  String? makeModel,  int capacity,  ApprovalStatus status)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AssignedVehicleResponse() when $default != null:
return $default(_that.id,_that.registrationNumber,_that.vehicleType,_that.makeModel,_that.capacity,_that.status);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String registrationNumber, @JsonKey(unknownEnumValue: VehicleType.other)  VehicleType vehicleType,  String? makeModel,  int capacity,  ApprovalStatus status)  $default,) {final _that = this;
switch (_that) {
case _AssignedVehicleResponse():
return $default(_that.id,_that.registrationNumber,_that.vehicleType,_that.makeModel,_that.capacity,_that.status);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String registrationNumber, @JsonKey(unknownEnumValue: VehicleType.other)  VehicleType vehicleType,  String? makeModel,  int capacity,  ApprovalStatus status)?  $default,) {final _that = this;
switch (_that) {
case _AssignedVehicleResponse() when $default != null:
return $default(_that.id,_that.registrationNumber,_that.vehicleType,_that.makeModel,_that.capacity,_that.status);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AssignedVehicleResponse implements AssignedVehicleResponse {
  const _AssignedVehicleResponse({required this.id, required this.registrationNumber, @JsonKey(unknownEnumValue: VehicleType.other) required this.vehicleType, this.makeModel, required this.capacity, required this.status});
  factory _AssignedVehicleResponse.fromJson(Map<String, dynamic> json) => _$AssignedVehicleResponseFromJson(json);

@override final  String id;
@override final  String registrationNumber;
@override@JsonKey(unknownEnumValue: VehicleType.other) final  VehicleType vehicleType;
@override final  String? makeModel;
@override final  int capacity;
@override final  ApprovalStatus status;

/// Create a copy of AssignedVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AssignedVehicleResponseCopyWith<_AssignedVehicleResponse> get copyWith => __$AssignedVehicleResponseCopyWithImpl<_AssignedVehicleResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AssignedVehicleResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AssignedVehicleResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.makeModel, makeModel) || other.makeModel == makeModel)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.status, status) || other.status == status));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,registrationNumber,vehicleType,makeModel,capacity,status);



}

/// @nodoc
abstract mixin class _$AssignedVehicleResponseCopyWith<$Res> implements $AssignedVehicleResponseCopyWith<$Res> {
  factory _$AssignedVehicleResponseCopyWith(_AssignedVehicleResponse value, $Res Function(_AssignedVehicleResponse) _then) = __$AssignedVehicleResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String registrationNumber,@JsonKey(unknownEnumValue: VehicleType.other) VehicleType vehicleType, String? makeModel, int capacity, ApprovalStatus status
});




}
/// @nodoc
class __$AssignedVehicleResponseCopyWithImpl<$Res>
    implements _$AssignedVehicleResponseCopyWith<$Res> {
  __$AssignedVehicleResponseCopyWithImpl(this._self, this._then);

  final _AssignedVehicleResponse _self;
  final $Res Function(_AssignedVehicleResponse) _then;

/// Create a copy of AssignedVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? registrationNumber = null,Object? vehicleType = null,Object? makeModel = freezed,Object? capacity = null,Object? status = null,}) {
  return _then(_AssignedVehicleResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,makeModel: freezed == makeModel ? _self.makeModel : makeModel // ignore: cast_nullable_to_non_nullable
as String?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,
  ));
}


}


/// @nodoc
mixin _$DriverAssignmentResponse {

 String get id; String get driverId; String get vehicleId; String get fleetId; bool get isActive; DateTime get assignedAt; AssignedVehicleResponse? get vehicle;
/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverAssignmentResponseCopyWith<DriverAssignmentResponse> get copyWith => _$DriverAssignmentResponseCopyWithImpl<DriverAssignmentResponse>(this as DriverAssignmentResponse, _$identity);

  /// Serializes this DriverAssignmentResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverAssignmentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.fleetId, fleetId) || other.fleetId == fleetId)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt)&&(identical(other.vehicle, vehicle) || other.vehicle == vehicle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,driverId,vehicleId,fleetId,isActive,assignedAt,vehicle);



}

/// @nodoc
abstract mixin class $DriverAssignmentResponseCopyWith<$Res>  {
  factory $DriverAssignmentResponseCopyWith(DriverAssignmentResponse value, $Res Function(DriverAssignmentResponse) _then) = _$DriverAssignmentResponseCopyWithImpl;
@useResult
$Res call({
 String id, String driverId, String vehicleId, String fleetId, bool isActive, DateTime assignedAt, AssignedVehicleResponse? vehicle
});


$AssignedVehicleResponseCopyWith<$Res>? get vehicle;

}
/// @nodoc
class _$DriverAssignmentResponseCopyWithImpl<$Res>
    implements $DriverAssignmentResponseCopyWith<$Res> {
  _$DriverAssignmentResponseCopyWithImpl(this._self, this._then);

  final DriverAssignmentResponse _self;
  final $Res Function(DriverAssignmentResponse) _then;

/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? driverId = null,Object? vehicleId = null,Object? fleetId = null,Object? isActive = null,Object? assignedAt = null,Object? vehicle = freezed,}) {
  return _then(DriverAssignmentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,fleetId: null == fleetId ? _self.fleetId : fleetId // ignore: cast_nullable_to_non_nullable
as String,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,vehicle: freezed == vehicle ? _self.vehicle : vehicle // ignore: cast_nullable_to_non_nullable
as AssignedVehicleResponse?,
  ));
}
/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssignedVehicleResponseCopyWith<$Res>? get vehicle {
    if (_self.vehicle == null) {
    return null;
  }

  return $AssignedVehicleResponseCopyWith<$Res>(_self.vehicle!, (value) {
    return _then(_self.copyWith(vehicle: value));
  });
}
}


/// Adds pattern-matching-related methods to [DriverAssignmentResponse].
extension DriverAssignmentResponsePatterns on DriverAssignmentResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverAssignmentResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverAssignmentResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverAssignmentResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverAssignmentResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverAssignmentResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverAssignmentResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String driverId,  String vehicleId,  String fleetId,  bool isActive,  DateTime assignedAt,  AssignedVehicleResponse? vehicle)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverAssignmentResponse() when $default != null:
return $default(_that.id,_that.driverId,_that.vehicleId,_that.fleetId,_that.isActive,_that.assignedAt,_that.vehicle);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String driverId,  String vehicleId,  String fleetId,  bool isActive,  DateTime assignedAt,  AssignedVehicleResponse? vehicle)  $default,) {final _that = this;
switch (_that) {
case _DriverAssignmentResponse():
return $default(_that.id,_that.driverId,_that.vehicleId,_that.fleetId,_that.isActive,_that.assignedAt,_that.vehicle);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String driverId,  String vehicleId,  String fleetId,  bool isActive,  DateTime assignedAt,  AssignedVehicleResponse? vehicle)?  $default,) {final _that = this;
switch (_that) {
case _DriverAssignmentResponse() when $default != null:
return $default(_that.id,_that.driverId,_that.vehicleId,_that.fleetId,_that.isActive,_that.assignedAt,_that.vehicle);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverAssignmentResponse implements DriverAssignmentResponse {
  const _DriverAssignmentResponse({required this.id, required this.driverId, required this.vehicleId, required this.fleetId, required this.isActive, required this.assignedAt, this.vehicle});
  factory _DriverAssignmentResponse.fromJson(Map<String, dynamic> json) => _$DriverAssignmentResponseFromJson(json);

@override final  String id;
@override final  String driverId;
@override final  String vehicleId;
@override final  String fleetId;
@override final  bool isActive;
@override final  DateTime assignedAt;
@override final  AssignedVehicleResponse? vehicle;

/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverAssignmentResponseCopyWith<_DriverAssignmentResponse> get copyWith => __$DriverAssignmentResponseCopyWithImpl<_DriverAssignmentResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverAssignmentResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverAssignmentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.fleetId, fleetId) || other.fleetId == fleetId)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt)&&(identical(other.vehicle, vehicle) || other.vehicle == vehicle));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,driverId,vehicleId,fleetId,isActive,assignedAt,vehicle);



}

/// @nodoc
abstract mixin class _$DriverAssignmentResponseCopyWith<$Res> implements $DriverAssignmentResponseCopyWith<$Res> {
  factory _$DriverAssignmentResponseCopyWith(_DriverAssignmentResponse value, $Res Function(_DriverAssignmentResponse) _then) = __$DriverAssignmentResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String driverId, String vehicleId, String fleetId, bool isActive, DateTime assignedAt, AssignedVehicleResponse? vehicle
});


@override $AssignedVehicleResponseCopyWith<$Res>? get vehicle;

}
/// @nodoc
class __$DriverAssignmentResponseCopyWithImpl<$Res>
    implements _$DriverAssignmentResponseCopyWith<$Res> {
  __$DriverAssignmentResponseCopyWithImpl(this._self, this._then);

  final _DriverAssignmentResponse _self;
  final $Res Function(_DriverAssignmentResponse) _then;

/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? driverId = null,Object? vehicleId = null,Object? fleetId = null,Object? isActive = null,Object? assignedAt = null,Object? vehicle = freezed,}) {
  return _then(_DriverAssignmentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,fleetId: null == fleetId ? _self.fleetId : fleetId // ignore: cast_nullable_to_non_nullable
as String,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,vehicle: freezed == vehicle ? _self.vehicle : vehicle // ignore: cast_nullable_to_non_nullable
as AssignedVehicleResponse?,
  ));
}

/// Create a copy of DriverAssignmentResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$AssignedVehicleResponseCopyWith<$Res>? get vehicle {
    if (_self.vehicle == null) {
    return null;
  }

  return $AssignedVehicleResponseCopyWith<$Res>(_self.vehicle!, (value) {
    return _then(_self.copyWith(vehicle: value));
  });
}
}

// dart format on
