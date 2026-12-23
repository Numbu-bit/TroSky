// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payment_dto.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PaymentResponse {

 String get id; String? get bookingId;@JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment) PaymentPurpose get purpose;@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel get channel;@JsonKey(unknownEnumValue: PaymentStatus.processing) PaymentStatus get status;@JsonKey(fromJson: decimalString) String get amount; String get currency;@JsonKey(fromJson: decimalString) String get refundedAmount; String? get providerReference;/// Why it failed ("Customer declined the payment prompt.").
 String? get failureReason; DateTime? get initiatedAt; DateTime? get completedAt; DateTime get createdAt;
/// Create a copy of PaymentResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentResponseCopyWith<PaymentResponse> get copyWith => _$PaymentResponseCopyWithImpl<PaymentResponse>(this as PaymentResponse, _$identity);

  /// Serializes this PaymentResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.purpose, purpose) || other.purpose == purpose)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.status, status) || other.status == status)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.refundedAmount, refundedAmount) || other.refundedAmount == refundedAmount)&&(identical(other.providerReference, providerReference) || other.providerReference == providerReference)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.initiatedAt, initiatedAt) || other.initiatedAt == initiatedAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,purpose,channel,status,amount,currency,refundedAmount,providerReference,failureReason,initiatedAt,completedAt,createdAt);



}

/// @nodoc
abstract mixin class $PaymentResponseCopyWith<$Res>  {
  factory $PaymentResponseCopyWith(PaymentResponse value, $Res Function(PaymentResponse) _then) = _$PaymentResponseCopyWithImpl;
@useResult
$Res call({
 String id, String? bookingId,@JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment) PaymentPurpose purpose,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel,@JsonKey(unknownEnumValue: PaymentStatus.processing) PaymentStatus status,@JsonKey(fromJson: decimalString) String amount, String currency,@JsonKey(fromJson: decimalString) String refundedAmount, String? providerReference, String? failureReason, DateTime? initiatedAt, DateTime? completedAt, DateTime createdAt
});




}
/// @nodoc
class _$PaymentResponseCopyWithImpl<$Res>
    implements $PaymentResponseCopyWith<$Res> {
  _$PaymentResponseCopyWithImpl(this._self, this._then);

  final PaymentResponse _self;
  final $Res Function(PaymentResponse) _then;

/// Create a copy of PaymentResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? bookingId = freezed,Object? purpose = null,Object? channel = null,Object? status = null,Object? amount = null,Object? currency = null,Object? refundedAmount = null,Object? providerReference = freezed,Object? failureReason = freezed,Object? initiatedAt = freezed,Object? completedAt = freezed,Object? createdAt = null,}) {
  return _then(PaymentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,purpose: null == purpose ? _self.purpose : purpose // ignore: cast_nullable_to_non_nullable
as PaymentPurpose,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,refundedAmount: null == refundedAmount ? _self.refundedAmount : refundedAmount // ignore: cast_nullable_to_non_nullable
as String,providerReference: freezed == providerReference ? _self.providerReference : providerReference // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,initiatedAt: freezed == initiatedAt ? _self.initiatedAt : initiatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentResponse].
extension PaymentResponsePatterns on PaymentResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentResponse value)  $default,){
final _that = this;
switch (_that) {
case _PaymentResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentResponse value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String? bookingId, @JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment)  PaymentPurpose purpose, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel, @JsonKey(unknownEnumValue: PaymentStatus.processing)  PaymentStatus status, @JsonKey(fromJson: decimalString)  String amount,  String currency, @JsonKey(fromJson: decimalString)  String refundedAmount,  String? providerReference,  String? failureReason,  DateTime? initiatedAt,  DateTime? completedAt,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentResponse() when $default != null:
return $default(_that.id,_that.bookingId,_that.purpose,_that.channel,_that.status,_that.amount,_that.currency,_that.refundedAmount,_that.providerReference,_that.failureReason,_that.initiatedAt,_that.completedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String? bookingId, @JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment)  PaymentPurpose purpose, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel, @JsonKey(unknownEnumValue: PaymentStatus.processing)  PaymentStatus status, @JsonKey(fromJson: decimalString)  String amount,  String currency, @JsonKey(fromJson: decimalString)  String refundedAmount,  String? providerReference,  String? failureReason,  DateTime? initiatedAt,  DateTime? completedAt,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _PaymentResponse():
return $default(_that.id,_that.bookingId,_that.purpose,_that.channel,_that.status,_that.amount,_that.currency,_that.refundedAmount,_that.providerReference,_that.failureReason,_that.initiatedAt,_that.completedAt,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String? bookingId, @JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment)  PaymentPurpose purpose, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel, @JsonKey(unknownEnumValue: PaymentStatus.processing)  PaymentStatus status, @JsonKey(fromJson: decimalString)  String amount,  String currency, @JsonKey(fromJson: decimalString)  String refundedAmount,  String? providerReference,  String? failureReason,  DateTime? initiatedAt,  DateTime? completedAt,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PaymentResponse() when $default != null:
return $default(_that.id,_that.bookingId,_that.purpose,_that.channel,_that.status,_that.amount,_that.currency,_that.refundedAmount,_that.providerReference,_that.failureReason,_that.initiatedAt,_that.completedAt,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentResponse implements PaymentResponse {
  const _PaymentResponse({required this.id, this.bookingId, @JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment) required this.purpose, @JsonKey(unknownEnumValue: PaymentChannel.card) required this.channel, @JsonKey(unknownEnumValue: PaymentStatus.processing) required this.status, @JsonKey(fromJson: decimalString) required this.amount, required this.currency, @JsonKey(fromJson: decimalString) required this.refundedAmount, this.providerReference, this.failureReason, this.initiatedAt, this.completedAt, required this.createdAt});
  factory _PaymentResponse.fromJson(Map<String, dynamic> json) => _$PaymentResponseFromJson(json);

@override final  String id;
@override final  String? bookingId;
@override@JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment) final  PaymentPurpose purpose;
@override@JsonKey(unknownEnumValue: PaymentChannel.card) final  PaymentChannel channel;
@override@JsonKey(unknownEnumValue: PaymentStatus.processing) final  PaymentStatus status;
@override@JsonKey(fromJson: decimalString) final  String amount;
@override final  String currency;
@override@JsonKey(fromJson: decimalString) final  String refundedAmount;
@override final  String? providerReference;
/// Why it failed ("Customer declined the payment prompt.").
@override final  String? failureReason;
@override final  DateTime? initiatedAt;
@override final  DateTime? completedAt;
@override final  DateTime createdAt;

/// Create a copy of PaymentResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentResponseCopyWith<_PaymentResponse> get copyWith => __$PaymentResponseCopyWithImpl<_PaymentResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.bookingId, bookingId) || other.bookingId == bookingId)&&(identical(other.purpose, purpose) || other.purpose == purpose)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.status, status) || other.status == status)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.refundedAmount, refundedAmount) || other.refundedAmount == refundedAmount)&&(identical(other.providerReference, providerReference) || other.providerReference == providerReference)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.initiatedAt, initiatedAt) || other.initiatedAt == initiatedAt)&&(identical(other.completedAt, completedAt) || other.completedAt == completedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,bookingId,purpose,channel,status,amount,currency,refundedAmount,providerReference,failureReason,initiatedAt,completedAt,createdAt);



}

/// @nodoc
abstract mixin class _$PaymentResponseCopyWith<$Res> implements $PaymentResponseCopyWith<$Res> {
  factory _$PaymentResponseCopyWith(_PaymentResponse value, $Res Function(_PaymentResponse) _then) = __$PaymentResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String? bookingId,@JsonKey(unknownEnumValue: PaymentPurpose.bookingPayment) PaymentPurpose purpose,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel,@JsonKey(unknownEnumValue: PaymentStatus.processing) PaymentStatus status,@JsonKey(fromJson: decimalString) String amount, String currency,@JsonKey(fromJson: decimalString) String refundedAmount, String? providerReference, String? failureReason, DateTime? initiatedAt, DateTime? completedAt, DateTime createdAt
});




}
/// @nodoc
class __$PaymentResponseCopyWithImpl<$Res>
    implements _$PaymentResponseCopyWith<$Res> {
  __$PaymentResponseCopyWithImpl(this._self, this._then);

  final _PaymentResponse _self;
  final $Res Function(_PaymentResponse) _then;

/// Create a copy of PaymentResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? bookingId = freezed,Object? purpose = null,Object? channel = null,Object? status = null,Object? amount = null,Object? currency = null,Object? refundedAmount = null,Object? providerReference = freezed,Object? failureReason = freezed,Object? initiatedAt = freezed,Object? completedAt = freezed,Object? createdAt = null,}) {
  return _then(_PaymentResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,bookingId: freezed == bookingId ? _self.bookingId : bookingId // ignore: cast_nullable_to_non_nullable
as String?,purpose: null == purpose ? _self.purpose : purpose // ignore: cast_nullable_to_non_nullable
as PaymentPurpose,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,refundedAmount: null == refundedAmount ? _self.refundedAmount : refundedAmount // ignore: cast_nullable_to_non_nullable
as String,providerReference: freezed == providerReference ? _self.providerReference : providerReference // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,initiatedAt: freezed == initiatedAt ? _self.initiatedAt : initiatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,completedAt: freezed == completedAt ? _self.completedAt : completedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$PayBookingRequest {

 String? get paymentMethodId; PaymentChannel? get channel; String? get payerPhoneNumber;
/// Create a copy of PayBookingRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PayBookingRequestCopyWith<PayBookingRequest> get copyWith => _$PayBookingRequestCopyWithImpl<PayBookingRequest>(this as PayBookingRequest, _$identity);

  /// Serializes this PayBookingRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PayBookingRequest&&(identical(other.paymentMethodId, paymentMethodId) || other.paymentMethodId == paymentMethodId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.payerPhoneNumber, payerPhoneNumber) || other.payerPhoneNumber == payerPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,paymentMethodId,channel,payerPhoneNumber);



}

/// @nodoc
abstract mixin class $PayBookingRequestCopyWith<$Res>  {
  factory $PayBookingRequestCopyWith(PayBookingRequest value, $Res Function(PayBookingRequest) _then) = _$PayBookingRequestCopyWithImpl;
@useResult
$Res call({
 String? paymentMethodId, PaymentChannel? channel, String? payerPhoneNumber
});




}
/// @nodoc
class _$PayBookingRequestCopyWithImpl<$Res>
    implements $PayBookingRequestCopyWith<$Res> {
  _$PayBookingRequestCopyWithImpl(this._self, this._then);

  final PayBookingRequest _self;
  final $Res Function(PayBookingRequest) _then;

/// Create a copy of PayBookingRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? paymentMethodId = freezed,Object? channel = freezed,Object? payerPhoneNumber = freezed,}) {
  return _then(PayBookingRequest(
paymentMethodId: freezed == paymentMethodId ? _self.paymentMethodId : paymentMethodId // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel?,payerPhoneNumber: freezed == payerPhoneNumber ? _self.payerPhoneNumber : payerPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [PayBookingRequest].
extension PayBookingRequestPatterns on PayBookingRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PayBookingRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PayBookingRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PayBookingRequest value)  $default,){
final _that = this;
switch (_that) {
case _PayBookingRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PayBookingRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PayBookingRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PayBookingRequest() when $default != null:
return $default(_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)  $default,) {final _that = this;
switch (_that) {
case _PayBookingRequest():
return $default(_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)?  $default,) {final _that = this;
switch (_that) {
case _PayBookingRequest() when $default != null:
return $default(_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PayBookingRequest implements PayBookingRequest {
  const _PayBookingRequest({this.paymentMethodId, this.channel, this.payerPhoneNumber});
  factory _PayBookingRequest.fromJson(Map<String, dynamic> json) => _$PayBookingRequestFromJson(json);

@override final  String? paymentMethodId;
@override final  PaymentChannel? channel;
@override final  String? payerPhoneNumber;

/// Create a copy of PayBookingRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PayBookingRequestCopyWith<_PayBookingRequest> get copyWith => __$PayBookingRequestCopyWithImpl<_PayBookingRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PayBookingRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PayBookingRequest&&(identical(other.paymentMethodId, paymentMethodId) || other.paymentMethodId == paymentMethodId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.payerPhoneNumber, payerPhoneNumber) || other.payerPhoneNumber == payerPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,paymentMethodId,channel,payerPhoneNumber);



}

/// @nodoc
abstract mixin class _$PayBookingRequestCopyWith<$Res> implements $PayBookingRequestCopyWith<$Res> {
  factory _$PayBookingRequestCopyWith(_PayBookingRequest value, $Res Function(_PayBookingRequest) _then) = __$PayBookingRequestCopyWithImpl;
@override @useResult
$Res call({
 String? paymentMethodId, PaymentChannel? channel, String? payerPhoneNumber
});




}
/// @nodoc
class __$PayBookingRequestCopyWithImpl<$Res>
    implements _$PayBookingRequestCopyWith<$Res> {
  __$PayBookingRequestCopyWithImpl(this._self, this._then);

  final _PayBookingRequest _self;
  final $Res Function(_PayBookingRequest) _then;

/// Create a copy of PayBookingRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? paymentMethodId = freezed,Object? channel = freezed,Object? payerPhoneNumber = freezed,}) {
  return _then(_PayBookingRequest(
paymentMethodId: freezed == paymentMethodId ? _self.paymentMethodId : paymentMethodId // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel?,payerPhoneNumber: freezed == payerPhoneNumber ? _self.payerPhoneNumber : payerPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$CashOptionResponse {

 bool get available;/// Why not (`CASH_OFF`, `CASH_TOO_MANY_SEATS`, `CASH_ALREADY_OPEN`,
/// `CASH_UNPAID_BEFORE`, `CASH_NOT_TAKEN_BY_DRIVER`,
/// `CASH_TRIP_OVER`); null when it can.
 String? get code;/// The same in words, in English. Shown only for a [code] the app
/// doesn't know.
 String? get reason;/// What the driver is handed: no discount.
@JsonKey(fromJson: decimalString) String get total;
/// Create a copy of CashOptionResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CashOptionResponseCopyWith<CashOptionResponse> get copyWith => _$CashOptionResponseCopyWithImpl<CashOptionResponse>(this as CashOptionResponse, _$identity);

  /// Serializes this CashOptionResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is CashOptionResponse&&(identical(other.available, available) || other.available == available)&&(identical(other.code, code) || other.code == code)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.total, total) || other.total == total));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,available,code,reason,total);



}

/// @nodoc
abstract mixin class $CashOptionResponseCopyWith<$Res>  {
  factory $CashOptionResponseCopyWith(CashOptionResponse value, $Res Function(CashOptionResponse) _then) = _$CashOptionResponseCopyWithImpl;
@useResult
$Res call({
 bool available, String? code, String? reason,@JsonKey(fromJson: decimalString) String total
});




}
/// @nodoc
class _$CashOptionResponseCopyWithImpl<$Res>
    implements $CashOptionResponseCopyWith<$Res> {
  _$CashOptionResponseCopyWithImpl(this._self, this._then);

  final CashOptionResponse _self;
  final $Res Function(CashOptionResponse) _then;

/// Create a copy of CashOptionResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? available = null,Object? code = freezed,Object? reason = freezed,Object? total = null,}) {
  return _then(CashOptionResponse(
available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [CashOptionResponse].
extension CashOptionResponsePatterns on CashOptionResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _CashOptionResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _CashOptionResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _CashOptionResponse value)  $default,){
final _that = this;
switch (_that) {
case _CashOptionResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _CashOptionResponse value)?  $default,){
final _that = this;
switch (_that) {
case _CashOptionResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool available,  String? code,  String? reason, @JsonKey(fromJson: decimalString)  String total)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _CashOptionResponse() when $default != null:
return $default(_that.available,_that.code,_that.reason,_that.total);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool available,  String? code,  String? reason, @JsonKey(fromJson: decimalString)  String total)  $default,) {final _that = this;
switch (_that) {
case _CashOptionResponse():
return $default(_that.available,_that.code,_that.reason,_that.total);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool available,  String? code,  String? reason, @JsonKey(fromJson: decimalString)  String total)?  $default,) {final _that = this;
switch (_that) {
case _CashOptionResponse() when $default != null:
return $default(_that.available,_that.code,_that.reason,_that.total);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _CashOptionResponse implements CashOptionResponse {
  const _CashOptionResponse({required this.available, this.code, this.reason, @JsonKey(fromJson: decimalString) required this.total});
  factory _CashOptionResponse.fromJson(Map<String, dynamic> json) => _$CashOptionResponseFromJson(json);

@override final  bool available;
/// Why not (`CASH_OFF`, `CASH_TOO_MANY_SEATS`, `CASH_ALREADY_OPEN`,
/// `CASH_UNPAID_BEFORE`, `CASH_NOT_TAKEN_BY_DRIVER`,
/// `CASH_TRIP_OVER`); null when it can.
@override final  String? code;
/// The same in words, in English. Shown only for a [code] the app
/// doesn't know.
@override final  String? reason;
/// What the driver is handed: no discount.
@override@JsonKey(fromJson: decimalString) final  String total;

/// Create a copy of CashOptionResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$CashOptionResponseCopyWith<_CashOptionResponse> get copyWith => __$CashOptionResponseCopyWithImpl<_CashOptionResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$CashOptionResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _CashOptionResponse&&(identical(other.available, available) || other.available == available)&&(identical(other.code, code) || other.code == code)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.total, total) || other.total == total));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,available,code,reason,total);



}

/// @nodoc
abstract mixin class _$CashOptionResponseCopyWith<$Res> implements $CashOptionResponseCopyWith<$Res> {
  factory _$CashOptionResponseCopyWith(_CashOptionResponse value, $Res Function(_CashOptionResponse) _then) = __$CashOptionResponseCopyWithImpl;
@override @useResult
$Res call({
 bool available, String? code, String? reason,@JsonKey(fromJson: decimalString) String total
});




}
/// @nodoc
class __$CashOptionResponseCopyWithImpl<$Res>
    implements _$CashOptionResponseCopyWith<$Res> {
  __$CashOptionResponseCopyWithImpl(this._self, this._then);

  final _CashOptionResponse _self;
  final $Res Function(_CashOptionResponse) _then;

/// Create a copy of CashOptionResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? available = null,Object? code = freezed,Object? reason = freezed,Object? total = null,}) {
  return _then(_CashOptionResponse(
available: null == available ? _self.available : available // ignore: cast_nullable_to_non_nullable
as bool,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as String?,reason: freezed == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String?,total: null == total ? _self.total : total // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PaymentOptionsResponse {

 String get currency;@JsonKey(fromJson: decimalString) String get digitalDiscount;@JsonKey(fromJson: decimalString) String get digitalTotal; CashOptionResponse get cash;
/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentOptionsResponseCopyWith<PaymentOptionsResponse> get copyWith => _$PaymentOptionsResponseCopyWithImpl<PaymentOptionsResponse>(this as PaymentOptionsResponse, _$identity);

  /// Serializes this PaymentOptionsResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentOptionsResponse&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.digitalDiscount, digitalDiscount) || other.digitalDiscount == digitalDiscount)&&(identical(other.digitalTotal, digitalTotal) || other.digitalTotal == digitalTotal)&&(identical(other.cash, cash) || other.cash == cash));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,currency,digitalDiscount,digitalTotal,cash);



}

/// @nodoc
abstract mixin class $PaymentOptionsResponseCopyWith<$Res>  {
  factory $PaymentOptionsResponseCopyWith(PaymentOptionsResponse value, $Res Function(PaymentOptionsResponse) _then) = _$PaymentOptionsResponseCopyWithImpl;
@useResult
$Res call({
 String currency,@JsonKey(fromJson: decimalString) String digitalDiscount,@JsonKey(fromJson: decimalString) String digitalTotal, CashOptionResponse cash
});


$CashOptionResponseCopyWith<$Res> get cash;

}
/// @nodoc
class _$PaymentOptionsResponseCopyWithImpl<$Res>
    implements $PaymentOptionsResponseCopyWith<$Res> {
  _$PaymentOptionsResponseCopyWithImpl(this._self, this._then);

  final PaymentOptionsResponse _self;
  final $Res Function(PaymentOptionsResponse) _then;

/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? currency = null,Object? digitalDiscount = null,Object? digitalTotal = null,Object? cash = null,}) {
  return _then(PaymentOptionsResponse(
currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,digitalDiscount: null == digitalDiscount ? _self.digitalDiscount : digitalDiscount // ignore: cast_nullable_to_non_nullable
as String,digitalTotal: null == digitalTotal ? _self.digitalTotal : digitalTotal // ignore: cast_nullable_to_non_nullable
as String,cash: null == cash ? _self.cash : cash // ignore: cast_nullable_to_non_nullable
as CashOptionResponse,
  ));
}
/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CashOptionResponseCopyWith<$Res> get cash {
  
  return $CashOptionResponseCopyWith<$Res>(_self.cash, (value) {
    return _then(_self.copyWith(cash: value));
  });
}
}


/// Adds pattern-matching-related methods to [PaymentOptionsResponse].
extension PaymentOptionsResponsePatterns on PaymentOptionsResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentOptionsResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentOptionsResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentOptionsResponse value)  $default,){
final _that = this;
switch (_that) {
case _PaymentOptionsResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentOptionsResponse value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentOptionsResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String currency, @JsonKey(fromJson: decimalString)  String digitalDiscount, @JsonKey(fromJson: decimalString)  String digitalTotal,  CashOptionResponse cash)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentOptionsResponse() when $default != null:
return $default(_that.currency,_that.digitalDiscount,_that.digitalTotal,_that.cash);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String currency, @JsonKey(fromJson: decimalString)  String digitalDiscount, @JsonKey(fromJson: decimalString)  String digitalTotal,  CashOptionResponse cash)  $default,) {final _that = this;
switch (_that) {
case _PaymentOptionsResponse():
return $default(_that.currency,_that.digitalDiscount,_that.digitalTotal,_that.cash);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String currency, @JsonKey(fromJson: decimalString)  String digitalDiscount, @JsonKey(fromJson: decimalString)  String digitalTotal,  CashOptionResponse cash)?  $default,) {final _that = this;
switch (_that) {
case _PaymentOptionsResponse() when $default != null:
return $default(_that.currency,_that.digitalDiscount,_that.digitalTotal,_that.cash);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentOptionsResponse implements PaymentOptionsResponse {
  const _PaymentOptionsResponse({required this.currency, @JsonKey(fromJson: decimalString) required this.digitalDiscount, @JsonKey(fromJson: decimalString) required this.digitalTotal, required this.cash});
  factory _PaymentOptionsResponse.fromJson(Map<String, dynamic> json) => _$PaymentOptionsResponseFromJson(json);

@override final  String currency;
@override@JsonKey(fromJson: decimalString) final  String digitalDiscount;
@override@JsonKey(fromJson: decimalString) final  String digitalTotal;
@override final  CashOptionResponse cash;

/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentOptionsResponseCopyWith<_PaymentOptionsResponse> get copyWith => __$PaymentOptionsResponseCopyWithImpl<_PaymentOptionsResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentOptionsResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentOptionsResponse&&(identical(other.currency, currency) || other.currency == currency)&&(identical(other.digitalDiscount, digitalDiscount) || other.digitalDiscount == digitalDiscount)&&(identical(other.digitalTotal, digitalTotal) || other.digitalTotal == digitalTotal)&&(identical(other.cash, cash) || other.cash == cash));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,currency,digitalDiscount,digitalTotal,cash);



}

/// @nodoc
abstract mixin class _$PaymentOptionsResponseCopyWith<$Res> implements $PaymentOptionsResponseCopyWith<$Res> {
  factory _$PaymentOptionsResponseCopyWith(_PaymentOptionsResponse value, $Res Function(_PaymentOptionsResponse) _then) = __$PaymentOptionsResponseCopyWithImpl;
@override @useResult
$Res call({
 String currency,@JsonKey(fromJson: decimalString) String digitalDiscount,@JsonKey(fromJson: decimalString) String digitalTotal, CashOptionResponse cash
});


@override $CashOptionResponseCopyWith<$Res> get cash;

}
/// @nodoc
class __$PaymentOptionsResponseCopyWithImpl<$Res>
    implements _$PaymentOptionsResponseCopyWith<$Res> {
  __$PaymentOptionsResponseCopyWithImpl(this._self, this._then);

  final _PaymentOptionsResponse _self;
  final $Res Function(_PaymentOptionsResponse) _then;

/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? currency = null,Object? digitalDiscount = null,Object? digitalTotal = null,Object? cash = null,}) {
  return _then(_PaymentOptionsResponse(
currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,digitalDiscount: null == digitalDiscount ? _self.digitalDiscount : digitalDiscount // ignore: cast_nullable_to_non_nullable
as String,digitalTotal: null == digitalTotal ? _self.digitalTotal : digitalTotal // ignore: cast_nullable_to_non_nullable
as String,cash: null == cash ? _self.cash : cash // ignore: cast_nullable_to_non_nullable
as CashOptionResponse,
  ));
}

/// Create a copy of PaymentOptionsResponse
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$CashOptionResponseCopyWith<$Res> get cash {
  
  return $CashOptionResponseCopyWith<$Res>(_self.cash, (value) {
    return _then(_self.copyWith(cash: value));
  });
}
}


/// @nodoc
mixin _$WalletTopupRequest {

 String get amount; String? get paymentMethodId; PaymentChannel? get channel; String? get payerPhoneNumber;
/// Create a copy of WalletTopupRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletTopupRequestCopyWith<WalletTopupRequest> get copyWith => _$WalletTopupRequestCopyWithImpl<WalletTopupRequest>(this as WalletTopupRequest, _$identity);

  /// Serializes this WalletTopupRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletTopupRequest&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.paymentMethodId, paymentMethodId) || other.paymentMethodId == paymentMethodId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.payerPhoneNumber, payerPhoneNumber) || other.payerPhoneNumber == payerPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,amount,paymentMethodId,channel,payerPhoneNumber);



}

/// @nodoc
abstract mixin class $WalletTopupRequestCopyWith<$Res>  {
  factory $WalletTopupRequestCopyWith(WalletTopupRequest value, $Res Function(WalletTopupRequest) _then) = _$WalletTopupRequestCopyWithImpl;
@useResult
$Res call({
 String amount, String? paymentMethodId, PaymentChannel? channel, String? payerPhoneNumber
});




}
/// @nodoc
class _$WalletTopupRequestCopyWithImpl<$Res>
    implements $WalletTopupRequestCopyWith<$Res> {
  _$WalletTopupRequestCopyWithImpl(this._self, this._then);

  final WalletTopupRequest _self;
  final $Res Function(WalletTopupRequest) _then;

/// Create a copy of WalletTopupRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? amount = null,Object? paymentMethodId = freezed,Object? channel = freezed,Object? payerPhoneNumber = freezed,}) {
  return _then(WalletTopupRequest(
amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,paymentMethodId: freezed == paymentMethodId ? _self.paymentMethodId : paymentMethodId // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel?,payerPhoneNumber: freezed == payerPhoneNumber ? _self.payerPhoneNumber : payerPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletTopupRequest].
extension WalletTopupRequestPatterns on WalletTopupRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletTopupRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletTopupRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletTopupRequest value)  $default,){
final _that = this;
switch (_that) {
case _WalletTopupRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletTopupRequest value)?  $default,){
final _that = this;
switch (_that) {
case _WalletTopupRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String amount,  String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletTopupRequest() when $default != null:
return $default(_that.amount,_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String amount,  String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)  $default,) {final _that = this;
switch (_that) {
case _WalletTopupRequest():
return $default(_that.amount,_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String amount,  String? paymentMethodId,  PaymentChannel? channel,  String? payerPhoneNumber)?  $default,) {final _that = this;
switch (_that) {
case _WalletTopupRequest() when $default != null:
return $default(_that.amount,_that.paymentMethodId,_that.channel,_that.payerPhoneNumber);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletTopupRequest implements WalletTopupRequest {
  const _WalletTopupRequest({required this.amount, this.paymentMethodId, this.channel, this.payerPhoneNumber});
  factory _WalletTopupRequest.fromJson(Map<String, dynamic> json) => _$WalletTopupRequestFromJson(json);

@override final  String amount;
@override final  String? paymentMethodId;
@override final  PaymentChannel? channel;
@override final  String? payerPhoneNumber;

/// Create a copy of WalletTopupRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletTopupRequestCopyWith<_WalletTopupRequest> get copyWith => __$WalletTopupRequestCopyWithImpl<_WalletTopupRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletTopupRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletTopupRequest&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.paymentMethodId, paymentMethodId) || other.paymentMethodId == paymentMethodId)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.payerPhoneNumber, payerPhoneNumber) || other.payerPhoneNumber == payerPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,amount,paymentMethodId,channel,payerPhoneNumber);



}

/// @nodoc
abstract mixin class _$WalletTopupRequestCopyWith<$Res> implements $WalletTopupRequestCopyWith<$Res> {
  factory _$WalletTopupRequestCopyWith(_WalletTopupRequest value, $Res Function(_WalletTopupRequest) _then) = __$WalletTopupRequestCopyWithImpl;
@override @useResult
$Res call({
 String amount, String? paymentMethodId, PaymentChannel? channel, String? payerPhoneNumber
});




}
/// @nodoc
class __$WalletTopupRequestCopyWithImpl<$Res>
    implements _$WalletTopupRequestCopyWith<$Res> {
  __$WalletTopupRequestCopyWithImpl(this._self, this._then);

  final _WalletTopupRequest _self;
  final $Res Function(_WalletTopupRequest) _then;

/// Create a copy of WalletTopupRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? amount = null,Object? paymentMethodId = freezed,Object? channel = freezed,Object? payerPhoneNumber = freezed,}) {
  return _then(_WalletTopupRequest(
amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,paymentMethodId: freezed == paymentMethodId ? _self.paymentMethodId : paymentMethodId // ignore: cast_nullable_to_non_nullable
as String?,channel: freezed == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel?,payerPhoneNumber: freezed == payerPhoneNumber ? _self.payerPhoneNumber : payerPhoneNumber // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}


/// @nodoc
mixin _$WalletResponse {

@JsonKey(fromJson: decimalString) String get balance; String get currency;
/// Create a copy of WalletResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletResponseCopyWith<WalletResponse> get copyWith => _$WalletResponseCopyWithImpl<WalletResponse>(this as WalletResponse, _$identity);

  /// Serializes this WalletResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletResponse&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,balance,currency);



}

/// @nodoc
abstract mixin class $WalletResponseCopyWith<$Res>  {
  factory $WalletResponseCopyWith(WalletResponse value, $Res Function(WalletResponse) _then) = _$WalletResponseCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: decimalString) String balance, String currency
});




}
/// @nodoc
class _$WalletResponseCopyWithImpl<$Res>
    implements $WalletResponseCopyWith<$Res> {
  _$WalletResponseCopyWithImpl(this._self, this._then);

  final WalletResponse _self;
  final $Res Function(WalletResponse) _then;

/// Create a copy of WalletResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? balance = null,Object? currency = null,}) {
  return _then(WalletResponse(
balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletResponse].
extension WalletResponsePatterns on WalletResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletResponse value)  $default,){
final _that = this;
switch (_that) {
case _WalletResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletResponse value)?  $default,){
final _that = this;
switch (_that) {
case _WalletResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: decimalString)  String balance,  String currency)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletResponse() when $default != null:
return $default(_that.balance,_that.currency);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: decimalString)  String balance,  String currency)  $default,) {final _that = this;
switch (_that) {
case _WalletResponse():
return $default(_that.balance,_that.currency);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: decimalString)  String balance,  String currency)?  $default,) {final _that = this;
switch (_that) {
case _WalletResponse() when $default != null:
return $default(_that.balance,_that.currency);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletResponse implements WalletResponse {
  const _WalletResponse({@JsonKey(fromJson: decimalString) required this.balance, required this.currency});
  factory _WalletResponse.fromJson(Map<String, dynamic> json) => _$WalletResponseFromJson(json);

@override@JsonKey(fromJson: decimalString) final  String balance;
@override final  String currency;

/// Create a copy of WalletResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletResponseCopyWith<_WalletResponse> get copyWith => __$WalletResponseCopyWithImpl<_WalletResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletResponse&&(identical(other.balance, balance) || other.balance == balance)&&(identical(other.currency, currency) || other.currency == currency));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,balance,currency);



}

/// @nodoc
abstract mixin class _$WalletResponseCopyWith<$Res> implements $WalletResponseCopyWith<$Res> {
  factory _$WalletResponseCopyWith(_WalletResponse value, $Res Function(_WalletResponse) _then) = __$WalletResponseCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: decimalString) String balance, String currency
});




}
/// @nodoc
class __$WalletResponseCopyWithImpl<$Res>
    implements _$WalletResponseCopyWith<$Res> {
  __$WalletResponseCopyWithImpl(this._self, this._then);

  final _WalletResponse _self;
  final $Res Function(_WalletResponse) _then;

/// Create a copy of WalletResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? balance = null,Object? currency = null,}) {
  return _then(_WalletResponse(
balance: null == balance ? _self.balance : balance // ignore: cast_nullable_to_non_nullable
as String,currency: null == currency ? _self.currency : currency // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PaymentMethodResponse {

 String get id;@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel get channel;/// "+23324•••4567".
 String get maskedNumber; String? get label; bool get isDefault; DateTime get createdAt;
/// Create a copy of PaymentMethodResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentMethodResponseCopyWith<PaymentMethodResponse> get copyWith => _$PaymentMethodResponseCopyWithImpl<PaymentMethodResponse>(this as PaymentMethodResponse, _$identity);

  /// Serializes this PaymentMethodResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentMethodResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedNumber, maskedNumber) || other.maskedNumber == maskedNumber)&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,channel,maskedNumber,label,isDefault,createdAt);



}

/// @nodoc
abstract mixin class $PaymentMethodResponseCopyWith<$Res>  {
  factory $PaymentMethodResponseCopyWith(PaymentMethodResponse value, $Res Function(PaymentMethodResponse) _then) = _$PaymentMethodResponseCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, String maskedNumber, String? label, bool isDefault, DateTime createdAt
});




}
/// @nodoc
class _$PaymentMethodResponseCopyWithImpl<$Res>
    implements $PaymentMethodResponseCopyWith<$Res> {
  _$PaymentMethodResponseCopyWithImpl(this._self, this._then);

  final PaymentMethodResponse _self;
  final $Res Function(PaymentMethodResponse) _then;

/// Create a copy of PaymentMethodResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? channel = null,Object? maskedNumber = null,Object? label = freezed,Object? isDefault = null,Object? createdAt = null,}) {
  return _then(PaymentMethodResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,maskedNumber: null == maskedNumber ? _self.maskedNumber : maskedNumber // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentMethodResponse].
extension PaymentMethodResponsePatterns on PaymentMethodResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentMethodResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentMethodResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentMethodResponse value)  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentMethodResponse value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String maskedNumber,  String? label,  bool isDefault,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentMethodResponse() when $default != null:
return $default(_that.id,_that.channel,_that.maskedNumber,_that.label,_that.isDefault,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String maskedNumber,  String? label,  bool isDefault,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodResponse():
return $default(_that.id,_that.channel,_that.maskedNumber,_that.label,_that.isDefault,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String maskedNumber,  String? label,  bool isDefault,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodResponse() when $default != null:
return $default(_that.id,_that.channel,_that.maskedNumber,_that.label,_that.isDefault,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentMethodResponse implements PaymentMethodResponse {
  const _PaymentMethodResponse({required this.id, @JsonKey(unknownEnumValue: PaymentChannel.card) required this.channel, required this.maskedNumber, this.label, required this.isDefault, required this.createdAt});
  factory _PaymentMethodResponse.fromJson(Map<String, dynamic> json) => _$PaymentMethodResponseFromJson(json);

@override final  String id;
@override@JsonKey(unknownEnumValue: PaymentChannel.card) final  PaymentChannel channel;
/// "+23324•••4567".
@override final  String maskedNumber;
@override final  String? label;
@override final  bool isDefault;
@override final  DateTime createdAt;

/// Create a copy of PaymentMethodResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentMethodResponseCopyWith<_PaymentMethodResponse> get copyWith => __$PaymentMethodResponseCopyWithImpl<_PaymentMethodResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentMethodResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentMethodResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.maskedNumber, maskedNumber) || other.maskedNumber == maskedNumber)&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,channel,maskedNumber,label,isDefault,createdAt);



}

/// @nodoc
abstract mixin class _$PaymentMethodResponseCopyWith<$Res> implements $PaymentMethodResponseCopyWith<$Res> {
  factory _$PaymentMethodResponseCopyWith(_PaymentMethodResponse value, $Res Function(_PaymentMethodResponse) _then) = __$PaymentMethodResponseCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, String maskedNumber, String? label, bool isDefault, DateTime createdAt
});




}
/// @nodoc
class __$PaymentMethodResponseCopyWithImpl<$Res>
    implements _$PaymentMethodResponseCopyWith<$Res> {
  __$PaymentMethodResponseCopyWithImpl(this._self, this._then);

  final _PaymentMethodResponse _self;
  final $Res Function(_PaymentMethodResponse) _then;

/// Create a copy of PaymentMethodResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? channel = null,Object? maskedNumber = null,Object? label = freezed,Object? isDefault = null,Object? createdAt = null,}) {
  return _then(_PaymentMethodResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,maskedNumber: null == maskedNumber ? _self.maskedNumber : maskedNumber // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$PaymentMethodCreateRequest {

 PaymentChannel get channel; String get phoneNumber; String? get label; bool get isDefault;
/// Create a copy of PaymentMethodCreateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentMethodCreateRequestCopyWith<PaymentMethodCreateRequest> get copyWith => _$PaymentMethodCreateRequestCopyWithImpl<PaymentMethodCreateRequest>(this as PaymentMethodCreateRequest, _$identity);

  /// Serializes this PaymentMethodCreateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentMethodCreateRequest&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,phoneNumber,label,isDefault);



}

/// @nodoc
abstract mixin class $PaymentMethodCreateRequestCopyWith<$Res>  {
  factory $PaymentMethodCreateRequestCopyWith(PaymentMethodCreateRequest value, $Res Function(PaymentMethodCreateRequest) _then) = _$PaymentMethodCreateRequestCopyWithImpl;
@useResult
$Res call({
 PaymentChannel channel, String phoneNumber, String? label, bool isDefault
});




}
/// @nodoc
class _$PaymentMethodCreateRequestCopyWithImpl<$Res>
    implements $PaymentMethodCreateRequestCopyWith<$Res> {
  _$PaymentMethodCreateRequestCopyWithImpl(this._self, this._then);

  final PaymentMethodCreateRequest _self;
  final $Res Function(PaymentMethodCreateRequest) _then;

/// Create a copy of PaymentMethodCreateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? channel = null,Object? phoneNumber = null,Object? label = freezed,Object? isDefault = null,}) {
  return _then(PaymentMethodCreateRequest(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentMethodCreateRequest].
extension PaymentMethodCreateRequestPatterns on PaymentMethodCreateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentMethodCreateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentMethodCreateRequest value)  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentMethodCreateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PaymentChannel channel,  String phoneNumber,  String? label,  bool isDefault)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest() when $default != null:
return $default(_that.channel,_that.phoneNumber,_that.label,_that.isDefault);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PaymentChannel channel,  String phoneNumber,  String? label,  bool isDefault)  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest():
return $default(_that.channel,_that.phoneNumber,_that.label,_that.isDefault);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PaymentChannel channel,  String phoneNumber,  String? label,  bool isDefault)?  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodCreateRequest() when $default != null:
return $default(_that.channel,_that.phoneNumber,_that.label,_that.isDefault);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentMethodCreateRequest implements PaymentMethodCreateRequest {
  const _PaymentMethodCreateRequest({required this.channel, required this.phoneNumber, this.label, this.isDefault = false});
  factory _PaymentMethodCreateRequest.fromJson(Map<String, dynamic> json) => _$PaymentMethodCreateRequestFromJson(json);

@override final  PaymentChannel channel;
@override final  String phoneNumber;
@override final  String? label;
@override@JsonKey() final  bool isDefault;

/// Create a copy of PaymentMethodCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentMethodCreateRequestCopyWith<_PaymentMethodCreateRequest> get copyWith => __$PaymentMethodCreateRequestCopyWithImpl<_PaymentMethodCreateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentMethodCreateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentMethodCreateRequest&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.phoneNumber, phoneNumber) || other.phoneNumber == phoneNumber)&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,channel,phoneNumber,label,isDefault);



}

/// @nodoc
abstract mixin class _$PaymentMethodCreateRequestCopyWith<$Res> implements $PaymentMethodCreateRequestCopyWith<$Res> {
  factory _$PaymentMethodCreateRequestCopyWith(_PaymentMethodCreateRequest value, $Res Function(_PaymentMethodCreateRequest) _then) = __$PaymentMethodCreateRequestCopyWithImpl;
@override @useResult
$Res call({
 PaymentChannel channel, String phoneNumber, String? label, bool isDefault
});




}
/// @nodoc
class __$PaymentMethodCreateRequestCopyWithImpl<$Res>
    implements _$PaymentMethodCreateRequestCopyWith<$Res> {
  __$PaymentMethodCreateRequestCopyWithImpl(this._self, this._then);

  final _PaymentMethodCreateRequest _self;
  final $Res Function(_PaymentMethodCreateRequest) _then;

/// Create a copy of PaymentMethodCreateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? channel = null,Object? phoneNumber = null,Object? label = freezed,Object? isDefault = null,}) {
  return _then(_PaymentMethodCreateRequest(
channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,phoneNumber: null == phoneNumber ? _self.phoneNumber : phoneNumber // ignore: cast_nullable_to_non_nullable
as String,label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: null == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$PaymentMethodUpdateRequest {

 String? get label; bool? get isDefault;
/// Create a copy of PaymentMethodUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentMethodUpdateRequestCopyWith<PaymentMethodUpdateRequest> get copyWith => _$PaymentMethodUpdateRequestCopyWithImpl<PaymentMethodUpdateRequest>(this as PaymentMethodUpdateRequest, _$identity);

  /// Serializes this PaymentMethodUpdateRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentMethodUpdateRequest&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,isDefault);



}

/// @nodoc
abstract mixin class $PaymentMethodUpdateRequestCopyWith<$Res>  {
  factory $PaymentMethodUpdateRequestCopyWith(PaymentMethodUpdateRequest value, $Res Function(PaymentMethodUpdateRequest) _then) = _$PaymentMethodUpdateRequestCopyWithImpl;
@useResult
$Res call({
 String? label, bool? isDefault
});




}
/// @nodoc
class _$PaymentMethodUpdateRequestCopyWithImpl<$Res>
    implements $PaymentMethodUpdateRequestCopyWith<$Res> {
  _$PaymentMethodUpdateRequestCopyWithImpl(this._self, this._then);

  final PaymentMethodUpdateRequest _self;
  final $Res Function(PaymentMethodUpdateRequest) _then;

/// Create a copy of PaymentMethodUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? label = freezed,Object? isDefault = freezed,}) {
  return _then(PaymentMethodUpdateRequest(
label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: freezed == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentMethodUpdateRequest].
extension PaymentMethodUpdateRequestPatterns on PaymentMethodUpdateRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentMethodUpdateRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentMethodUpdateRequest value)  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentMethodUpdateRequest value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String? label,  bool? isDefault)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest() when $default != null:
return $default(_that.label,_that.isDefault);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String? label,  bool? isDefault)  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest():
return $default(_that.label,_that.isDefault);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String? label,  bool? isDefault)?  $default,) {final _that = this;
switch (_that) {
case _PaymentMethodUpdateRequest() when $default != null:
return $default(_that.label,_that.isDefault);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentMethodUpdateRequest implements PaymentMethodUpdateRequest {
  const _PaymentMethodUpdateRequest({this.label, this.isDefault});
  factory _PaymentMethodUpdateRequest.fromJson(Map<String, dynamic> json) => _$PaymentMethodUpdateRequestFromJson(json);

@override final  String? label;
@override final  bool? isDefault;

/// Create a copy of PaymentMethodUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentMethodUpdateRequestCopyWith<_PaymentMethodUpdateRequest> get copyWith => __$PaymentMethodUpdateRequestCopyWithImpl<_PaymentMethodUpdateRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentMethodUpdateRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentMethodUpdateRequest&&(identical(other.label, label) || other.label == label)&&(identical(other.isDefault, isDefault) || other.isDefault == isDefault));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,label,isDefault);



}

/// @nodoc
abstract mixin class _$PaymentMethodUpdateRequestCopyWith<$Res> implements $PaymentMethodUpdateRequestCopyWith<$Res> {
  factory _$PaymentMethodUpdateRequestCopyWith(_PaymentMethodUpdateRequest value, $Res Function(_PaymentMethodUpdateRequest) _then) = __$PaymentMethodUpdateRequestCopyWithImpl;
@override @useResult
$Res call({
 String? label, bool? isDefault
});




}
/// @nodoc
class __$PaymentMethodUpdateRequestCopyWithImpl<$Res>
    implements _$PaymentMethodUpdateRequestCopyWith<$Res> {
  __$PaymentMethodUpdateRequestCopyWithImpl(this._self, this._then);

  final _PaymentMethodUpdateRequest _self;
  final $Res Function(_PaymentMethodUpdateRequest) _then;

/// Create a copy of PaymentMethodUpdateRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? label = freezed,Object? isDefault = freezed,}) {
  return _then(_PaymentMethodUpdateRequest(
label: freezed == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String?,isDefault: freezed == isDefault ? _self.isDefault : isDefault // ignore: cast_nullable_to_non_nullable
as bool?,
  ));
}


}


/// @nodoc
mixin _$WalletTransactionResponse {

 String get id;@JsonKey(unknownEnumValue: WalletEntryType.debit) WalletEntryType get entryType;@JsonKey(fromJson: decimalString) String get amount;@JsonKey(fromJson: decimalString) String get balanceAfter;@JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment) WalletReferenceType get referenceType;/// Points to the booking for `tripEarning` and `cashCollected`, to the
/// payment for `bookingPayment`, to the refund request for `refund`, to the withdrawal
/// for `withdrawal`.
 String? get referenceId; String get description; DateTime get createdAt;
/// Create a copy of WalletTransactionResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WalletTransactionResponseCopyWith<WalletTransactionResponse> get copyWith => _$WalletTransactionResponseCopyWithImpl<WalletTransactionResponse>(this as WalletTransactionResponse, _$identity);

  /// Serializes this WalletTransactionResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WalletTransactionResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.entryType, entryType) || other.entryType == entryType)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.balanceAfter, balanceAfter) || other.balanceAfter == balanceAfter)&&(identical(other.referenceType, referenceType) || other.referenceType == referenceType)&&(identical(other.referenceId, referenceId) || other.referenceId == referenceId)&&(identical(other.description, description) || other.description == description)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entryType,amount,balanceAfter,referenceType,referenceId,description,createdAt);



}

/// @nodoc
abstract mixin class $WalletTransactionResponseCopyWith<$Res>  {
  factory $WalletTransactionResponseCopyWith(WalletTransactionResponse value, $Res Function(WalletTransactionResponse) _then) = _$WalletTransactionResponseCopyWithImpl;
@useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: WalletEntryType.debit) WalletEntryType entryType,@JsonKey(fromJson: decimalString) String amount,@JsonKey(fromJson: decimalString) String balanceAfter,@JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment) WalletReferenceType referenceType, String? referenceId, String description, DateTime createdAt
});




}
/// @nodoc
class _$WalletTransactionResponseCopyWithImpl<$Res>
    implements $WalletTransactionResponseCopyWith<$Res> {
  _$WalletTransactionResponseCopyWithImpl(this._self, this._then);

  final WalletTransactionResponse _self;
  final $Res Function(WalletTransactionResponse) _then;

/// Create a copy of WalletTransactionResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? entryType = null,Object? amount = null,Object? balanceAfter = null,Object? referenceType = null,Object? referenceId = freezed,Object? description = null,Object? createdAt = null,}) {
  return _then(WalletTransactionResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entryType: null == entryType ? _self.entryType : entryType // ignore: cast_nullable_to_non_nullable
as WalletEntryType,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,balanceAfter: null == balanceAfter ? _self.balanceAfter : balanceAfter // ignore: cast_nullable_to_non_nullable
as String,referenceType: null == referenceType ? _self.referenceType : referenceType // ignore: cast_nullable_to_non_nullable
as WalletReferenceType,referenceId: freezed == referenceId ? _self.referenceId : referenceId // ignore: cast_nullable_to_non_nullable
as String?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WalletTransactionResponse].
extension WalletTransactionResponsePatterns on WalletTransactionResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WalletTransactionResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WalletTransactionResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WalletTransactionResponse value)  $default,){
final _that = this;
switch (_that) {
case _WalletTransactionResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WalletTransactionResponse value)?  $default,){
final _that = this;
switch (_that) {
case _WalletTransactionResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id, @JsonKey(unknownEnumValue: WalletEntryType.debit)  WalletEntryType entryType, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(fromJson: decimalString)  String balanceAfter, @JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment)  WalletReferenceType referenceType,  String? referenceId,  String description,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WalletTransactionResponse() when $default != null:
return $default(_that.id,_that.entryType,_that.amount,_that.balanceAfter,_that.referenceType,_that.referenceId,_that.description,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id, @JsonKey(unknownEnumValue: WalletEntryType.debit)  WalletEntryType entryType, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(fromJson: decimalString)  String balanceAfter, @JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment)  WalletReferenceType referenceType,  String? referenceId,  String description,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _WalletTransactionResponse():
return $default(_that.id,_that.entryType,_that.amount,_that.balanceAfter,_that.referenceType,_that.referenceId,_that.description,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id, @JsonKey(unknownEnumValue: WalletEntryType.debit)  WalletEntryType entryType, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(fromJson: decimalString)  String balanceAfter, @JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment)  WalletReferenceType referenceType,  String? referenceId,  String description,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _WalletTransactionResponse() when $default != null:
return $default(_that.id,_that.entryType,_that.amount,_that.balanceAfter,_that.referenceType,_that.referenceId,_that.description,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WalletTransactionResponse implements WalletTransactionResponse {
  const _WalletTransactionResponse({required this.id, @JsonKey(unknownEnumValue: WalletEntryType.debit) required this.entryType, @JsonKey(fromJson: decimalString) required this.amount, @JsonKey(fromJson: decimalString) required this.balanceAfter, @JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment) required this.referenceType, this.referenceId, required this.description, required this.createdAt});
  factory _WalletTransactionResponse.fromJson(Map<String, dynamic> json) => _$WalletTransactionResponseFromJson(json);

@override final  String id;
@override@JsonKey(unknownEnumValue: WalletEntryType.debit) final  WalletEntryType entryType;
@override@JsonKey(fromJson: decimalString) final  String amount;
@override@JsonKey(fromJson: decimalString) final  String balanceAfter;
@override@JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment) final  WalletReferenceType referenceType;
/// Points to the booking for `tripEarning` and `cashCollected`, to the
/// payment for `bookingPayment`, to the refund request for `refund`, to the withdrawal
/// for `withdrawal`.
@override final  String? referenceId;
@override final  String description;
@override final  DateTime createdAt;

/// Create a copy of WalletTransactionResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WalletTransactionResponseCopyWith<_WalletTransactionResponse> get copyWith => __$WalletTransactionResponseCopyWithImpl<_WalletTransactionResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WalletTransactionResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WalletTransactionResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.entryType, entryType) || other.entryType == entryType)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.balanceAfter, balanceAfter) || other.balanceAfter == balanceAfter)&&(identical(other.referenceType, referenceType) || other.referenceType == referenceType)&&(identical(other.referenceId, referenceId) || other.referenceId == referenceId)&&(identical(other.description, description) || other.description == description)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,entryType,amount,balanceAfter,referenceType,referenceId,description,createdAt);



}

/// @nodoc
abstract mixin class _$WalletTransactionResponseCopyWith<$Res> implements $WalletTransactionResponseCopyWith<$Res> {
  factory _$WalletTransactionResponseCopyWith(_WalletTransactionResponse value, $Res Function(_WalletTransactionResponse) _then) = __$WalletTransactionResponseCopyWithImpl;
@override @useResult
$Res call({
 String id,@JsonKey(unknownEnumValue: WalletEntryType.debit) WalletEntryType entryType,@JsonKey(fromJson: decimalString) String amount,@JsonKey(fromJson: decimalString) String balanceAfter,@JsonKey(unknownEnumValue: WalletReferenceType.adminAdjustment) WalletReferenceType referenceType, String? referenceId, String description, DateTime createdAt
});




}
/// @nodoc
class __$WalletTransactionResponseCopyWithImpl<$Res>
    implements _$WalletTransactionResponseCopyWith<$Res> {
  __$WalletTransactionResponseCopyWithImpl(this._self, this._then);

  final _WalletTransactionResponse _self;
  final $Res Function(_WalletTransactionResponse) _then;

/// Create a copy of WalletTransactionResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? entryType = null,Object? amount = null,Object? balanceAfter = null,Object? referenceType = null,Object? referenceId = freezed,Object? description = null,Object? createdAt = null,}) {
  return _then(_WalletTransactionResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,entryType: null == entryType ? _self.entryType : entryType // ignore: cast_nullable_to_non_nullable
as WalletEntryType,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,balanceAfter: null == balanceAfter ? _self.balanceAfter : balanceAfter // ignore: cast_nullable_to_non_nullable
as String,referenceType: null == referenceType ? _self.referenceType : referenceType // ignore: cast_nullable_to_non_nullable
as WalletReferenceType,referenceId: freezed == referenceId ? _self.referenceId : referenceId // ignore: cast_nullable_to_non_nullable
as String?,description: null == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$RequestWithdrawalRequest {

 String get amount; PaymentChannel get channel; String get destinationPhoneNumber;
/// Create a copy of RequestWithdrawalRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RequestWithdrawalRequestCopyWith<RequestWithdrawalRequest> get copyWith => _$RequestWithdrawalRequestCopyWithImpl<RequestWithdrawalRequest>(this as RequestWithdrawalRequest, _$identity);

  /// Serializes this RequestWithdrawalRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RequestWithdrawalRequest&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destinationPhoneNumber, destinationPhoneNumber) || other.destinationPhoneNumber == destinationPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,amount,channel,destinationPhoneNumber);



}

/// @nodoc
abstract mixin class $RequestWithdrawalRequestCopyWith<$Res>  {
  factory $RequestWithdrawalRequestCopyWith(RequestWithdrawalRequest value, $Res Function(RequestWithdrawalRequest) _then) = _$RequestWithdrawalRequestCopyWithImpl;
@useResult
$Res call({
 String amount, PaymentChannel channel, String destinationPhoneNumber
});




}
/// @nodoc
class _$RequestWithdrawalRequestCopyWithImpl<$Res>
    implements $RequestWithdrawalRequestCopyWith<$Res> {
  _$RequestWithdrawalRequestCopyWithImpl(this._self, this._then);

  final RequestWithdrawalRequest _self;
  final $Res Function(RequestWithdrawalRequest) _then;

/// Create a copy of RequestWithdrawalRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? amount = null,Object? channel = null,Object? destinationPhoneNumber = null,}) {
  return _then(RequestWithdrawalRequest(
amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,destinationPhoneNumber: null == destinationPhoneNumber ? _self.destinationPhoneNumber : destinationPhoneNumber // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [RequestWithdrawalRequest].
extension RequestWithdrawalRequestPatterns on RequestWithdrawalRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RequestWithdrawalRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RequestWithdrawalRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RequestWithdrawalRequest value)  $default,){
final _that = this;
switch (_that) {
case _RequestWithdrawalRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RequestWithdrawalRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RequestWithdrawalRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String amount,  PaymentChannel channel,  String destinationPhoneNumber)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RequestWithdrawalRequest() when $default != null:
return $default(_that.amount,_that.channel,_that.destinationPhoneNumber);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String amount,  PaymentChannel channel,  String destinationPhoneNumber)  $default,) {final _that = this;
switch (_that) {
case _RequestWithdrawalRequest():
return $default(_that.amount,_that.channel,_that.destinationPhoneNumber);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String amount,  PaymentChannel channel,  String destinationPhoneNumber)?  $default,) {final _that = this;
switch (_that) {
case _RequestWithdrawalRequest() when $default != null:
return $default(_that.amount,_that.channel,_that.destinationPhoneNumber);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RequestWithdrawalRequest implements RequestWithdrawalRequest {
  const _RequestWithdrawalRequest({required this.amount, required this.channel, required this.destinationPhoneNumber});
  factory _RequestWithdrawalRequest.fromJson(Map<String, dynamic> json) => _$RequestWithdrawalRequestFromJson(json);

@override final  String amount;
@override final  PaymentChannel channel;
@override final  String destinationPhoneNumber;

/// Create a copy of RequestWithdrawalRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RequestWithdrawalRequestCopyWith<_RequestWithdrawalRequest> get copyWith => __$RequestWithdrawalRequestCopyWithImpl<_RequestWithdrawalRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RequestWithdrawalRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RequestWithdrawalRequest&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destinationPhoneNumber, destinationPhoneNumber) || other.destinationPhoneNumber == destinationPhoneNumber));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,amount,channel,destinationPhoneNumber);



}

/// @nodoc
abstract mixin class _$RequestWithdrawalRequestCopyWith<$Res> implements $RequestWithdrawalRequestCopyWith<$Res> {
  factory _$RequestWithdrawalRequestCopyWith(_RequestWithdrawalRequest value, $Res Function(_RequestWithdrawalRequest) _then) = __$RequestWithdrawalRequestCopyWithImpl;
@override @useResult
$Res call({
 String amount, PaymentChannel channel, String destinationPhoneNumber
});




}
/// @nodoc
class __$RequestWithdrawalRequestCopyWithImpl<$Res>
    implements _$RequestWithdrawalRequestCopyWith<$Res> {
  __$RequestWithdrawalRequestCopyWithImpl(this._self, this._then);

  final _RequestWithdrawalRequest _self;
  final $Res Function(_RequestWithdrawalRequest) _then;

/// Create a copy of RequestWithdrawalRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? amount = null,Object? channel = null,Object? destinationPhoneNumber = null,}) {
  return _then(_RequestWithdrawalRequest(
amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,destinationPhoneNumber: null == destinationPhoneNumber ? _self.destinationPhoneNumber : destinationPhoneNumber // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$WithdrawalResponse {

 String get id; String get userId;@JsonKey(fromJson: decimalString) String get amount;@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel get channel; String get destinationPhoneNumber;@JsonKey(unknownEnumValue: WithdrawalStatus.pending) WithdrawalStatus get status; String? get reviewedBy; DateTime? get reviewedAt; String? get decisionNotes; String? get providerReference; String? get failureReason; DateTime get createdAt;
/// Create a copy of WithdrawalResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$WithdrawalResponseCopyWith<WithdrawalResponse> get copyWith => _$WithdrawalResponseCopyWithImpl<WithdrawalResponse>(this as WithdrawalResponse, _$identity);

  /// Serializes this WithdrawalResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is WithdrawalResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destinationPhoneNumber, destinationPhoneNumber) || other.destinationPhoneNumber == destinationPhoneNumber)&&(identical(other.status, status) || other.status == status)&&(identical(other.reviewedBy, reviewedBy) || other.reviewedBy == reviewedBy)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.decisionNotes, decisionNotes) || other.decisionNotes == decisionNotes)&&(identical(other.providerReference, providerReference) || other.providerReference == providerReference)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,amount,channel,destinationPhoneNumber,status,reviewedBy,reviewedAt,decisionNotes,providerReference,failureReason,createdAt);



}

/// @nodoc
abstract mixin class $WithdrawalResponseCopyWith<$Res>  {
  factory $WithdrawalResponseCopyWith(WithdrawalResponse value, $Res Function(WithdrawalResponse) _then) = _$WithdrawalResponseCopyWithImpl;
@useResult
$Res call({
 String id, String userId,@JsonKey(fromJson: decimalString) String amount,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, String destinationPhoneNumber,@JsonKey(unknownEnumValue: WithdrawalStatus.pending) WithdrawalStatus status, String? reviewedBy, DateTime? reviewedAt, String? decisionNotes, String? providerReference, String? failureReason, DateTime createdAt
});




}
/// @nodoc
class _$WithdrawalResponseCopyWithImpl<$Res>
    implements $WithdrawalResponseCopyWith<$Res> {
  _$WithdrawalResponseCopyWithImpl(this._self, this._then);

  final WithdrawalResponse _self;
  final $Res Function(WithdrawalResponse) _then;

/// Create a copy of WithdrawalResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userId = null,Object? amount = null,Object? channel = null,Object? destinationPhoneNumber = null,Object? status = null,Object? reviewedBy = freezed,Object? reviewedAt = freezed,Object? decisionNotes = freezed,Object? providerReference = freezed,Object? failureReason = freezed,Object? createdAt = null,}) {
  return _then(WithdrawalResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,destinationPhoneNumber: null == destinationPhoneNumber ? _self.destinationPhoneNumber : destinationPhoneNumber // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as WithdrawalStatus,reviewedBy: freezed == reviewedBy ? _self.reviewedBy : reviewedBy // ignore: cast_nullable_to_non_nullable
as String?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,decisionNotes: freezed == decisionNotes ? _self.decisionNotes : decisionNotes // ignore: cast_nullable_to_non_nullable
as String?,providerReference: freezed == providerReference ? _self.providerReference : providerReference // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [WithdrawalResponse].
extension WithdrawalResponsePatterns on WithdrawalResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _WithdrawalResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _WithdrawalResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _WithdrawalResponse value)  $default,){
final _that = this;
switch (_that) {
case _WithdrawalResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _WithdrawalResponse value)?  $default,){
final _that = this;
switch (_that) {
case _WithdrawalResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String userId, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String destinationPhoneNumber, @JsonKey(unknownEnumValue: WithdrawalStatus.pending)  WithdrawalStatus status,  String? reviewedBy,  DateTime? reviewedAt,  String? decisionNotes,  String? providerReference,  String? failureReason,  DateTime createdAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _WithdrawalResponse() when $default != null:
return $default(_that.id,_that.userId,_that.amount,_that.channel,_that.destinationPhoneNumber,_that.status,_that.reviewedBy,_that.reviewedAt,_that.decisionNotes,_that.providerReference,_that.failureReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String userId, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String destinationPhoneNumber, @JsonKey(unknownEnumValue: WithdrawalStatus.pending)  WithdrawalStatus status,  String? reviewedBy,  DateTime? reviewedAt,  String? decisionNotes,  String? providerReference,  String? failureReason,  DateTime createdAt)  $default,) {final _that = this;
switch (_that) {
case _WithdrawalResponse():
return $default(_that.id,_that.userId,_that.amount,_that.channel,_that.destinationPhoneNumber,_that.status,_that.reviewedBy,_that.reviewedAt,_that.decisionNotes,_that.providerReference,_that.failureReason,_that.createdAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String userId, @JsonKey(fromJson: decimalString)  String amount, @JsonKey(unknownEnumValue: PaymentChannel.card)  PaymentChannel channel,  String destinationPhoneNumber, @JsonKey(unknownEnumValue: WithdrawalStatus.pending)  WithdrawalStatus status,  String? reviewedBy,  DateTime? reviewedAt,  String? decisionNotes,  String? providerReference,  String? failureReason,  DateTime createdAt)?  $default,) {final _that = this;
switch (_that) {
case _WithdrawalResponse() when $default != null:
return $default(_that.id,_that.userId,_that.amount,_that.channel,_that.destinationPhoneNumber,_that.status,_that.reviewedBy,_that.reviewedAt,_that.decisionNotes,_that.providerReference,_that.failureReason,_that.createdAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _WithdrawalResponse implements WithdrawalResponse {
  const _WithdrawalResponse({required this.id, required this.userId, @JsonKey(fromJson: decimalString) required this.amount, @JsonKey(unknownEnumValue: PaymentChannel.card) required this.channel, required this.destinationPhoneNumber, @JsonKey(unknownEnumValue: WithdrawalStatus.pending) required this.status, this.reviewedBy, this.reviewedAt, this.decisionNotes, this.providerReference, this.failureReason, required this.createdAt});
  factory _WithdrawalResponse.fromJson(Map<String, dynamic> json) => _$WithdrawalResponseFromJson(json);

@override final  String id;
@override final  String userId;
@override@JsonKey(fromJson: decimalString) final  String amount;
@override@JsonKey(unknownEnumValue: PaymentChannel.card) final  PaymentChannel channel;
@override final  String destinationPhoneNumber;
@override@JsonKey(unknownEnumValue: WithdrawalStatus.pending) final  WithdrawalStatus status;
@override final  String? reviewedBy;
@override final  DateTime? reviewedAt;
@override final  String? decisionNotes;
@override final  String? providerReference;
@override final  String? failureReason;
@override final  DateTime createdAt;

/// Create a copy of WithdrawalResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$WithdrawalResponseCopyWith<_WithdrawalResponse> get copyWith => __$WithdrawalResponseCopyWithImpl<_WithdrawalResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$WithdrawalResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _WithdrawalResponse&&(identical(other.id, id) || other.id == id)&&(identical(other.userId, userId) || other.userId == userId)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.channel, channel) || other.channel == channel)&&(identical(other.destinationPhoneNumber, destinationPhoneNumber) || other.destinationPhoneNumber == destinationPhoneNumber)&&(identical(other.status, status) || other.status == status)&&(identical(other.reviewedBy, reviewedBy) || other.reviewedBy == reviewedBy)&&(identical(other.reviewedAt, reviewedAt) || other.reviewedAt == reviewedAt)&&(identical(other.decisionNotes, decisionNotes) || other.decisionNotes == decisionNotes)&&(identical(other.providerReference, providerReference) || other.providerReference == providerReference)&&(identical(other.failureReason, failureReason) || other.failureReason == failureReason)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userId,amount,channel,destinationPhoneNumber,status,reviewedBy,reviewedAt,decisionNotes,providerReference,failureReason,createdAt);



}

/// @nodoc
abstract mixin class _$WithdrawalResponseCopyWith<$Res> implements $WithdrawalResponseCopyWith<$Res> {
  factory _$WithdrawalResponseCopyWith(_WithdrawalResponse value, $Res Function(_WithdrawalResponse) _then) = __$WithdrawalResponseCopyWithImpl;
@override @useResult
$Res call({
 String id, String userId,@JsonKey(fromJson: decimalString) String amount,@JsonKey(unknownEnumValue: PaymentChannel.card) PaymentChannel channel, String destinationPhoneNumber,@JsonKey(unknownEnumValue: WithdrawalStatus.pending) WithdrawalStatus status, String? reviewedBy, DateTime? reviewedAt, String? decisionNotes, String? providerReference, String? failureReason, DateTime createdAt
});




}
/// @nodoc
class __$WithdrawalResponseCopyWithImpl<$Res>
    implements _$WithdrawalResponseCopyWith<$Res> {
  __$WithdrawalResponseCopyWithImpl(this._self, this._then);

  final _WithdrawalResponse _self;
  final $Res Function(_WithdrawalResponse) _then;

/// Create a copy of WithdrawalResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userId = null,Object? amount = null,Object? channel = null,Object? destinationPhoneNumber = null,Object? status = null,Object? reviewedBy = freezed,Object? reviewedAt = freezed,Object? decisionNotes = freezed,Object? providerReference = freezed,Object? failureReason = freezed,Object? createdAt = null,}) {
  return _then(_WithdrawalResponse(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,userId: null == userId ? _self.userId : userId // ignore: cast_nullable_to_non_nullable
as String,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as String,channel: null == channel ? _self.channel : channel // ignore: cast_nullable_to_non_nullable
as PaymentChannel,destinationPhoneNumber: null == destinationPhoneNumber ? _self.destinationPhoneNumber : destinationPhoneNumber // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as WithdrawalStatus,reviewedBy: freezed == reviewedBy ? _self.reviewedBy : reviewedBy // ignore: cast_nullable_to_non_nullable
as String?,reviewedAt: freezed == reviewedAt ? _self.reviewedAt : reviewedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,decisionNotes: freezed == decisionNotes ? _self.decisionNotes : decisionNotes // ignore: cast_nullable_to_non_nullable
as String?,providerReference: freezed == providerReference ? _self.providerReference : providerReference // ignore: cast_nullable_to_non_nullable
as String?,failureReason: freezed == failureReason ? _self.failureReason : failureReason // ignore: cast_nullable_to_non_nullable
as String?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
