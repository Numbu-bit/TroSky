import 'package:trosky_api/trosky_api.dart';

/// Opens "Get help with this trip" for [booking]. [driverPhone] is the
/// driver's number while the backend still shares it (lost item: calling
/// is quickest).
class TripHelpArgs {
  const TripHelpArgs({required this.booking, this.driverPhone});

  final BookingResponse booking;
  final String? driverPhone;
}

/// What a passenger can need help with once a trip is booked or over. Each
/// is filed as a complaint on the booking.
enum TripHelpTopic {
  /// The backend has no category for it yet (gap G60): the subject says so.
  lostItem(ComplaintCategory.other, 'Lost item'),
  driver(ComplaintCategory.driverConduct, 'Driver conduct'),
  vehicle(ComplaintCategory.vehicleCondition, 'Vehicle condition'),
  safety(ComplaintCategory.safety, 'Safety concern'),
  payment(ComplaintCategory.payment, 'Payment or refund'),
  other(ComplaintCategory.other, 'Other problem');

  const TripHelpTopic(this.category, this.subject);

  final ComplaintCategory category;

  /// For TroSky's support team, so it stays English.
  final String subject;

  FileComplaintRequest request(BookingResponse booking, String description) =>
      FileComplaintRequest(
        bookingId: booking.id,
        category: category,
        subject: '$subject (${booking.bookingReference})',
        description: description,
      );
}
