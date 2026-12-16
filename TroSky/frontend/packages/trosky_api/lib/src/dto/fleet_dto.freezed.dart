// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fleet_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FleetOwnerRegisterRequest {

 String get businessName;@JsonKey(includeIfNull: false) String? get businessRegistrationNumber;
/// Create a copy of FleetOwnerRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetOwnerRegisterRequestCopyWith<FleetOwnerRegisterRequest> get copyWith => _$FleetOwnerRegisterRequestCopyWithImpl<FleetOwnerRegisterRequest>(this as FleetOwnerRegisterRequest, _$identity);

  /// Serializes this FleetOwnerRegisterRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetOwnerRegisterRequest&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.businessRegistrationNumber, businessRegistrationNumber) || other.businessRegistrationNumber == businessRegistrationNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,businessName,businessRegistrationNumber);

@override
String toString() {
  return 'FleetOwnerRegisterRequest(businessName: $businessName, businessRegistrationNumber: $businessRegistrationNumber)';
}


}

/// @nodoc
abstract mixin class $FleetOwnerRegisterRequestCopyWith<$Res>  {
  factory $FleetOwnerRegisterRequestCopyWith(FleetOwnerRegisterRequest value, $Res Function(FleetOwnerRegisterRequest) _then) = _$FleetOwnerRegisterRequestCopyWithImpl;
@useResult
$Res call({
 String businessName,@JsonKey(includeIfNull: false) String? businessRegistrationNumber
});




}
/// @nodoc
class _$FleetOwnerRegisterRequestCopyWithImpl<$Res>
    implements $FleetOwnerRegisterRequestCopyWith<$Res> {
  _$FleetOwnerRegisterRequestCopyWithImpl(this._self, this._then);

  final FleetOwnerRegisterRequest _self;
  final $Res Function(FleetOwnerRegisterRequest) _then;

/// Create a copy of FleetOwnerRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? businessName = null,Object? businessRegistrationNumber = freezed,}) {
  return _then(FleetOwnerRegisterRequest(
businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,businessRegistrationNumber: freezed == businessRegistrationNumber ? _self.businessRegistrationNumber : businessRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetOwnerRegisterRequest].
extension FleetOwnerRegisterRequestPatterns on FleetOwnerRegisterRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetOwnerRegisterRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetOwnerRegisterRequest value)  $default,){
final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetOwnerRegisterRequest value)?  $default,){
final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String businessName, @JsonKey(includeIfNull: false)  String? businessRegistrationNumber)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest() when $default != null:
return $default(_that.businessName,_that.businessRegistrationNumber);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String businessName, @JsonKey(includeIfNull: false)  String? businessRegistrationNumber)  $default,) {final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest():
return $default(_that.businessName,_that.businessRegistrationNumber);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String businessName, @JsonKey(includeIfNull: false)  String? businessRegistrationNumber)?  $default,) {final _that = this;
switch (_that) {
case _FleetOwnerRegisterRequest() when $default != null:
return $default(_that.businessName,_that.businessRegistrationNumber);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetOwnerRegisterRequest implements FleetOwnerRegisterRequest {
  const _FleetOwnerRegisterRequest({required this.businessName, @JsonKey(includeIfNull: false) this.businessRegistrationNumber});
  factory _FleetOwnerRegisterRequest.fromJson(Map<String, dynamic> json) => _$FleetOwnerRegisterRequestFromJson(json);

@override final  String businessName;
@override@JsonKey(includeIfNull: false) final  String? businessRegistrationNumber;

/// Create a copy of FleetOwnerRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetOwnerRegisterRequestCopyWith<_FleetOwnerRegisterRequest> get copyWith => __$FleetOwnerRegisterRequestCopyWithImpl<_FleetOwnerRegisterRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetOwnerRegisterRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetOwnerRegisterRequest&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.businessRegistrationNumber, businessRegistrationNumber) || other.businessRegistrationNumber == businessRegistrationNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,businessName,businessRegistrationNumber);

@override
String toString() {
  return 'FleetOwnerRegisterRequest(businessName: $businessName, businessRegistrationNumber: $businessRegistrationNumber)';
}


}

/// @nodoc
abstract mixin class _$FleetOwnerRegisterRequestCopyWith<$Res> implements $FleetOwnerRegisterRequestCopyWith<$Res> {
  factory _$FleetOwnerRegisterRequestCopyWith(_FleetOwnerRegisterRequest value, $Res Function(_FleetOwnerRegisterRequest) _then) = __$FleetOwnerRegisterRequestCopyWithImpl;
@override @useResult
$Res call({
 String businessName,@JsonKey(includeIfNull: false) String? businessRegistrationNumber
});




}
/// @nodoc
class __$FleetOwnerRegisterRequestCopyWithImpl<$Res>
    implements _$FleetOwnerRegisterRequestCopyWith<$Res> {
  __$FleetOwnerRegisterRequestCopyWithImpl(this._self, this._then);

  final _FleetOwnerRegisterRequest _self;
  final $Res Function(_FleetOwnerRegisterRequest) _then;

/// Create a copy of FleetOwnerRegisterRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? businessName = null,Object? businessRegistrationNumber = freezed,}) {
  return _then(_FleetOwnerRegisterRequest(
businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,businessRegistrationNumber: freezed == businessRegistrationNumber ? _self.businessRegistrationNumber : businessRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$FleetOwnerResponse {

 String get id; String get userId; String get businessName; String? get businessRegistrationNumber; ApprovalStatus get status; DateTime get createdAt;
/// Create a copy of FleetOwnerResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetOwnerResponseCopyWith<FleetOwnerResponse> get copyWith => _$FleetOwnerResponseCopyWithImpl<FleetOwnerResponse>(this as FleetOwnerResponse, _$identity);

  /// Serializes this FleetOwnerResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetOwnerResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.businessRegistrationNumber, businessRegistrationNumber) || other.businessRegistrationNumber == businessRegistrationNumber)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,businessName,businessRegistrationNumber,status,createdAt);

@override
String toString() {
  return 'FleetOwnerResponse(id: $id, userId: $userId, businessName: $businessName, businessRegistrationNumber: $businessRegistrationNumber, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $FleetOwnerResponseCopyWith<$Res>  {
  factory $FleetOwnerResponseCopyWith(FleetOwnerResponse value, $Res Function(FleetOwnerResponse) _then) = _$FleetOwnerResponseCopyWithImpl;
@useResult
$Res call({
 String id, String userId, String businessName, String? businessRegistrationNumber, ApprovalStatus status, DateTime createdAt
});




}
/// @nodoc
class _$FleetOwnerResponseCopyWithImpl<$Res>
    implements $FleetOwnerResponseCopyWith<$Res> {
  _$FleetOwnerResponseCopyWithImpl(this._self, this._then);

  final FleetOwnerResponse _self;
  final $Res Function(FleetOwnerResponse) _then;

/// Create a copy of FleetOwnerResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? businessName = null,Object? businessRegistrationNumber = freezed,Object? status = null,Object? createdAt = null,}) {
  return _then(FleetOwnerResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,businessRegistrationNumber: freezed == businessRegistrationNumber ? _self.businessRegistrationNumber : businessRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetOwnerResponse].
extension FleetOwnerResponsePatterns on FleetOwnerResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetOwnerResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetOwnerResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetOwnerResponse value)  $default,){
final _that = this;
switch (_that) {
case _FleetOwnerResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetOwnerResponse value)?  $default,){
final _that = this;
switch (_that) {
case _FleetOwnerResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId,  String businessName,  String? businessRegistrationNumber,  ApprovalStatus status,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetOwnerResponse() when $default != null:
return $default(_that.id,_that.userId,_that.businessName,_that.businessRegistrationNumber,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId,  String businessName,  String? businessRegistrationNumber,  ApprovalStatus status,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _FleetOwnerResponse():
return $default(_that.id,_that.userId,_that.businessName,_that.businessRegistrationNumber,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId,  String businessName,  String? businessRegistrationNumber,  ApprovalStatus status,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _FleetOwnerResponse() when $default != null:
return $default(_that.id,_that.userId,_that.businessName,_that.businessRegistrationNumber,_that.status,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetOwnerResponse implements FleetOwnerResponse {
  const _FleetOwnerResponse({required this.id, required this.userId, required this.businessName, this.businessRegistrationNumber, required this.status, required this.createdAt});
  factory _FleetOwnerResponse.fromJson(Map<String, dynamic> json) => _$FleetOwnerResponseFromJson(json);

@override final  String id;
@override final  String userId;
@override final  String businessName;
@override final  String? businessRegistrationNumber;
@override final  ApprovalStatus status;
@override final  DateTime createdAt;

/// Create a copy of FleetOwnerResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetOwnerResponseCopyWith<_FleetOwnerResponse> get copyWith => __$FleetOwnerResponseCopyWithImpl<_FleetOwnerResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetOwnerResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetOwnerResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.businessName, businessName) || other.businessName == businessName)&&(identical(other.businessRegistrationNumber, businessRegistrationNumber) || other.businessRegistrationNumber == businessRegistrationNumber)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,businessName,businessRegistrationNumber,status,createdAt);

@override
String toString() {
  return 'FleetOwnerResponse(id: $id, userId: $userId, businessName: $businessName, businessRegistrationNumber: $businessRegistrationNumber, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$FleetOwnerResponseCopyWith<$Res> implements $FleetOwnerResponseCopyWith<$Res> {
  factory _$FleetOwnerResponseCopyWith(_FleetOwnerResponse value, $Res Function(_FleetOwnerResponse) _then) = __$FleetOwnerResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId, String businessName, String? businessRegistrationNumber, ApprovalStatus status, DateTime createdAt
});




}
/// @nodoc
class __$FleetOwnerResponseCopyWithImpl<$Res>
    implements _$FleetOwnerResponseCopyWith<$Res> {
  __$FleetOwnerResponseCopyWithImpl(this._self, this._then);

  final _FleetOwnerResponse _self;
  final $Res Function(_FleetOwnerResponse) _then;

/// Create a copy of FleetOwnerResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? businessName = null,Object? businessRegistrationNumber = freezed,Object? status = null,Object? createdAt = null,}) {
  return _then(_FleetOwnerResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,businessName: null == businessName ? _self.businessName : businessName // ignore: cast_nullable_to_non_nullable
as String,businessRegistrationNumber: freezed == businessRegistrationNumber ? _self.businessRegistrationNumber : businessRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$FleetCreateRequest {

 String get name;@JsonKey(includeIfNull: false) String? get description;
/// Create a copy of FleetCreateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetCreateRequestCopyWith<FleetCreateRequest> get copyWith => _$FleetCreateRequestCopyWithImpl<FleetCreateRequest>(this as FleetCreateRequest, _$identity);

  /// Serializes this FleetCreateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetCreateRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,description);

@override
String toString() {
  return 'FleetCreateRequest(name: $name, description: $description)';
}


}

/// @nodoc
abstract mixin class $FleetCreateRequestCopyWith<$Res>  {
  factory $FleetCreateRequestCopyWith(FleetCreateRequest value, $Res Function(FleetCreateRequest) _then) = _$FleetCreateRequestCopyWithImpl;
@useResult
$Res call({
 String name,@JsonKey(includeIfNull: false) String? description
});




}
/// @nodoc
class _$FleetCreateRequestCopyWithImpl<$Res>
    implements $FleetCreateRequestCopyWith<$Res> {
  _$FleetCreateRequestCopyWithImpl(this._self, this._then);

  final FleetCreateRequest _self;
  final $Res Function(FleetCreateRequest) _then;

/// Create a copy of FleetCreateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = null,Object? description = freezed,}) {
  return _then(FleetCreateRequest(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetCreateRequest].
extension FleetCreateRequestPatterns on FleetCreateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetCreateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetCreateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetCreateRequest value)  $default,){
final _that = this;
switch (_that) {
case _FleetCreateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetCreateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _FleetCreateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String name, @JsonKey(includeIfNull: false)  String? description)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetCreateRequest() when $default != null:
return $default(_that.name,_that.description);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String name, @JsonKey(includeIfNull: false)  String? description)  $default,) {final _that = this;
switch (_that) {
case _FleetCreateRequest():
return $default(_that.name,_that.description);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String name, @JsonKey(includeIfNull: false)  String? description)?  $default,) {final _that = this;
switch (_that) {
case _FleetCreateRequest() when $default != null:
return $default(_that.name,_that.description);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetCreateRequest implements FleetCreateRequest {
  const _FleetCreateRequest({required this.name, @JsonKey(includeIfNull: false) this.description});
  factory _FleetCreateRequest.fromJson(Map<String, dynamic> json) => _$FleetCreateRequestFromJson(json);

@override final  String name;
@override@JsonKey(includeIfNull: false) final  String? description;

/// Create a copy of FleetCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetCreateRequestCopyWith<_FleetCreateRequest> get copyWith => __$FleetCreateRequestCopyWithImpl<_FleetCreateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetCreateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetCreateRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,description);

@override
String toString() {
  return 'FleetCreateRequest(name: $name, description: $description)';
}


}

/// @nodoc
abstract mixin class _$FleetCreateRequestCopyWith<$Res> implements $FleetCreateRequestCopyWith<$Res> {
  factory _$FleetCreateRequestCopyWith(_FleetCreateRequest value, $Res Function(_FleetCreateRequest) _then) = __$FleetCreateRequestCopyWithImpl;
@override @useResult
$Res call({
 String name,@JsonKey(includeIfNull: false) String? description
});




}
/// @nodoc
class __$FleetCreateRequestCopyWithImpl<$Res>
    implements _$FleetCreateRequestCopyWith<$Res> {
  __$FleetCreateRequestCopyWithImpl(this._self, this._then);

  final _FleetCreateRequest _self;
  final $Res Function(_FleetCreateRequest) _then;

/// Create a copy of FleetCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = null,Object? description = freezed,}) {
  return _then(_FleetCreateRequest(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$FleetUpdateRequest {

@JsonKey(includeIfNull: false) String? get name;@JsonKey(includeIfNull: false) String? get description;@JsonKey(includeIfNull: false) bool? get isActive;
/// Create a copy of FleetUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetUpdateRequestCopyWith<FleetUpdateRequest> get copyWith => _$FleetUpdateRequestCopyWithImpl<FleetUpdateRequest>(this as FleetUpdateRequest, _$identity);

  /// Serializes this FleetUpdateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetUpdateRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,description,isActive);

@override
String toString() {
  return 'FleetUpdateRequest(name: $name, description: $description, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $FleetUpdateRequestCopyWith<$Res>  {
  factory $FleetUpdateRequestCopyWith(FleetUpdateRequest value, $Res Function(FleetUpdateRequest) _then) = _$FleetUpdateRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeIfNull: false) String? name,@JsonKey(includeIfNull: false) String? description,@JsonKey(includeIfNull: false) bool? isActive
});




}
/// @nodoc
class _$FleetUpdateRequestCopyWithImpl<$Res>
    implements $FleetUpdateRequestCopyWith<$Res> {
  _$FleetUpdateRequestCopyWithImpl(this._self, this._then);

  final FleetUpdateRequest _self;
  final $Res Function(FleetUpdateRequest) _then;

/// Create a copy of FleetUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? description = freezed,Object? isActive = freezed,}) {
  return _then(FleetUpdateRequest(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetUpdateRequest].
extension FleetUpdateRequestPatterns on FleetUpdateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetUpdateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetUpdateRequest value)  $default,){
final _that = this;
switch (_that) {
case _FleetUpdateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetUpdateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _FleetUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? name, @JsonKey(includeIfNull: false)  String? description, @JsonKey(includeIfNull: false)  bool? isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetUpdateRequest() when $default != null:
return $default(_that.name,_that.description,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? name, @JsonKey(includeIfNull: false)  String? description, @JsonKey(includeIfNull: false)  bool? isActive)  $default,) {final _that = this;
switch (_that) {
case _FleetUpdateRequest():
return $default(_that.name,_that.description,_that.isActive);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeIfNull: false)  String? name, @JsonKey(includeIfNull: false)  String? description, @JsonKey(includeIfNull: false)  bool? isActive)?  $default,) {final _that = this;
switch (_that) {
case _FleetUpdateRequest() when $default != null:
return $default(_that.name,_that.description,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetUpdateRequest implements FleetUpdateRequest {
  const _FleetUpdateRequest({@JsonKey(includeIfNull: false) this.name, @JsonKey(includeIfNull: false) this.description, @JsonKey(includeIfNull: false) this.isActive});
  factory _FleetUpdateRequest.fromJson(Map<String, dynamic> json) => _$FleetUpdateRequestFromJson(json);

@override@JsonKey(includeIfNull: false) final  String? name;
@override@JsonKey(includeIfNull: false) final  String? description;
@override@JsonKey(includeIfNull: false) final  bool? isActive;

/// Create a copy of FleetUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetUpdateRequestCopyWith<_FleetUpdateRequest> get copyWith => __$FleetUpdateRequestCopyWithImpl<_FleetUpdateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetUpdateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetUpdateRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,description,isActive);

@override
String toString() {
  return 'FleetUpdateRequest(name: $name, description: $description, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$FleetUpdateRequestCopyWith<$Res> implements $FleetUpdateRequestCopyWith<$Res> {
  factory _$FleetUpdateRequestCopyWith(_FleetUpdateRequest value, $Res Function(_FleetUpdateRequest) _then) = __$FleetUpdateRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeIfNull: false) String? name,@JsonKey(includeIfNull: false) String? description,@JsonKey(includeIfNull: false) bool? isActive
});




}
/// @nodoc
class __$FleetUpdateRequestCopyWithImpl<$Res>
    implements _$FleetUpdateRequestCopyWith<$Res> {
  __$FleetUpdateRequestCopyWithImpl(this._self, this._then);

  final _FleetUpdateRequest _self;
  final $Res Function(_FleetUpdateRequest) _then;

/// Create a copy of FleetUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? description = freezed,Object? isActive = freezed,}) {
  return _then(_FleetUpdateRequest(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: freezed == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$FleetResponse {

 String get id; String get fleetOwnerId; String get name; String? get description; bool get isActive; DateTime get createdAt;
/// Create a copy of FleetResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetResponseCopyWith<FleetResponse> get copyWith => _$FleetResponseCopyWithImpl<FleetResponse>(this as FleetResponse, _$identity);

  /// Serializes this FleetResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.fleetOwnerId, fleetOwnerId) || other.fleetOwnerId == fleetOwnerId)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fleetOwnerId,name,description,isActive,createdAt);

@override
String toString() {
  return 'FleetResponse(id: $id, fleetOwnerId: $fleetOwnerId, name: $name, description: $description, isActive: $isActive, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $FleetResponseCopyWith<$Res>  {
  factory $FleetResponseCopyWith(FleetResponse value, $Res Function(FleetResponse) _then) = _$FleetResponseCopyWithImpl;
@useResult
$Res call({
 String id, String fleetOwnerId, String name, String? description, bool isActive, DateTime createdAt
});




}
/// @nodoc
class _$FleetResponseCopyWithImpl<$Res>
    implements $FleetResponseCopyWith<$Res> {
  _$FleetResponseCopyWithImpl(this._self, this._then);

  final FleetResponse _self;
  final $Res Function(FleetResponse) _then;

/// Create a copy of FleetResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fleetOwnerId = null,Object? name = null,Object? description = freezed,Object? isActive = null,Object? createdAt = null,}) {
  return _then(FleetResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fleetOwnerId: null == fleetOwnerId ? _self.fleetOwnerId : fleetOwnerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetResponse].
extension FleetResponsePatterns on FleetResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetResponse value)  $default,){
final _that = this;
switch (_that) {
case _FleetResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetResponse value)?  $default,){
final _that = this;
switch (_that) {
case _FleetResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fleetOwnerId,  String name,  String? description,  bool isActive,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetResponse() when $default != null:
return $default(_that.id,_that.fleetOwnerId,_that.name,_that.description,_that.isActive,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fleetOwnerId,  String name,  String? description,  bool isActive,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _FleetResponse():
return $default(_that.id,_that.fleetOwnerId,_that.name,_that.description,_that.isActive,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fleetOwnerId,  String name,  String? description,  bool isActive,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _FleetResponse() when $default != null:
return $default(_that.id,_that.fleetOwnerId,_that.name,_that.description,_that.isActive,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetResponse implements FleetResponse {
  const _FleetResponse({required this.id, required this.fleetOwnerId, required this.name, this.description, required this.isActive, required this.createdAt});
  factory _FleetResponse.fromJson(Map<String, dynamic> json) => _$FleetResponseFromJson(json);

@override final  String id;
@override final  String fleetOwnerId;
@override final  String name;
@override final  String? description;
@override final  bool isActive;
@override final  DateTime createdAt;

/// Create a copy of FleetResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetResponseCopyWith<_FleetResponse> get copyWith => __$FleetResponseCopyWithImpl<_FleetResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.fleetOwnerId, fleetOwnerId) || other.fleetOwnerId == fleetOwnerId)&&(identical(other.name, name) || other.name == name)&&(identical(other.description, description) || other.description == description)&&(identical(other.isActive, isActive) || other.isActive == isActive)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fleetOwnerId,name,description,isActive,createdAt);

@override
String toString() {
  return 'FleetResponse(id: $id, fleetOwnerId: $fleetOwnerId, name: $name, description: $description, isActive: $isActive, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$FleetResponseCopyWith<$Res> implements $FleetResponseCopyWith<$Res> {
  factory _$FleetResponseCopyWith(_FleetResponse value, $Res Function(_FleetResponse) _then) = __$FleetResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String fleetOwnerId, String name, String? description, bool isActive, DateTime createdAt
});




}
/// @nodoc
class __$FleetResponseCopyWithImpl<$Res>
    implements _$FleetResponseCopyWith<$Res> {
  __$FleetResponseCopyWithImpl(this._self, this._then);

  final _FleetResponse _self;
  final $Res Function(_FleetResponse) _then;

/// Create a copy of FleetResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fleetOwnerId = null,Object? name = null,Object? description = freezed,Object? isActive = null,Object? createdAt = null,}) {
  return _then(_FleetResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fleetOwnerId: null == fleetOwnerId ? _self.fleetOwnerId : fleetOwnerId // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$FleetSummaryResponse {

 int get vehicleCount; int get totalTrips; int get completedTrips;@JsonKey(fromJson: decimalString) String get totalRevenue;@JsonKey(fromJson: decimalStringOrNull) String? get averageRating; int get ratingCount;
/// Create a copy of FleetSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetSummaryResponseCopyWith<FleetSummaryResponse> get copyWith => _$FleetSummaryResponseCopyWithImpl<FleetSummaryResponse>(this as FleetSummaryResponse, _$identity);

  /// Serializes this FleetSummaryResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetSummaryResponse&&(identical(other.vehicleCount, vehicleCount) || other.vehicleCount == vehicleCount)&&(identical(other.totalTrips, totalTrips) || other.totalTrips == totalTrips)&&(identical(other.completedTrips, completedTrips) || other.completedTrips == completedTrips)&&(identical(other.totalRevenue, totalRevenue) || other.totalRevenue == totalRevenue)&&(identical(other.averageRating, averageRating) || other.averageRating == averageRating)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,vehicleCount,totalTrips,completedTrips,totalRevenue,averageRating,ratingCount);

@override
String toString() {
  return 'FleetSummaryResponse(vehicleCount: $vehicleCount, totalTrips: $totalTrips, completedTrips: $completedTrips, totalRevenue: $totalRevenue, averageRating: $averageRating, ratingCount: $ratingCount)';
}


}

/// @nodoc
abstract mixin class $FleetSummaryResponseCopyWith<$Res>  {
  factory $FleetSummaryResponseCopyWith(FleetSummaryResponse value, $Res Function(FleetSummaryResponse) _then) = _$FleetSummaryResponseCopyWithImpl;
@useResult
$Res call({
 int vehicleCount, int totalTrips, int completedTrips,@JsonKey(fromJson: decimalString) String totalRevenue,@JsonKey(fromJson: decimalStringOrNull) String? averageRating, int ratingCount
});




}
/// @nodoc
class _$FleetSummaryResponseCopyWithImpl<$Res>
    implements $FleetSummaryResponseCopyWith<$Res> {
  _$FleetSummaryResponseCopyWithImpl(this._self, this._then);

  final FleetSummaryResponse _self;
  final $Res Function(FleetSummaryResponse) _then;

/// Create a copy of FleetSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? vehicleCount = null,Object? totalTrips = null,Object? completedTrips = null,Object? totalRevenue = null,Object? averageRating = freezed,Object? ratingCount = null,}) {
  return _then(FleetSummaryResponse(
vehicleCount: null == vehicleCount ? _self.vehicleCount : vehicleCount // ignore: cast_nullable_to_non_nullable
as int,totalTrips: null == totalTrips ? _self.totalTrips : totalTrips // ignore: cast_nullable_to_non_nullable
as int,completedTrips: null == completedTrips ? _self.completedTrips : completedTrips // ignore: cast_nullable_to_non_nullable
as int,totalRevenue: null == totalRevenue ? _self.totalRevenue : totalRevenue // ignore: cast_nullable_to_non_nullable
as String,averageRating: freezed == averageRating ? _self.averageRating : averageRating // ignore: cast_nullable_to_non_nullable
as String?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetSummaryResponse].
extension FleetSummaryResponsePatterns on FleetSummaryResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetSummaryResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetSummaryResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetSummaryResponse value)  $default,){
final _that = this;
switch (_that) {
case _FleetSummaryResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetSummaryResponse value)?  $default,){
final _that = this;
switch (_that) {
case _FleetSummaryResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int vehicleCount,  int totalTrips,  int completedTrips, @JsonKey(fromJson: decimalString)  String totalRevenue, @JsonKey(fromJson: decimalStringOrNull)  String? averageRating,  int ratingCount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetSummaryResponse() when $default != null:
return $default(_that.vehicleCount,_that.totalTrips,_that.completedTrips,_that.totalRevenue,_that.averageRating,_that.ratingCount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int vehicleCount,  int totalTrips,  int completedTrips, @JsonKey(fromJson: decimalString)  String totalRevenue, @JsonKey(fromJson: decimalStringOrNull)  String? averageRating,  int ratingCount)  $default,) {final _that = this;
switch (_that) {
case _FleetSummaryResponse():
return $default(_that.vehicleCount,_that.totalTrips,_that.completedTrips,_that.totalRevenue,_that.averageRating,_that.ratingCount);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int vehicleCount,  int totalTrips,  int completedTrips, @JsonKey(fromJson: decimalString)  String totalRevenue, @JsonKey(fromJson: decimalStringOrNull)  String? averageRating,  int ratingCount)?  $default,) {final _that = this;
switch (_that) {
case _FleetSummaryResponse() when $default != null:
return $default(_that.vehicleCount,_that.totalTrips,_that.completedTrips,_that.totalRevenue,_that.averageRating,_that.ratingCount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetSummaryResponse implements FleetSummaryResponse {
  const _FleetSummaryResponse({required this.vehicleCount, required this.totalTrips, required this.completedTrips, @JsonKey(fromJson: decimalString) required this.totalRevenue, @JsonKey(fromJson: decimalStringOrNull) this.averageRating, required this.ratingCount});
  factory _FleetSummaryResponse.fromJson(Map<String, dynamic> json) => _$FleetSummaryResponseFromJson(json);

@override final  int vehicleCount;
@override final  int totalTrips;
@override final  int completedTrips;
@override@JsonKey(fromJson: decimalString) final  String totalRevenue;
@override@JsonKey(fromJson: decimalStringOrNull) final  String? averageRating;
@override final  int ratingCount;

/// Create a copy of FleetSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetSummaryResponseCopyWith<_FleetSummaryResponse> get copyWith => __$FleetSummaryResponseCopyWithImpl<_FleetSummaryResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetSummaryResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetSummaryResponse&&(identical(other.vehicleCount, vehicleCount) || other.vehicleCount == vehicleCount)&&(identical(other.totalTrips, totalTrips) || other.totalTrips == totalTrips)&&(identical(other.completedTrips, completedTrips) || other.completedTrips == completedTrips)&&(identical(other.totalRevenue, totalRevenue) || other.totalRevenue == totalRevenue)&&(identical(other.averageRating, averageRating) || other.averageRating == averageRating)&&(identical(other.ratingCount, ratingCount) || other.ratingCount == ratingCount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,vehicleCount,totalTrips,completedTrips,totalRevenue,averageRating,ratingCount);

@override
String toString() {
  return 'FleetSummaryResponse(vehicleCount: $vehicleCount, totalTrips: $totalTrips, completedTrips: $completedTrips, totalRevenue: $totalRevenue, averageRating: $averageRating, ratingCount: $ratingCount)';
}


}

/// @nodoc
abstract mixin class _$FleetSummaryResponseCopyWith<$Res> implements $FleetSummaryResponseCopyWith<$Res> {
  factory _$FleetSummaryResponseCopyWith(_FleetSummaryResponse value, $Res Function(_FleetSummaryResponse) _then) = __$FleetSummaryResponseCopyWithImpl;
@override @useResult
$Res call({
 int vehicleCount, int totalTrips, int completedTrips,@JsonKey(fromJson: decimalString) String totalRevenue,@JsonKey(fromJson: decimalStringOrNull) String? averageRating, int ratingCount
});




}
/// @nodoc
class __$FleetSummaryResponseCopyWithImpl<$Res>
    implements _$FleetSummaryResponseCopyWith<$Res> {
  __$FleetSummaryResponseCopyWithImpl(this._self, this._then);

  final _FleetSummaryResponse _self;
  final $Res Function(_FleetSummaryResponse) _then;

/// Create a copy of FleetSummaryResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? vehicleCount = null,Object? totalTrips = null,Object? completedTrips = null,Object? totalRevenue = null,Object? averageRating = freezed,Object? ratingCount = null,}) {
  return _then(_FleetSummaryResponse(
vehicleCount: null == vehicleCount ? _self.vehicleCount : vehicleCount // ignore: cast_nullable_to_non_nullable
as int,totalTrips: null == totalTrips ? _self.totalTrips : totalTrips // ignore: cast_nullable_to_non_nullable
as int,completedTrips: null == completedTrips ? _self.completedTrips : completedTrips // ignore: cast_nullable_to_non_nullable
as int,totalRevenue: null == totalRevenue ? _self.totalRevenue : totalRevenue // ignore: cast_nullable_to_non_nullable
as String,averageRating: freezed == averageRating ? _self.averageRating : averageRating // ignore: cast_nullable_to_non_nullable
as String?,ratingCount: null == ratingCount ? _self.ratingCount : ratingCount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$VehicleCreateRequest {

 String get registrationNumber; VehicleType get vehicleType;@JsonKey(includeIfNull: false) String? get make;@JsonKey(includeIfNull: false) String? get model;@JsonKey(includeIfNull: false) int? get year; int get capacity;
/// Create a copy of VehicleCreateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VehicleCreateRequestCopyWith<VehicleCreateRequest> get copyWith => _$VehicleCreateRequestCopyWithImpl<VehicleCreateRequest>(this as VehicleCreateRequest, _$identity);

  /// Serializes this VehicleCreateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VehicleCreateRequest&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registrationNumber,vehicleType,make,model,year,capacity);

@override
String toString() {
  return 'VehicleCreateRequest(registrationNumber: $registrationNumber, vehicleType: $vehicleType, make: $make, model: $model, year: $year, capacity: $capacity)';
}


}

/// @nodoc
abstract mixin class $VehicleCreateRequestCopyWith<$Res>  {
  factory $VehicleCreateRequestCopyWith(VehicleCreateRequest value, $Res Function(VehicleCreateRequest) _then) = _$VehicleCreateRequestCopyWithImpl;
@useResult
$Res call({
 String registrationNumber, VehicleType vehicleType,@JsonKey(includeIfNull: false) String? make,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) int? year, int capacity
});




}
/// @nodoc
class _$VehicleCreateRequestCopyWithImpl<$Res>
    implements $VehicleCreateRequestCopyWith<$Res> {
  _$VehicleCreateRequestCopyWithImpl(this._self, this._then);

  final VehicleCreateRequest _self;
  final $Res Function(VehicleCreateRequest) _then;

/// Create a copy of VehicleCreateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? registrationNumber = null,Object? vehicleType = null,Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = null,}) {
  return _then(VehicleCreateRequest(
registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [VehicleCreateRequest].
extension VehicleCreateRequestPatterns on VehicleCreateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VehicleCreateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VehicleCreateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VehicleCreateRequest value)  $default,){
final _that = this;
switch (_that) {
case _VehicleCreateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VehicleCreateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _VehicleCreateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String registrationNumber,  VehicleType vehicleType, @JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year,  int capacity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VehicleCreateRequest() when $default != null:
return $default(_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String registrationNumber,  VehicleType vehicleType, @JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year,  int capacity)  $default,) {final _that = this;
switch (_that) {
case _VehicleCreateRequest():
return $default(_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String registrationNumber,  VehicleType vehicleType, @JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year,  int capacity)?  $default,) {final _that = this;
switch (_that) {
case _VehicleCreateRequest() when $default != null:
return $default(_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VehicleCreateRequest implements VehicleCreateRequest {
  const _VehicleCreateRequest({required this.registrationNumber, required this.vehicleType, @JsonKey(includeIfNull: false) this.make, @JsonKey(includeIfNull: false) this.model, @JsonKey(includeIfNull: false) this.year, required this.capacity});
  factory _VehicleCreateRequest.fromJson(Map<String, dynamic> json) => _$VehicleCreateRequestFromJson(json);

@override final  String registrationNumber;
@override final  VehicleType vehicleType;
@override@JsonKey(includeIfNull: false) final  String? make;
@override@JsonKey(includeIfNull: false) final  String? model;
@override@JsonKey(includeIfNull: false) final  int? year;
@override final  int capacity;

/// Create a copy of VehicleCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VehicleCreateRequestCopyWith<_VehicleCreateRequest> get copyWith => __$VehicleCreateRequestCopyWithImpl<_VehicleCreateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VehicleCreateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VehicleCreateRequest&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,registrationNumber,vehicleType,make,model,year,capacity);

@override
String toString() {
  return 'VehicleCreateRequest(registrationNumber: $registrationNumber, vehicleType: $vehicleType, make: $make, model: $model, year: $year, capacity: $capacity)';
}


}

/// @nodoc
abstract mixin class _$VehicleCreateRequestCopyWith<$Res> implements $VehicleCreateRequestCopyWith<$Res> {
  factory _$VehicleCreateRequestCopyWith(_VehicleCreateRequest value, $Res Function(_VehicleCreateRequest) _then) = __$VehicleCreateRequestCopyWithImpl;
@override @useResult
$Res call({
 String registrationNumber, VehicleType vehicleType,@JsonKey(includeIfNull: false) String? make,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) int? year, int capacity
});




}
/// @nodoc
class __$VehicleCreateRequestCopyWithImpl<$Res>
    implements _$VehicleCreateRequestCopyWith<$Res> {
  __$VehicleCreateRequestCopyWithImpl(this._self, this._then);

  final _VehicleCreateRequest _self;
  final $Res Function(_VehicleCreateRequest) _then;

/// Create a copy of VehicleCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? registrationNumber = null,Object? vehicleType = null,Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = null,}) {
  return _then(_VehicleCreateRequest(
registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$VehicleUpdateRequest {

@JsonKey(includeIfNull: false) String? get make;@JsonKey(includeIfNull: false) String? get model;@JsonKey(includeIfNull: false) int? get year;@JsonKey(includeIfNull: false) int? get capacity;
/// Create a copy of VehicleUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VehicleUpdateRequestCopyWith<VehicleUpdateRequest> get copyWith => _$VehicleUpdateRequestCopyWithImpl<VehicleUpdateRequest>(this as VehicleUpdateRequest, _$identity);

  /// Serializes this VehicleUpdateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VehicleUpdateRequest&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,make,model,year,capacity);

@override
String toString() {
  return 'VehicleUpdateRequest(make: $make, model: $model, year: $year, capacity: $capacity)';
}


}

/// @nodoc
abstract mixin class $VehicleUpdateRequestCopyWith<$Res>  {
  factory $VehicleUpdateRequestCopyWith(VehicleUpdateRequest value, $Res Function(VehicleUpdateRequest) _then) = _$VehicleUpdateRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeIfNull: false) String? make,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) int? year,@JsonKey(includeIfNull: false) int? capacity
});




}
/// @nodoc
class _$VehicleUpdateRequestCopyWithImpl<$Res>
    implements $VehicleUpdateRequestCopyWith<$Res> {
  _$VehicleUpdateRequestCopyWithImpl(this._self, this._then);

  final VehicleUpdateRequest _self;
  final $Res Function(VehicleUpdateRequest) _then;

/// Create a copy of VehicleUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = freezed,}) {
  return _then(VehicleUpdateRequest(
make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: freezed == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}

}


/// Adds pattern-matching-related methods to [VehicleUpdateRequest].
extension VehicleUpdateRequestPatterns on VehicleUpdateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VehicleUpdateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VehicleUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VehicleUpdateRequest value)  $default,){
final _that = this;
switch (_that) {
case _VehicleUpdateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VehicleUpdateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _VehicleUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year, @JsonKey(includeIfNull: false)  int? capacity)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VehicleUpdateRequest() when $default != null:
return $default(_that.make,_that.model,_that.year,_that.capacity);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year, @JsonKey(includeIfNull: false)  int? capacity)  $default,) {final _that = this;
switch (_that) {
case _VehicleUpdateRequest():
return $default(_that.make,_that.model,_that.year,_that.capacity);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeIfNull: false)  String? make, @JsonKey(includeIfNull: false)  String? model, @JsonKey(includeIfNull: false)  int? year, @JsonKey(includeIfNull: false)  int? capacity)?  $default,) {final _that = this;
switch (_that) {
case _VehicleUpdateRequest() when $default != null:
return $default(_that.make,_that.model,_that.year,_that.capacity);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VehicleUpdateRequest implements VehicleUpdateRequest {
  const _VehicleUpdateRequest({@JsonKey(includeIfNull: false) this.make, @JsonKey(includeIfNull: false) this.model, @JsonKey(includeIfNull: false) this.year, @JsonKey(includeIfNull: false) this.capacity});
  factory _VehicleUpdateRequest.fromJson(Map<String, dynamic> json) => _$VehicleUpdateRequestFromJson(json);

@override@JsonKey(includeIfNull: false) final  String? make;
@override@JsonKey(includeIfNull: false) final  String? model;
@override@JsonKey(includeIfNull: false) final  int? year;
@override@JsonKey(includeIfNull: false) final  int? capacity;

/// Create a copy of VehicleUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VehicleUpdateRequestCopyWith<_VehicleUpdateRequest> get copyWith => __$VehicleUpdateRequestCopyWithImpl<_VehicleUpdateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VehicleUpdateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VehicleUpdateRequest&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,make,model,year,capacity);

@override
String toString() {
  return 'VehicleUpdateRequest(make: $make, model: $model, year: $year, capacity: $capacity)';
}


}

/// @nodoc
abstract mixin class _$VehicleUpdateRequestCopyWith<$Res> implements $VehicleUpdateRequestCopyWith<$Res> {
  factory _$VehicleUpdateRequestCopyWith(_VehicleUpdateRequest value, $Res Function(_VehicleUpdateRequest) _then) = __$VehicleUpdateRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeIfNull: false) String? make,@JsonKey(includeIfNull: false) String? model,@JsonKey(includeIfNull: false) int? year,@JsonKey(includeIfNull: false) int? capacity
});




}
/// @nodoc
class __$VehicleUpdateRequestCopyWithImpl<$Res>
    implements _$VehicleUpdateRequestCopyWith<$Res> {
  __$VehicleUpdateRequestCopyWithImpl(this._self, this._then);

  final _VehicleUpdateRequest _self;
  final $Res Function(_VehicleUpdateRequest) _then;

/// Create a copy of VehicleUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = freezed,}) {
  return _then(_VehicleUpdateRequest(
make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: freezed == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int?,
  ));
}


}


/// @nodoc
mixin _$VehicleResponse {

 String get id; String get fleetId; String get registrationNumber; VehicleType get vehicleType; String? get make; String? get model; int? get year; int get capacity; ApprovalStatus get status; DateTime get createdAt;
/// Create a copy of VehicleResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VehicleResponseCopyWith<VehicleResponse> get copyWith => _$VehicleResponseCopyWithImpl<VehicleResponse>(this as VehicleResponse, _$identity);

  /// Serializes this VehicleResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VehicleResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.fleetId, fleetId) || other.fleetId == fleetId)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fleetId,registrationNumber,vehicleType,make,model,year,capacity,status,createdAt);

@override
String toString() {
  return 'VehicleResponse(id: $id, fleetId: $fleetId, registrationNumber: $registrationNumber, vehicleType: $vehicleType, make: $make, model: $model, year: $year, capacity: $capacity, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $VehicleResponseCopyWith<$Res>  {
  factory $VehicleResponseCopyWith(VehicleResponse value, $Res Function(VehicleResponse) _then) = _$VehicleResponseCopyWithImpl;
@useResult
$Res call({
 String id, String fleetId, String registrationNumber, VehicleType vehicleType, String? make, String? model, int? year, int capacity, ApprovalStatus status, DateTime createdAt
});




}
/// @nodoc
class _$VehicleResponseCopyWithImpl<$Res>
    implements $VehicleResponseCopyWith<$Res> {
  _$VehicleResponseCopyWithImpl(this._self, this._then);

  final VehicleResponse _self;
  final $Res Function(VehicleResponse) _then;

/// Create a copy of VehicleResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? fleetId = null,Object? registrationNumber = null,Object? vehicleType = null,Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = null,Object? status = null,Object? createdAt = null,}) {
  return _then(VehicleResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fleetId: null == fleetId ? _self.fleetId : fleetId // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [VehicleResponse].
extension VehicleResponsePatterns on VehicleResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VehicleResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VehicleResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VehicleResponse value)  $default,){
final _that = this;
switch (_that) {
case _VehicleResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VehicleResponse value)?  $default,){
final _that = this;
switch (_that) {
case _VehicleResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String fleetId,  String registrationNumber,  VehicleType vehicleType,  String? make,  String? model,  int? year,  int capacity,  ApprovalStatus status,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VehicleResponse() when $default != null:
return $default(_that.id,_that.fleetId,_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String fleetId,  String registrationNumber,  VehicleType vehicleType,  String? make,  String? model,  int? year,  int capacity,  ApprovalStatus status,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _VehicleResponse():
return $default(_that.id,_that.fleetId,_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity,_that.status,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String fleetId,  String registrationNumber,  VehicleType vehicleType,  String? make,  String? model,  int? year,  int capacity,  ApprovalStatus status,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _VehicleResponse() when $default != null:
return $default(_that.id,_that.fleetId,_that.registrationNumber,_that.vehicleType,_that.make,_that.model,_that.year,_that.capacity,_that.status,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VehicleResponse implements VehicleResponse {
  const _VehicleResponse({required this.id, required this.fleetId, required this.registrationNumber, required this.vehicleType, this.make, this.model, this.year, required this.capacity, required this.status, required this.createdAt});
  factory _VehicleResponse.fromJson(Map<String, dynamic> json) => _$VehicleResponseFromJson(json);

@override final  String id;
@override final  String fleetId;
@override final  String registrationNumber;
@override final  VehicleType vehicleType;
@override final  String? make;
@override final  String? model;
@override final  int? year;
@override final  int capacity;
@override final  ApprovalStatus status;
@override final  DateTime createdAt;

/// Create a copy of VehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VehicleResponseCopyWith<_VehicleResponse> get copyWith => __$VehicleResponseCopyWithImpl<_VehicleResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VehicleResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VehicleResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.fleetId, fleetId) || other.fleetId == fleetId)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.vehicleType, vehicleType) || other.vehicleType == vehicleType)&&(identical(other.make, make) || other.make == make)&&(identical(other.model, model) || other.model == model)&&(identical(other.year, year) || other.year == year)&&(identical(other.capacity, capacity) || other.capacity == capacity)&&(identical(other.status, status) || other.status == status)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,fleetId,registrationNumber,vehicleType,make,model,year,capacity,status,createdAt);

@override
String toString() {
  return 'VehicleResponse(id: $id, fleetId: $fleetId, registrationNumber: $registrationNumber, vehicleType: $vehicleType, make: $make, model: $model, year: $year, capacity: $capacity, status: $status, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$VehicleResponseCopyWith<$Res> implements $VehicleResponseCopyWith<$Res> {
  factory _$VehicleResponseCopyWith(_VehicleResponse value, $Res Function(_VehicleResponse) _then) = __$VehicleResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String fleetId, String registrationNumber, VehicleType vehicleType, String? make, String? model, int? year, int capacity, ApprovalStatus status, DateTime createdAt
});




}
/// @nodoc
class __$VehicleResponseCopyWithImpl<$Res>
    implements _$VehicleResponseCopyWith<$Res> {
  __$VehicleResponseCopyWithImpl(this._self, this._then);

  final _VehicleResponse _self;
  final $Res Function(_VehicleResponse) _then;

/// Create a copy of VehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? fleetId = null,Object? registrationNumber = null,Object? vehicleType = null,Object? make = freezed,Object? model = freezed,Object? year = freezed,Object? capacity = null,Object? status = null,Object? createdAt = null,}) {
  return _then(_VehicleResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,fleetId: null == fleetId ? _self.fleetId : fleetId // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,vehicleType: null == vehicleType ? _self.vehicleType : vehicleType // ignore: cast_nullable_to_non_nullable
as VehicleType,make: freezed == make ? _self.make : make // ignore: cast_nullable_to_non_nullable
as String?,model: freezed == model ? _self.model : model // ignore: cast_nullable_to_non_nullable
as String?,year: freezed == year ? _self.year : year // ignore: cast_nullable_to_non_nullable
as int?,capacity: null == capacity ? _self.capacity : capacity // ignore: cast_nullable_to_non_nullable
as int,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$VehicleDocumentResponse {

 String get id; DocumentType get documentType; DocumentStatus get status; String get originalFilename; String get mimeType; int get fileSizeBytes; DateTime? get expiryDate; String? get rejectionReason; DateTime get createdAt;
/// Create a copy of VehicleDocumentResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$VehicleDocumentResponseCopyWith<VehicleDocumentResponse> get copyWith => _$VehicleDocumentResponseCopyWithImpl<VehicleDocumentResponse>(this as VehicleDocumentResponse, _$identity);

  /// Serializes this VehicleDocumentResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is VehicleDocumentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.status, status) || other.status == status)&&(identical(other.originalFilename, originalFilename) || other.originalFilename == originalFilename)&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.expiryDate, expiryDate) || other.expiryDate == expiryDate)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,documentType,status,originalFilename,mimeType,fileSizeBytes,expiryDate,rejectionReason,createdAt);

@override
String toString() {
  return 'VehicleDocumentResponse(id: $id, documentType: $documentType, status: $status, originalFilename: $originalFilename, mimeType: $mimeType, fileSizeBytes: $fileSizeBytes, expiryDate: $expiryDate, rejectionReason: $rejectionReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class $VehicleDocumentResponseCopyWith<$Res>  {
  factory $VehicleDocumentResponseCopyWith(VehicleDocumentResponse value, $Res Function(VehicleDocumentResponse) _then) = _$VehicleDocumentResponseCopyWithImpl;
@useResult
$Res call({
 String id, DocumentType documentType, DocumentStatus status, String originalFilename, String mimeType, int fileSizeBytes, DateTime? expiryDate, String? rejectionReason, DateTime createdAt
});




}
/// @nodoc
class _$VehicleDocumentResponseCopyWithImpl<$Res>
    implements $VehicleDocumentResponseCopyWith<$Res> {
  _$VehicleDocumentResponseCopyWithImpl(this._self, this._then);

  final VehicleDocumentResponse _self;
  final $Res Function(VehicleDocumentResponse) _then;

/// Create a copy of VehicleDocumentResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? documentType = null,Object? status = null,Object? originalFilename = null,Object? mimeType = null,Object? fileSizeBytes = null,Object? expiryDate = freezed,Object? rejectionReason = freezed,Object? createdAt = null,}) {
  return _then(VehicleDocumentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as DocumentType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DocumentStatus,originalFilename: null == originalFilename ? _self.originalFilename : originalFilename // ignore: cast_nullable_to_non_nullable
as String,mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,fileSizeBytes: null == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int,expiryDate: freezed == expiryDate ? _self.expiryDate : expiryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [VehicleDocumentResponse].
extension VehicleDocumentResponsePatterns on VehicleDocumentResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _VehicleDocumentResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _VehicleDocumentResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _VehicleDocumentResponse value)  $default,){
final _that = this;
switch (_that) {
case _VehicleDocumentResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _VehicleDocumentResponse value)?  $default,){
final _that = this;
switch (_that) {
case _VehicleDocumentResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  DocumentType documentType,  DocumentStatus status,  String originalFilename,  String mimeType,  int fileSizeBytes,  DateTime? expiryDate,  String? rejectionReason,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _VehicleDocumentResponse() when $default != null:
return $default(_that.id,_that.documentType,_that.status,_that.originalFilename,_that.mimeType,_that.fileSizeBytes,_that.expiryDate,_that.rejectionReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  DocumentType documentType,  DocumentStatus status,  String originalFilename,  String mimeType,  int fileSizeBytes,  DateTime? expiryDate,  String? rejectionReason,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _VehicleDocumentResponse():
return $default(_that.id,_that.documentType,_that.status,_that.originalFilename,_that.mimeType,_that.fileSizeBytes,_that.expiryDate,_that.rejectionReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  DocumentType documentType,  DocumentStatus status,  String originalFilename,  String mimeType,  int fileSizeBytes,  DateTime? expiryDate,  String? rejectionReason,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _VehicleDocumentResponse() when $default != null:
return $default(_that.id,_that.documentType,_that.status,_that.originalFilename,_that.mimeType,_that.fileSizeBytes,_that.expiryDate,_that.rejectionReason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _VehicleDocumentResponse implements VehicleDocumentResponse {
  const _VehicleDocumentResponse({required this.id, required this.documentType, required this.status, required this.originalFilename, required this.mimeType, required this.fileSizeBytes, this.expiryDate, this.rejectionReason, required this.createdAt});
  factory _VehicleDocumentResponse.fromJson(Map<String, dynamic> json) => _$VehicleDocumentResponseFromJson(json);

@override final  String id;
@override final  DocumentType documentType;
@override final  DocumentStatus status;
@override final  String originalFilename;
@override final  String mimeType;
@override final  int fileSizeBytes;
@override final  DateTime? expiryDate;
@override final  String? rejectionReason;
@override final  DateTime createdAt;

/// Create a copy of VehicleDocumentResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$VehicleDocumentResponseCopyWith<_VehicleDocumentResponse> get copyWith => __$VehicleDocumentResponseCopyWithImpl<_VehicleDocumentResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$VehicleDocumentResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _VehicleDocumentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.documentType, documentType) || other.documentType == documentType)&&(identical(other.status, status) || other.status == status)&&(identical(other.originalFilename, originalFilename) || other.originalFilename == originalFilename)&&(identical(other.mimeType, mimeType) || other.mimeType == mimeType)&&(identical(other.fileSizeBytes, fileSizeBytes) || other.fileSizeBytes == fileSizeBytes)&&(identical(other.expiryDate, expiryDate) || other.expiryDate == expiryDate)&&(identical(other.rejectionReason, rejectionReason) || other.rejectionReason == rejectionReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,documentType,status,originalFilename,mimeType,fileSizeBytes,expiryDate,rejectionReason,createdAt);

@override
String toString() {
  return 'VehicleDocumentResponse(id: $id, documentType: $documentType, status: $status, originalFilename: $originalFilename, mimeType: $mimeType, fileSizeBytes: $fileSizeBytes, expiryDate: $expiryDate, rejectionReason: $rejectionReason, createdAt: $createdAt)';
}


}

/// @nodoc
abstract mixin class _$VehicleDocumentResponseCopyWith<$Res> implements $VehicleDocumentResponseCopyWith<$Res> {
  factory _$VehicleDocumentResponseCopyWith(_VehicleDocumentResponse value, $Res Function(_VehicleDocumentResponse) _then) = __$VehicleDocumentResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, DocumentType documentType, DocumentStatus status, String originalFilename, String mimeType, int fileSizeBytes, DateTime? expiryDate, String? rejectionReason, DateTime createdAt
});




}
/// @nodoc
class __$VehicleDocumentResponseCopyWithImpl<$Res>
    implements _$VehicleDocumentResponseCopyWith<$Res> {
  __$VehicleDocumentResponseCopyWithImpl(this._self, this._then);

  final _VehicleDocumentResponse _self;
  final $Res Function(_VehicleDocumentResponse) _then;

/// Create a copy of VehicleDocumentResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? documentType = null,Object? status = null,Object? originalFilename = null,Object? mimeType = null,Object? fileSizeBytes = null,Object? expiryDate = freezed,Object? rejectionReason = freezed,Object? createdAt = null,}) {
  return _then(_VehicleDocumentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,documentType: null == documentType ? _self.documentType : documentType // ignore: cast_nullable_to_non_nullable
as DocumentType,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as DocumentStatus,originalFilename: null == originalFilename ? _self.originalFilename : originalFilename // ignore: cast_nullable_to_non_nullable
as String,mimeType: null == mimeType ? _self.mimeType : mimeType // ignore: cast_nullable_to_non_nullable
as String,fileSizeBytes: null == fileSizeBytes ? _self.fileSizeBytes : fileSizeBytes // ignore: cast_nullable_to_non_nullable
as int,expiryDate: freezed == expiryDate ? _self.expiryDate : expiryDate // ignore: cast_nullable_to_non_nullable
as DateTime?,rejectionReason: freezed == rejectionReason ? _self.rejectionReason : rejectionReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$DocumentDownloadUrlResponse {

 String get downloadUrl; int get expiresInSeconds;
/// Create a copy of DocumentDownloadUrlResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DocumentDownloadUrlResponseCopyWith<DocumentDownloadUrlResponse> get copyWith => _$DocumentDownloadUrlResponseCopyWithImpl<DocumentDownloadUrlResponse>(this as DocumentDownloadUrlResponse, _$identity);

  /// Serializes this DocumentDownloadUrlResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DocumentDownloadUrlResponse&&(identical(other.downloadUrl, downloadUrl) || other.downloadUrl == downloadUrl)&&(identical(other.expiresInSeconds, expiresInSeconds) || other.expiresInSeconds == expiresInSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,downloadUrl,expiresInSeconds);



}

/// @nodoc
abstract mixin class $DocumentDownloadUrlResponseCopyWith<$Res>  {
  factory $DocumentDownloadUrlResponseCopyWith(DocumentDownloadUrlResponse value, $Res Function(DocumentDownloadUrlResponse) _then) = _$DocumentDownloadUrlResponseCopyWithImpl;
@useResult
$Res call({
 String downloadUrl, int expiresInSeconds
});




}
/// @nodoc
class _$DocumentDownloadUrlResponseCopyWithImpl<$Res>
    implements $DocumentDownloadUrlResponseCopyWith<$Res> {
  _$DocumentDownloadUrlResponseCopyWithImpl(this._self, this._then);

  final DocumentDownloadUrlResponse _self;
  final $Res Function(DocumentDownloadUrlResponse) _then;

/// Create a copy of DocumentDownloadUrlResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? downloadUrl = null,Object? expiresInSeconds = null,}) {
  return _then(DocumentDownloadUrlResponse(
downloadUrl: null == downloadUrl ? _self.downloadUrl : downloadUrl // ignore: cast_nullable_to_non_nullable
as String,expiresInSeconds: null == expiresInSeconds ? _self.expiresInSeconds : expiresInSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [DocumentDownloadUrlResponse].
extension DocumentDownloadUrlResponsePatterns on DocumentDownloadUrlResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DocumentDownloadUrlResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DocumentDownloadUrlResponse value)  $default,){
final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DocumentDownloadUrlResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String downloadUrl,  int expiresInSeconds)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse() when $default != null:
return $default(_that.downloadUrl,_that.expiresInSeconds);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String downloadUrl,  int expiresInSeconds)  $default,) {final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse():
return $default(_that.downloadUrl,_that.expiresInSeconds);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String downloadUrl,  int expiresInSeconds)?  $default,) {final _that = this;
switch (_that) {
case _DocumentDownloadUrlResponse() when $default != null:
return $default(_that.downloadUrl,_that.expiresInSeconds);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DocumentDownloadUrlResponse extends DocumentDownloadUrlResponse {
  const _DocumentDownloadUrlResponse({required this.downloadUrl, required this.expiresInSeconds}): super._();
  factory _DocumentDownloadUrlResponse.fromJson(Map<String, dynamic> json) => _$DocumentDownloadUrlResponseFromJson(json);

@override final  String downloadUrl;
@override final  int expiresInSeconds;

/// Create a copy of DocumentDownloadUrlResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DocumentDownloadUrlResponseCopyWith<_DocumentDownloadUrlResponse> get copyWith => __$DocumentDownloadUrlResponseCopyWithImpl<_DocumentDownloadUrlResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DocumentDownloadUrlResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DocumentDownloadUrlResponse&&(identical(other.downloadUrl, downloadUrl) || other.downloadUrl == downloadUrl)&&(identical(other.expiresInSeconds, expiresInSeconds) || other.expiresInSeconds == expiresInSeconds));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,downloadUrl,expiresInSeconds);



}

/// @nodoc
abstract mixin class _$DocumentDownloadUrlResponseCopyWith<$Res> implements $DocumentDownloadUrlResponseCopyWith<$Res> {
  factory _$DocumentDownloadUrlResponseCopyWith(_DocumentDownloadUrlResponse value, $Res Function(_DocumentDownloadUrlResponse) _then) = __$DocumentDownloadUrlResponseCopyWithImpl;
@override @useResult
$Res call({
 String downloadUrl, int expiresInSeconds
});




}
/// @nodoc
class __$DocumentDownloadUrlResponseCopyWithImpl<$Res>
    implements _$DocumentDownloadUrlResponseCopyWith<$Res> {
  __$DocumentDownloadUrlResponseCopyWithImpl(this._self, this._then);

  final _DocumentDownloadUrlResponse _self;
  final $Res Function(_DocumentDownloadUrlResponse) _then;

/// Create a copy of DocumentDownloadUrlResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? downloadUrl = null,Object? expiresInSeconds = null,}) {
  return _then(_DocumentDownloadUrlResponse(
downloadUrl: null == downloadUrl ? _self.downloadUrl : downloadUrl // ignore: cast_nullable_to_non_nullable
as String,expiresInSeconds: null == expiresInSeconds ? _self.expiresInSeconds : expiresInSeconds // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$SeatInput {

 String get seatNumber; int get rowNumber; int get columnNumber; SeatType get seatType;
/// Create a copy of SeatInput
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatInputCopyWith<SeatInput> get copyWith => _$SeatInputCopyWithImpl<SeatInput>(this as SeatInput, _$identity);

  /// Serializes this SeatInput to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatInput&&(identical(other.seatNumber, seatNumber) || other.seatNumber == seatNumber)&&(identical(other.rowNumber, rowNumber) || other.rowNumber == rowNumber)&&(identical(other.columnNumber, columnNumber) || other.columnNumber == columnNumber)&&(identical(other.seatType, seatType) || other.seatType == seatType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,seatNumber,rowNumber,columnNumber,seatType);

@override
String toString() {
  return 'SeatInput(seatNumber: $seatNumber, rowNumber: $rowNumber, columnNumber: $columnNumber, seatType: $seatType)';
}


}

/// @nodoc
abstract mixin class $SeatInputCopyWith<$Res>  {
  factory $SeatInputCopyWith(SeatInput value, $Res Function(SeatInput) _then) = _$SeatInputCopyWithImpl;
@useResult
$Res call({
 String seatNumber, int rowNumber, int columnNumber, SeatType seatType
});




}
/// @nodoc
class _$SeatInputCopyWithImpl<$Res>
    implements $SeatInputCopyWith<$Res> {
  _$SeatInputCopyWithImpl(this._self, this._then);

  final SeatInput _self;
  final $Res Function(SeatInput) _then;

/// Create a copy of SeatInput
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? seatNumber = null,Object? rowNumber = null,Object? columnNumber = null,Object? seatType = null,}) {
  return _then(SeatInput(
seatNumber: null == seatNumber ? _self.seatNumber : seatNumber // ignore: cast_nullable_to_non_nullable
as String,rowNumber: null == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int,columnNumber: null == columnNumber ? _self.columnNumber : columnNumber // ignore: cast_nullable_to_non_nullable
as int,seatType: null == seatType ? _self.seatType : seatType // ignore: cast_nullable_to_non_nullable
as SeatType,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatInput].
extension SeatInputPatterns on SeatInput {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatInput value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatInput() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatInput value)  $default,){
final _that = this;
switch (_that) {
case _SeatInput():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatInput value)?  $default,){
final _that = this;
switch (_that) {
case _SeatInput() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatInput() when $default != null:
return $default(_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType)  $default,) {final _that = this;
switch (_that) {
case _SeatInput():
return $default(_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType)?  $default,) {final _that = this;
switch (_that) {
case _SeatInput() when $default != null:
return $default(_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeatInput implements SeatInput {
  const _SeatInput({required this.seatNumber, required this.rowNumber, required this.columnNumber, this.seatType = SeatType.standard});
  factory _SeatInput.fromJson(Map<String, dynamic> json) => _$SeatInputFromJson(json);

@override final  String seatNumber;
@override final  int rowNumber;
@override final  int columnNumber;
@override@JsonKey() final  SeatType seatType;

/// Create a copy of SeatInput
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatInputCopyWith<_SeatInput> get copyWith => __$SeatInputCopyWithImpl<_SeatInput>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeatInputToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatInput&&(identical(other.seatNumber, seatNumber) || other.seatNumber == seatNumber)&&(identical(other.rowNumber, rowNumber) || other.rowNumber == rowNumber)&&(identical(other.columnNumber, columnNumber) || other.columnNumber == columnNumber)&&(identical(other.seatType, seatType) || other.seatType == seatType));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,seatNumber,rowNumber,columnNumber,seatType);

@override
String toString() {
  return 'SeatInput(seatNumber: $seatNumber, rowNumber: $rowNumber, columnNumber: $columnNumber, seatType: $seatType)';
}


}

/// @nodoc
abstract mixin class _$SeatInputCopyWith<$Res> implements $SeatInputCopyWith<$Res> {
  factory _$SeatInputCopyWith(_SeatInput value, $Res Function(_SeatInput) _then) = __$SeatInputCopyWithImpl;
@override @useResult
$Res call({
 String seatNumber, int rowNumber, int columnNumber, SeatType seatType
});




}
/// @nodoc
class __$SeatInputCopyWithImpl<$Res>
    implements _$SeatInputCopyWith<$Res> {
  __$SeatInputCopyWithImpl(this._self, this._then);

  final _SeatInput _self;
  final $Res Function(_SeatInput) _then;

/// Create a copy of SeatInput
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? seatNumber = null,Object? rowNumber = null,Object? columnNumber = null,Object? seatType = null,}) {
  return _then(_SeatInput(
seatNumber: null == seatNumber ? _self.seatNumber : seatNumber // ignore: cast_nullable_to_non_nullable
as String,rowNumber: null == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int,columnNumber: null == columnNumber ? _self.columnNumber : columnNumber // ignore: cast_nullable_to_non_nullable
as int,seatType: null == seatType ? _self.seatType : seatType // ignore: cast_nullable_to_non_nullable
as SeatType,
  ));
}


}


/// @nodoc
mixin _$SeatLayoutRequest {

@JsonKey(includeIfNull: false) String? get name; int get rows; int get columns; List<SeatInput> get seats;
/// Create a copy of SeatLayoutRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatLayoutRequestCopyWith<SeatLayoutRequest> get copyWith => _$SeatLayoutRequestCopyWithImpl<SeatLayoutRequest>(this as SeatLayoutRequest, _$identity);

  /// Serializes this SeatLayoutRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatLayoutRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.rows, rows) || other.rows == rows)&&(identical(other.columns, columns) || other.columns == columns)&&const DeepCollectionEquality().equals(other.seats, seats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,rows,columns,const DeepCollectionEquality().hash(seats));

@override
String toString() {
  return 'SeatLayoutRequest(name: $name, rows: $rows, columns: $columns, seats: $seats)';
}


}

/// @nodoc
abstract mixin class $SeatLayoutRequestCopyWith<$Res>  {
  factory $SeatLayoutRequestCopyWith(SeatLayoutRequest value, $Res Function(SeatLayoutRequest) _then) = _$SeatLayoutRequestCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeIfNull: false) String? name, int rows, int columns, List<SeatInput> seats
});




}
/// @nodoc
class _$SeatLayoutRequestCopyWithImpl<$Res>
    implements $SeatLayoutRequestCopyWith<$Res> {
  _$SeatLayoutRequestCopyWithImpl(this._self, this._then);

  final SeatLayoutRequest _self;
  final $Res Function(SeatLayoutRequest) _then;

/// Create a copy of SeatLayoutRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? name = freezed,Object? rows = null,Object? columns = null,Object? seats = null,}) {
  return _then(SeatLayoutRequest(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as int,columns: null == columns ? _self.columns : columns // ignore: cast_nullable_to_non_nullable
as int,seats: null == seats ? _self.seats : seats // ignore: cast_nullable_to_non_nullable
as List<SeatInput>,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatLayoutRequest].
extension SeatLayoutRequestPatterns on SeatLayoutRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatLayoutRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatLayoutRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatLayoutRequest value)  $default,){
final _that = this;
switch (_that) {
case _SeatLayoutRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatLayoutRequest value)?  $default,){
final _that = this;
switch (_that) {
case _SeatLayoutRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? name,  int rows,  int columns,  List<SeatInput> seats)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatLayoutRequest() when $default != null:
return $default(_that.name,_that.rows,_that.columns,_that.seats);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeIfNull: false)  String? name,  int rows,  int columns,  List<SeatInput> seats)  $default,) {final _that = this;
switch (_that) {
case _SeatLayoutRequest():
return $default(_that.name,_that.rows,_that.columns,_that.seats);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeIfNull: false)  String? name,  int rows,  int columns,  List<SeatInput> seats)?  $default,) {final _that = this;
switch (_that) {
case _SeatLayoutRequest() when $default != null:
return $default(_that.name,_that.rows,_that.columns,_that.seats);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeatLayoutRequest implements SeatLayoutRequest {
  const _SeatLayoutRequest({@JsonKey(includeIfNull: false) this.name, required this.rows, required this.columns, required  List<SeatInput> seats}): _seats = seats;
  factory _SeatLayoutRequest.fromJson(Map<String, dynamic> json) => _$SeatLayoutRequestFromJson(json);

@override@JsonKey(includeIfNull: false) final  String? name;
@override final  int rows;
@override final  int columns;
 final  List<SeatInput> _seats;
@override List<SeatInput> get seats {
  if (_seats is EqualUnmodifiableListView) return _seats;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_seats);
}


/// Create a copy of SeatLayoutRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatLayoutRequestCopyWith<_SeatLayoutRequest> get copyWith => __$SeatLayoutRequestCopyWithImpl<_SeatLayoutRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeatLayoutRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatLayoutRequest&&(identical(other.name, name) || other.name == name)&&(identical(other.rows, rows) || other.rows == rows)&&(identical(other.columns, columns) || other.columns == columns)&&const DeepCollectionEquality().equals(other._seats, _seats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,name,rows,columns,const DeepCollectionEquality().hash(_seats));

@override
String toString() {
  return 'SeatLayoutRequest(name: $name, rows: $rows, columns: $columns, seats: $seats)';
}


}

/// @nodoc
abstract mixin class _$SeatLayoutRequestCopyWith<$Res> implements $SeatLayoutRequestCopyWith<$Res> {
  factory _$SeatLayoutRequestCopyWith(_SeatLayoutRequest value, $Res Function(_SeatLayoutRequest) _then) = __$SeatLayoutRequestCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeIfNull: false) String? name, int rows, int columns, List<SeatInput> seats
});




}
/// @nodoc
class __$SeatLayoutRequestCopyWithImpl<$Res>
    implements _$SeatLayoutRequestCopyWith<$Res> {
  __$SeatLayoutRequestCopyWithImpl(this._self, this._then);

  final _SeatLayoutRequest _self;
  final $Res Function(_SeatLayoutRequest) _then;

/// Create a copy of SeatLayoutRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? name = freezed,Object? rows = null,Object? columns = null,Object? seats = null,}) {
  return _then(_SeatLayoutRequest(
name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as int,columns: null == columns ? _self.columns : columns // ignore: cast_nullable_to_non_nullable
as int,seats: null == seats ? _self._seats : seats // ignore: cast_nullable_to_non_nullable
as List<SeatInput>,
  ));
}


}


/// @nodoc
mixin _$SeatResponse {

 String get id; String get seatNumber; int get rowNumber; int get columnNumber; SeatType get seatType; bool get isActive;
/// Create a copy of SeatResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatResponseCopyWith<SeatResponse> get copyWith => _$SeatResponseCopyWithImpl<SeatResponse>(this as SeatResponse, _$identity);

  /// Serializes this SeatResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.seatNumber, seatNumber) || other.seatNumber == seatNumber)&&(identical(other.rowNumber, rowNumber) || other.rowNumber == rowNumber)&&(identical(other.columnNumber, columnNumber) || other.columnNumber == columnNumber)&&(identical(other.seatType, seatType) || other.seatType == seatType)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,seatNumber,rowNumber,columnNumber,seatType,isActive);

@override
String toString() {
  return 'SeatResponse(id: $id, seatNumber: $seatNumber, rowNumber: $rowNumber, columnNumber: $columnNumber, seatType: $seatType, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class $SeatResponseCopyWith<$Res>  {
  factory $SeatResponseCopyWith(SeatResponse value, $Res Function(SeatResponse) _then) = _$SeatResponseCopyWithImpl;
@useResult
$Res call({
 String id, String seatNumber, int rowNumber, int columnNumber, SeatType seatType, bool isActive
});




}
/// @nodoc
class _$SeatResponseCopyWithImpl<$Res>
    implements $SeatResponseCopyWith<$Res> {
  _$SeatResponseCopyWithImpl(this._self, this._then);

  final SeatResponse _self;
  final $Res Function(SeatResponse) _then;

/// Create a copy of SeatResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? seatNumber = null,Object? rowNumber = null,Object? columnNumber = null,Object? seatType = null,Object? isActive = null,}) {
  return _then(SeatResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,seatNumber: null == seatNumber ? _self.seatNumber : seatNumber // ignore: cast_nullable_to_non_nullable
as String,rowNumber: null == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int,columnNumber: null == columnNumber ? _self.columnNumber : columnNumber // ignore: cast_nullable_to_non_nullable
as int,seatType: null == seatType ? _self.seatType : seatType // ignore: cast_nullable_to_non_nullable
as SeatType,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatResponse].
extension SeatResponsePatterns on SeatResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatResponse value)  $default,){
final _that = this;
switch (_that) {
case _SeatResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatResponse value)?  $default,){
final _that = this;
switch (_that) {
case _SeatResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatResponse() when $default != null:
return $default(_that.id,_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType,_that.isActive);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _SeatResponse():
return $default(_that.id,_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType,_that.isActive);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String seatNumber,  int rowNumber,  int columnNumber,  SeatType seatType,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _SeatResponse() when $default != null:
return $default(_that.id,_that.seatNumber,_that.rowNumber,_that.columnNumber,_that.seatType,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeatResponse implements SeatResponse {
  const _SeatResponse({required this.id, required this.seatNumber, required this.rowNumber, required this.columnNumber, required this.seatType, required this.isActive});
  factory _SeatResponse.fromJson(Map<String, dynamic> json) => _$SeatResponseFromJson(json);

@override final  String id;
@override final  String seatNumber;
@override final  int rowNumber;
@override final  int columnNumber;
@override final  SeatType seatType;
@override final  bool isActive;

/// Create a copy of SeatResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatResponseCopyWith<_SeatResponse> get copyWith => __$SeatResponseCopyWithImpl<_SeatResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeatResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.seatNumber, seatNumber) || other.seatNumber == seatNumber)&&(identical(other.rowNumber, rowNumber) || other.rowNumber == rowNumber)&&(identical(other.columnNumber, columnNumber) || other.columnNumber == columnNumber)&&(identical(other.seatType, seatType) || other.seatType == seatType)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,seatNumber,rowNumber,columnNumber,seatType,isActive);

@override
String toString() {
  return 'SeatResponse(id: $id, seatNumber: $seatNumber, rowNumber: $rowNumber, columnNumber: $columnNumber, seatType: $seatType, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$SeatResponseCopyWith<$Res> implements $SeatResponseCopyWith<$Res> {
  factory _$SeatResponseCopyWith(_SeatResponse value, $Res Function(_SeatResponse) _then) = __$SeatResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String seatNumber, int rowNumber, int columnNumber, SeatType seatType, bool isActive
});




}
/// @nodoc
class __$SeatResponseCopyWithImpl<$Res>
    implements _$SeatResponseCopyWith<$Res> {
  __$SeatResponseCopyWithImpl(this._self, this._then);

  final _SeatResponse _self;
  final $Res Function(_SeatResponse) _then;

/// Create a copy of SeatResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? seatNumber = null,Object? rowNumber = null,Object? columnNumber = null,Object? seatType = null,Object? isActive = null,}) {
  return _then(_SeatResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,seatNumber: null == seatNumber ? _self.seatNumber : seatNumber // ignore: cast_nullable_to_non_nullable
as String,rowNumber: null == rowNumber ? _self.rowNumber : rowNumber // ignore: cast_nullable_to_non_nullable
as int,columnNumber: null == columnNumber ? _self.columnNumber : columnNumber // ignore: cast_nullable_to_non_nullable
as int,seatType: null == seatType ? _self.seatType : seatType // ignore: cast_nullable_to_non_nullable
as SeatType,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$SeatLayoutResponse {

 String get id; String get vehicleId; String? get name; int get rows; int get columns; int get totalSeats; List<SeatResponse> get seats;
/// Create a copy of SeatLayoutResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SeatLayoutResponseCopyWith<SeatLayoutResponse> get copyWith => _$SeatLayoutResponseCopyWithImpl<SeatLayoutResponse>(this as SeatLayoutResponse, _$identity);

  /// Serializes this SeatLayoutResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SeatLayoutResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.name, name) || other.name == name)&&(identical(other.rows, rows) || other.rows == rows)&&(identical(other.columns, columns) || other.columns == columns)&&(identical(other.totalSeats, totalSeats) || other.totalSeats == totalSeats)&&const DeepCollectionEquality().equals(other.seats, seats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,vehicleId,name,rows,columns,totalSeats,const DeepCollectionEquality().hash(seats));

@override
String toString() {
  return 'SeatLayoutResponse(id: $id, vehicleId: $vehicleId, name: $name, rows: $rows, columns: $columns, totalSeats: $totalSeats, seats: $seats)';
}


}

/// @nodoc
abstract mixin class $SeatLayoutResponseCopyWith<$Res>  {
  factory $SeatLayoutResponseCopyWith(SeatLayoutResponse value, $Res Function(SeatLayoutResponse) _then) = _$SeatLayoutResponseCopyWithImpl;
@useResult
$Res call({
 String id, String vehicleId, String? name, int rows, int columns, int totalSeats, List<SeatResponse> seats
});




}
/// @nodoc
class _$SeatLayoutResponseCopyWithImpl<$Res>
    implements $SeatLayoutResponseCopyWith<$Res> {
  _$SeatLayoutResponseCopyWithImpl(this._self, this._then);

  final SeatLayoutResponse _self;
  final $Res Function(SeatLayoutResponse) _then;

/// Create a copy of SeatLayoutResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? vehicleId = null,Object? name = freezed,Object? rows = null,Object? columns = null,Object? totalSeats = null,Object? seats = null,}) {
  return _then(SeatLayoutResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as int,columns: null == columns ? _self.columns : columns // ignore: cast_nullable_to_non_nullable
as int,totalSeats: null == totalSeats ? _self.totalSeats : totalSeats // ignore: cast_nullable_to_non_nullable
as int,seats: null == seats ? _self.seats : seats // ignore: cast_nullable_to_non_nullable
as List<SeatResponse>,
  ));
}

}


/// Adds pattern-matching-related methods to [SeatLayoutResponse].
extension SeatLayoutResponsePatterns on SeatLayoutResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SeatLayoutResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SeatLayoutResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SeatLayoutResponse value)  $default,){
final _that = this;
switch (_that) {
case _SeatLayoutResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SeatLayoutResponse value)?  $default,){
final _that = this;
switch (_that) {
case _SeatLayoutResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String vehicleId,  String? name,  int rows,  int columns,  int totalSeats,  List<SeatResponse> seats)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SeatLayoutResponse() when $default != null:
return $default(_that.id,_that.vehicleId,_that.name,_that.rows,_that.columns,_that.totalSeats,_that.seats);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String vehicleId,  String? name,  int rows,  int columns,  int totalSeats,  List<SeatResponse> seats)  $default,) {final _that = this;
switch (_that) {
case _SeatLayoutResponse():
return $default(_that.id,_that.vehicleId,_that.name,_that.rows,_that.columns,_that.totalSeats,_that.seats);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String vehicleId,  String? name,  int rows,  int columns,  int totalSeats,  List<SeatResponse> seats)?  $default,) {final _that = this;
switch (_that) {
case _SeatLayoutResponse() when $default != null:
return $default(_that.id,_that.vehicleId,_that.name,_that.rows,_that.columns,_that.totalSeats,_that.seats);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SeatLayoutResponse implements SeatLayoutResponse {
  const _SeatLayoutResponse({required this.id, required this.vehicleId, this.name, required this.rows, required this.columns, required this.totalSeats, required  List<SeatResponse> seats}): _seats = seats;
  factory _SeatLayoutResponse.fromJson(Map<String, dynamic> json) => _$SeatLayoutResponseFromJson(json);

@override final  String id;
@override final  String vehicleId;
@override final  String? name;
@override final  int rows;
@override final  int columns;
@override final  int totalSeats;
 final  List<SeatResponse> _seats;
@override List<SeatResponse> get seats {
  if (_seats is EqualUnmodifiableListView) return _seats;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_seats);
}


/// Create a copy of SeatLayoutResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SeatLayoutResponseCopyWith<_SeatLayoutResponse> get copyWith => __$SeatLayoutResponseCopyWithImpl<_SeatLayoutResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SeatLayoutResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SeatLayoutResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.name, name) || other.name == name)&&(identical(other.rows, rows) || other.rows == rows)&&(identical(other.columns, columns) || other.columns == columns)&&(identical(other.totalSeats, totalSeats) || other.totalSeats == totalSeats)&&const DeepCollectionEquality().equals(other._seats, _seats));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,vehicleId,name,rows,columns,totalSeats,const DeepCollectionEquality().hash(_seats));

@override
String toString() {
  return 'SeatLayoutResponse(id: $id, vehicleId: $vehicleId, name: $name, rows: $rows, columns: $columns, totalSeats: $totalSeats, seats: $seats)';
}


}

/// @nodoc
abstract mixin class _$SeatLayoutResponseCopyWith<$Res> implements $SeatLayoutResponseCopyWith<$Res> {
  factory _$SeatLayoutResponseCopyWith(_SeatLayoutResponse value, $Res Function(_SeatLayoutResponse) _then) = __$SeatLayoutResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String vehicleId, String? name, int rows, int columns, int totalSeats, List<SeatResponse> seats
});




}
/// @nodoc
class __$SeatLayoutResponseCopyWithImpl<$Res>
    implements _$SeatLayoutResponseCopyWith<$Res> {
  __$SeatLayoutResponseCopyWithImpl(this._self, this._then);

  final _SeatLayoutResponse _self;
  final $Res Function(_SeatLayoutResponse) _then;

/// Create a copy of SeatLayoutResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? vehicleId = null,Object? name = freezed,Object? rows = null,Object? columns = null,Object? totalSeats = null,Object? seats = null,}) {
  return _then(_SeatLayoutResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,rows: null == rows ? _self.rows : rows // ignore: cast_nullable_to_non_nullable
as int,columns: null == columns ? _self.columns : columns // ignore: cast_nullable_to_non_nullable
as int,totalSeats: null == totalSeats ? _self.totalSeats : totalSeats // ignore: cast_nullable_to_non_nullable
as int,seats: null == seats ? _self._seats : seats // ignore: cast_nullable_to_non_nullable
as List<SeatResponse>,
  ));
}


}


/// @nodoc
mixin _$FleetDriverVehicleResponse {

 String get vehicleId; String get registrationNumber; DateTime get assignedAt;
/// Create a copy of FleetDriverVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetDriverVehicleResponseCopyWith<FleetDriverVehicleResponse> get copyWith => _$FleetDriverVehicleResponseCopyWithImpl<FleetDriverVehicleResponse>(this as FleetDriverVehicleResponse, _$identity);

  /// Serializes this FleetDriverVehicleResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetDriverVehicleResponse&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,vehicleId,registrationNumber,assignedAt);

@override
String toString() {
  return 'FleetDriverVehicleResponse(vehicleId: $vehicleId, registrationNumber: $registrationNumber, assignedAt: $assignedAt)';
}


}

/// @nodoc
abstract mixin class $FleetDriverVehicleResponseCopyWith<$Res>  {
  factory $FleetDriverVehicleResponseCopyWith(FleetDriverVehicleResponse value, $Res Function(FleetDriverVehicleResponse) _then) = _$FleetDriverVehicleResponseCopyWithImpl;
@useResult
$Res call({
 String vehicleId, String registrationNumber, DateTime assignedAt
});




}
/// @nodoc
class _$FleetDriverVehicleResponseCopyWithImpl<$Res>
    implements $FleetDriverVehicleResponseCopyWith<$Res> {
  _$FleetDriverVehicleResponseCopyWithImpl(this._self, this._then);

  final FleetDriverVehicleResponse _self;
  final $Res Function(FleetDriverVehicleResponse) _then;

/// Create a copy of FleetDriverVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? vehicleId = null,Object? registrationNumber = null,Object? assignedAt = null,}) {
  return _then(FleetDriverVehicleResponse(
vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetDriverVehicleResponse].
extension FleetDriverVehicleResponsePatterns on FleetDriverVehicleResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetDriverVehicleResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetDriverVehicleResponse value)  $default,){
final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetDriverVehicleResponse value)?  $default,){
final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String vehicleId,  String registrationNumber,  DateTime assignedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse() when $default != null:
return $default(_that.vehicleId,_that.registrationNumber,_that.assignedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String vehicleId,  String registrationNumber,  DateTime assignedAt)  $default,) {final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse():
return $default(_that.vehicleId,_that.registrationNumber,_that.assignedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String vehicleId,  String registrationNumber,  DateTime assignedAt)?  $default,) {final _that = this;
switch (_that) {
case _FleetDriverVehicleResponse() when $default != null:
return $default(_that.vehicleId,_that.registrationNumber,_that.assignedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetDriverVehicleResponse implements FleetDriverVehicleResponse {
  const _FleetDriverVehicleResponse({required this.vehicleId, required this.registrationNumber, required this.assignedAt});
  factory _FleetDriverVehicleResponse.fromJson(Map<String, dynamic> json) => _$FleetDriverVehicleResponseFromJson(json);

@override final  String vehicleId;
@override final  String registrationNumber;
@override final  DateTime assignedAt;

/// Create a copy of FleetDriverVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetDriverVehicleResponseCopyWith<_FleetDriverVehicleResponse> get copyWith => __$FleetDriverVehicleResponseCopyWithImpl<_FleetDriverVehicleResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetDriverVehicleResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetDriverVehicleResponse&&(identical(other.vehicleId, vehicleId) || other.vehicleId == vehicleId)&&(identical(other.registrationNumber, registrationNumber) || other.registrationNumber == registrationNumber)&&(identical(other.assignedAt, assignedAt) || other.assignedAt == assignedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,vehicleId,registrationNumber,assignedAt);

@override
String toString() {
  return 'FleetDriverVehicleResponse(vehicleId: $vehicleId, registrationNumber: $registrationNumber, assignedAt: $assignedAt)';
}


}

/// @nodoc
abstract mixin class _$FleetDriverVehicleResponseCopyWith<$Res> implements $FleetDriverVehicleResponseCopyWith<$Res> {
  factory _$FleetDriverVehicleResponseCopyWith(_FleetDriverVehicleResponse value, $Res Function(_FleetDriverVehicleResponse) _then) = __$FleetDriverVehicleResponseCopyWithImpl;
@override @useResult
$Res call({
 String vehicleId, String registrationNumber, DateTime assignedAt
});




}
/// @nodoc
class __$FleetDriverVehicleResponseCopyWithImpl<$Res>
    implements _$FleetDriverVehicleResponseCopyWith<$Res> {
  __$FleetDriverVehicleResponseCopyWithImpl(this._self, this._then);

  final _FleetDriverVehicleResponse _self;
  final $Res Function(_FleetDriverVehicleResponse) _then;

/// Create a copy of FleetDriverVehicleResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? vehicleId = null,Object? registrationNumber = null,Object? assignedAt = null,}) {
  return _then(_FleetDriverVehicleResponse(
vehicleId: null == vehicleId ? _self.vehicleId : vehicleId // ignore: cast_nullable_to_non_nullable
as String,registrationNumber: null == registrationNumber ? _self.registrationNumber : registrationNumber // ignore: cast_nullable_to_non_nullable
as String,assignedAt: null == assignedAt ? _self.assignedAt : assignedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$FleetDriverResponse {

 String get driverId; String? get fullName; String get phoneNumber; ApprovalStatus get approvalStatus; List<FleetDriverVehicleResponse> get vehicles;
/// Create a copy of FleetDriverResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FleetDriverResponseCopyWith<FleetDriverResponse> get copyWith => _$FleetDriverResponseCopyWithImpl<FleetDriverResponse>(this as FleetDriverResponse, _$identity);

  /// Serializes this FleetDriverResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FleetDriverResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&const DeepCollectionEquality().equals(other.vehicles, vehicles));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,fullName,phoneNumber,approvalStatus,const DeepCollectionEquality().hash(vehicles));

@override
String toString() {
  return 'FleetDriverResponse(driverId: $driverId, fullName: $fullName, phoneNumber: $phoneNumber, approvalStatus: $approvalStatus, vehicles: $vehicles)';
}


}

/// @nodoc
abstract mixin class $FleetDriverResponseCopyWith<$Res>  {
  factory $FleetDriverResponseCopyWith(FleetDriverResponse value, $Res Function(FleetDriverResponse) _then) = _$FleetDriverResponseCopyWithImpl;
@useResult
$Res call({
 String driverId, String? fullName, String phoneNumber, ApprovalStatus approvalStatus, List<FleetDriverVehicleResponse> vehicles
});




}
/// @nodoc
class _$FleetDriverResponseCopyWithImpl<$Res>
    implements $FleetDriverResponseCopyWith<$Res> {
  _$FleetDriverResponseCopyWithImpl(this._self, this._then);

  final FleetDriverResponse _self;
  final $Res Function(FleetDriverResponse) _then;

/// Create a copy of FleetDriverResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? driverId = null,Object? fullName = freezed,Object? phoneNumber = null,Object? approvalStatus = null,Object? vehicles = null,}) {
  return _then(FleetDriverResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,vehicles: null == vehicles ? _self.vehicles : vehicles // ignore: cast_nullable_to_non_nullable
as List<FleetDriverVehicleResponse>,
  ));
}

}


/// Adds pattern-matching-related methods to [FleetDriverResponse].
extension FleetDriverResponsePatterns on FleetDriverResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FleetDriverResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FleetDriverResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FleetDriverResponse value)  $default,){
final _that = this;
switch (_that) {
case _FleetDriverResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FleetDriverResponse value)?  $default,){
final _that = this;
switch (_that) {
case _FleetDriverResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus,  List<FleetDriverVehicleResponse> vehicles)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FleetDriverResponse() when $default != null:
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus,_that.vehicles);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus,  List<FleetDriverVehicleResponse> vehicles)  $default,) {final _that = this;
switch (_that) {
case _FleetDriverResponse():
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus,_that.vehicles);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus,  List<FleetDriverVehicleResponse> vehicles)?  $default,) {final _that = this;
switch (_that) {
case _FleetDriverResponse() when $default != null:
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus,_that.vehicles);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FleetDriverResponse implements FleetDriverResponse {
  const _FleetDriverResponse({required this.driverId, this.fullName, required this.phoneNumber, required this.approvalStatus, required  List<FleetDriverVehicleResponse> vehicles}): _vehicles = vehicles;
  factory _FleetDriverResponse.fromJson(Map<String, dynamic> json) => _$FleetDriverResponseFromJson(json);

@override final  String driverId;
@override final  String? fullName;
@override final  String phoneNumber;
@override final  ApprovalStatus approvalStatus;
 final  List<FleetDriverVehicleResponse> _vehicles;
@override List<FleetDriverVehicleResponse> get vehicles {
  if (_vehicles is EqualUnmodifiableListView) return _vehicles;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_vehicles);
}


/// Create a copy of FleetDriverResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FleetDriverResponseCopyWith<_FleetDriverResponse> get copyWith => __$FleetDriverResponseCopyWithImpl<_FleetDriverResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FleetDriverResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FleetDriverResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus)&&const DeepCollectionEquality().equals(other._vehicles, _vehicles));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,fullName,phoneNumber,approvalStatus,const DeepCollectionEquality().hash(_vehicles));

@override
String toString() {
  return 'FleetDriverResponse(driverId: $driverId, fullName: $fullName, phoneNumber: $phoneNumber, approvalStatus: $approvalStatus, vehicles: $vehicles)';
}


}

/// @nodoc
abstract mixin class _$FleetDriverResponseCopyWith<$Res> implements $FleetDriverResponseCopyWith<$Res> {
  factory _$FleetDriverResponseCopyWith(_FleetDriverResponse value, $Res Function(_FleetDriverResponse) _then) = __$FleetDriverResponseCopyWithImpl;
@override @useResult
$Res call({
 String driverId, String? fullName, String phoneNumber, ApprovalStatus approvalStatus, List<FleetDriverVehicleResponse> vehicles
});




}
/// @nodoc
class __$FleetDriverResponseCopyWithImpl<$Res>
    implements _$FleetDriverResponseCopyWith<$Res> {
  __$FleetDriverResponseCopyWithImpl(this._self, this._then);

  final _FleetDriverResponse _self;
  final $Res Function(_FleetDriverResponse) _then;

/// Create a copy of FleetDriverResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? driverId = null,Object? fullName = freezed,Object? phoneNumber = null,Object? approvalStatus = null,Object? vehicles = null,}) {
  return _then(_FleetDriverResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,vehicles: null == vehicles ? _self._vehicles : vehicles // ignore: cast_nullable_to_non_nullable
as List<FleetDriverVehicleResponse>,
  ));
}


}


/// @nodoc
mixin _$DriverLookupResponse {

 String get driverId; String? get fullName; String get phoneNumber; ApprovalStatus get approvalStatus;
/// Create a copy of DriverLookupResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DriverLookupResponseCopyWith<DriverLookupResponse> get copyWith => _$DriverLookupResponseCopyWithImpl<DriverLookupResponse>(this as DriverLookupResponse, _$identity);

  /// Serializes this DriverLookupResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DriverLookupResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,fullName,phoneNumber,approvalStatus);

@override
String toString() {
  return 'DriverLookupResponse(driverId: $driverId, fullName: $fullName, phoneNumber: $phoneNumber, approvalStatus: $approvalStatus)';
}


}

/// @nodoc
abstract mixin class $DriverLookupResponseCopyWith<$Res>  {
  factory $DriverLookupResponseCopyWith(DriverLookupResponse value, $Res Function(DriverLookupResponse) _then) = _$DriverLookupResponseCopyWithImpl;
@useResult
$Res call({
 String driverId, String? fullName, String phoneNumber, ApprovalStatus approvalStatus
});




}
/// @nodoc
class _$DriverLookupResponseCopyWithImpl<$Res>
    implements $DriverLookupResponseCopyWith<$Res> {
  _$DriverLookupResponseCopyWithImpl(this._self, this._then);

  final DriverLookupResponse _self;
  final $Res Function(DriverLookupResponse) _then;

/// Create a copy of DriverLookupResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? driverId = null,Object? fullName = freezed,Object? phoneNumber = null,Object? approvalStatus = null,}) {
  return _then(DriverLookupResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,
  ));
}

}


/// Adds pattern-matching-related methods to [DriverLookupResponse].
extension DriverLookupResponsePatterns on DriverLookupResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DriverLookupResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DriverLookupResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DriverLookupResponse value)  $default,){
final _that = this;
switch (_that) {
case _DriverLookupResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DriverLookupResponse value)?  $default,){
final _that = this;
switch (_that) {
case _DriverLookupResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DriverLookupResponse() when $default != null:
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus)  $default,) {final _that = this;
switch (_that) {
case _DriverLookupResponse():
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String driverId,  String? fullName,  String phoneNumber,  ApprovalStatus approvalStatus)?  $default,) {final _that = this;
switch (_that) {
case _DriverLookupResponse() when $default != null:
return $default(_that.driverId,_that.fullName,_that.phoneNumber,_that.approvalStatus);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _DriverLookupResponse implements DriverLookupResponse {
  const _DriverLookupResponse({required this.driverId, this.fullName, required this.phoneNumber, required this.approvalStatus});
  factory _DriverLookupResponse.fromJson(Map<String, dynamic> json) => _$DriverLookupResponseFromJson(json);

@override final  String driverId;
@override final  String? fullName;
@override final  String phoneNumber;
@override final  ApprovalStatus approvalStatus;

/// Create a copy of DriverLookupResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DriverLookupResponseCopyWith<_DriverLookupResponse> get copyWith => __$DriverLookupResponseCopyWithImpl<_DriverLookupResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$DriverLookupResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DriverLookupResponse&&(identical(other.driverId, driverId) || other.driverId == driverId)&&(identical(other.fullName, fullName) || other.fullName == fullName)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.approvalStatus, approvalStatus) || other.approvalStatus == approvalStatus));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,driverId,fullName,phoneNumber,approvalStatus);

@override
String toString() {
  return 'DriverLookupResponse(driverId: $driverId, fullName: $fullName, phoneNumber: $phoneNumber, approvalStatus: $approvalStatus)';
}


}

/// @nodoc
abstract mixin class _$DriverLookupResponseCopyWith<$Res> implements $DriverLookupResponseCopyWith<$Res> {
  factory _$DriverLookupResponseCopyWith(_DriverLookupResponse value, $Res Function(_DriverLookupResponse) _then) = __$DriverLookupResponseCopyWithImpl;
@override @useResult
$Res call({
 String driverId, String? fullName, String phoneNumber, ApprovalStatus approvalStatus
});




}
/// @nodoc
class __$DriverLookupResponseCopyWithImpl<$Res>
    implements _$DriverLookupResponseCopyWith<$Res> {
  __$DriverLookupResponseCopyWithImpl(this._self, this._then);

  final _DriverLookupResponse _self;
  final $Res Function(_DriverLookupResponse) _then;

/// Create a copy of DriverLookupResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? driverId = null,Object? fullName = freezed,Object? phoneNumber = null,Object? approvalStatus = null,}) {
  return _then(_DriverLookupResponse(
driverId: null == driverId ? _self.driverId : driverId // ignore: cast_nullable_to_non_nullable
as String,fullName: freezed == fullName ? _self.fullName : fullName // ignore: cast_nullable_to_non_nullable
as String?,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,approvalStatus: null == approvalStatus ? _self.approvalStatus : approvalStatus // ignore: cast_nullable_to_non_nullable
as ApprovalStatus,
  ));
}


}


/// @nodoc
mixin _$LiveTripResponse {

 String get tripId; String get routeName; String? get vehicleRegistrationNumber; String? get driverName; TripStatus get status; double? get latitude; double? get longitude;@JsonKey(fromJson: decimalOrNull) double? get heading; DateTime? get updatedAt; bool? get isStale;
/// Create a copy of LiveTripResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LiveTripResponseCopyWith<LiveTripResponse> get copyWith => _$LiveTripResponseCopyWithImpl<LiveTripResponse>(this as LiveTripResponse, _$identity);

  /// Serializes this LiveTripResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LiveTripResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.vehicleRegistrationNumber, vehicleRegistrationNumber) || other.vehicleRegistrationNumber == vehicleRegistrationNumber)&&(identical(other.driverName, driverName) || other.driverName == driverName)&&(identical(other.status, status) || other.status == status)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.heading, heading) || other.heading == heading)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.isStale, isStale) || other.isStale == isStale));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeName,vehicleRegistrationNumber,driverName,status,latitude,longitude,heading,updatedAt,isStale);

@override
String toString() {
  return 'LiveTripResponse(tripId: $tripId, routeName: $routeName, vehicleRegistrationNumber: $vehicleRegistrationNumber, driverName: $driverName, status: $status, latitude: $latitude, longitude: $longitude, heading: $heading, updatedAt: $updatedAt, isStale: $isStale)';
}


}

/// @nodoc
abstract mixin class $LiveTripResponseCopyWith<$Res>  {
  factory $LiveTripResponseCopyWith(LiveTripResponse value, $Res Function(LiveTripResponse) _then) = _$LiveTripResponseCopyWithImpl;
@useResult
$Res call({
 String tripId, String routeName, String? vehicleRegistrationNumber, String? driverName, TripStatus status, double? latitude, double? longitude,@JsonKey(fromJson: decimalOrNull) double? heading, DateTime? updatedAt, bool? isStale
});




}
/// @nodoc
class _$LiveTripResponseCopyWithImpl<$Res>
    implements $LiveTripResponseCopyWith<$Res> {
  _$LiveTripResponseCopyWithImpl(this._self, this._then);

  final LiveTripResponse _self;
  final $Res Function(LiveTripResponse) _then;

/// Create a copy of LiveTripResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tripId = null,Object? routeName = null,Object? vehicleRegistrationNumber = freezed,Object? driverName = freezed,Object? status = null,Object? latitude = freezed,Object? longitude = freezed,Object? heading = freezed,Object? updatedAt = freezed,Object? isStale = freezed,}) {
  return _then(LiveTripResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,vehicleRegistrationNumber: freezed == vehicleRegistrationNumber ? _self.vehicleRegistrationNumber : vehicleRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,driverName: freezed == driverName ? _self.driverName : driverName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,heading: freezed == heading ? _self.heading : heading // ignore: cast_nullable_to_non_nullable
as double?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,isStale: freezed == isStale ? _self.isStale : isStale // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [LiveTripResponse].
extension LiveTripResponsePatterns on LiveTripResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LiveTripResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LiveTripResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LiveTripResponse value)  $default,){
final _that = this;
switch (_that) {
case _LiveTripResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LiveTripResponse value)?  $default,){
final _that = this;
switch (_that) {
case _LiveTripResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tripId,  String routeName,  String? vehicleRegistrationNumber,  String? driverName,  TripStatus status,  double? latitude,  double? longitude, @JsonKey(fromJson: decimalOrNull)  double? heading,  DateTime? updatedAt,  bool? isStale)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LiveTripResponse() when $default != null:
return $default(_that.tripId,_that.routeName,_that.vehicleRegistrationNumber,_that.driverName,_that.status,_that.latitude,_that.longitude,_that.heading,_that.updatedAt,_that.isStale);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tripId,  String routeName,  String? vehicleRegistrationNumber,  String? driverName,  TripStatus status,  double? latitude,  double? longitude, @JsonKey(fromJson: decimalOrNull)  double? heading,  DateTime? updatedAt,  bool? isStale)  $default,) {final _that = this;
switch (_that) {
case _LiveTripResponse():
return $default(_that.tripId,_that.routeName,_that.vehicleRegistrationNumber,_that.driverName,_that.status,_that.latitude,_that.longitude,_that.heading,_that.updatedAt,_that.isStale);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tripId,  String routeName,  String? vehicleRegistrationNumber,  String? driverName,  TripStatus status,  double? latitude,  double? longitude, @JsonKey(fromJson: decimalOrNull)  double? heading,  DateTime? updatedAt,  bool? isStale)?  $default,) {final _that = this;
switch (_that) {
case _LiveTripResponse() when $default != null:
return $default(_that.tripId,_that.routeName,_that.vehicleRegistrationNumber,_that.driverName,_that.status,_that.latitude,_that.longitude,_that.heading,_that.updatedAt,_that.isStale);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _LiveTripResponse implements LiveTripResponse {
  const _LiveTripResponse({required this.tripId, required this.routeName, this.vehicleRegistrationNumber, this.driverName, required this.status, this.latitude, this.longitude, @JsonKey(fromJson: decimalOrNull) this.heading, this.updatedAt, this.isStale});
  factory _LiveTripResponse.fromJson(Map<String, dynamic> json) => _$LiveTripResponseFromJson(json);

@override final  String tripId;
@override final  String routeName;
@override final  String? vehicleRegistrationNumber;
@override final  String? driverName;
@override final  TripStatus status;
@override final  double? latitude;
@override final  double? longitude;
@override@JsonKey(fromJson: decimalOrNull) final  double? heading;
@override final  DateTime? updatedAt;
@override final  bool? isStale;

/// Create a copy of LiveTripResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LiveTripResponseCopyWith<_LiveTripResponse> get copyWith => __$LiveTripResponseCopyWithImpl<_LiveTripResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$LiveTripResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LiveTripResponse&&(identical(other.tripId, tripId) || other.tripId == tripId)&&(identical(other.routeName, routeName) || other.routeName == routeName)&&(identical(other.vehicleRegistrationNumber, vehicleRegistrationNumber) || other.vehicleRegistrationNumber == vehicleRegistrationNumber)&&(identical(other.driverName, driverName) || other.driverName == driverName)&&(identical(other.status, status) || other.status == status)&&(identical(other.latitude, latitude) || other.latitude == latitude)&&(identical(other.longitude, longitude) || other.longitude == longitude)&&(identical(other.heading, heading) || other.heading == heading)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt)&&(identical(other.isStale, isStale) || other.isStale == isStale));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tripId,routeName,vehicleRegistrationNumber,driverName,status,latitude,longitude,heading,updatedAt,isStale);

@override
String toString() {
  return 'LiveTripResponse(tripId: $tripId, routeName: $routeName, vehicleRegistrationNumber: $vehicleRegistrationNumber, driverName: $driverName, status: $status, latitude: $latitude, longitude: $longitude, heading: $heading, updatedAt: $updatedAt, isStale: $isStale)';
}


}

/// @nodoc
abstract mixin class _$LiveTripResponseCopyWith<$Res> implements $LiveTripResponseCopyWith<$Res> {
  factory _$LiveTripResponseCopyWith(_LiveTripResponse value, $Res Function(_LiveTripResponse) _then) = __$LiveTripResponseCopyWithImpl;
@override @useResult
$Res call({
 String tripId, String routeName, String? vehicleRegistrationNumber, String? driverName, TripStatus status, double? latitude, double? longitude,@JsonKey(fromJson: decimalOrNull) double? heading, DateTime? updatedAt, bool? isStale
});




}
/// @nodoc
class __$LiveTripResponseCopyWithImpl<$Res>
    implements _$LiveTripResponseCopyWith<$Res> {
  __$LiveTripResponseCopyWithImpl(this._self, this._then);

  final _LiveTripResponse _self;
  final $Res Function(_LiveTripResponse) _then;

/// Create a copy of LiveTripResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tripId = null,Object? routeName = null,Object? vehicleRegistrationNumber = freezed,Object? driverName = freezed,Object? status = null,Object? latitude = freezed,Object? longitude = freezed,Object? heading = freezed,Object? updatedAt = freezed,Object? isStale = freezed,}) {
  return _then(_LiveTripResponse(
tripId: null == tripId ? _self.tripId : tripId // ignore: cast_nullable_to_non_nullable
as String,routeName: null == routeName ? _self.routeName : routeName // ignore: cast_nullable_to_non_nullable
as String,vehicleRegistrationNumber: freezed == vehicleRegistrationNumber ? _self.vehicleRegistrationNumber : vehicleRegistrationNumber // ignore: cast_nullable_to_non_nullable
as String?,driverName: freezed == driverName ? _self.driverName : driverName // ignore: cast_nullable_to_non_nullable
as String?,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TripStatus,latitude: freezed == latitude ? _self.latitude : latitude // ignore: cast_nullable_to_non_nullable
as double?,longitude: freezed == longitude ? _self.longitude : longitude // ignore: cast_nullable_to_non_nullable
as double?,heading: freezed == heading ? _self.heading : heading // ignore: cast_nullable_to_non_nullable
as double?,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,isStale: freezed == isStale ? _self.isStale : isStale // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}

// dart format on
