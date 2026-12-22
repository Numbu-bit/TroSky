import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/passenger/trips/presentation/ticket_screen.dart';
import 'package:trosky_api/trosky_api.dart';

TripSeatResponse _seat(String id, String number) => TripSeatResponse(
  id: id,
  seatNumber: number,
  rowNumber: 1,
  columnNumber: 1,
  seatType: SeatType.standard,
  isAvailable: false,
);

void main() {
  const id = '48da29e0-1111-4222-8333-444455556666';
  final seats = TripSeatsResponse(
    tripId: 't1',
    vehicleId: 'v1',
    totalSeats: 2,
    availableSeats: 0,
    seats: [_seat('other', 'A2'), _seat(id, 'A1')],
  );

  test('the seat number from the trip seat map, not the id', () {
    expect(seatNumberFor(id, seats), 'A1');
  });

  test('a dash, never the id, while the map is missing or lacks it', () {
    expect(seatNumberFor(id, null), '—');
    expect(seatNumberFor('gone', seats), '—');
    expect(seatNumberFor(null, seats), '—');
  });

  group('which passenger a ticket is for', () {
    TicketResponse ticket(String passengerId) => TicketResponse(
      id: 'tk',
      ticketReference: 'TRO-1',
      bookingId: 'b1',
      bookingPassengerId: passengerId,
      tripId: 't1',
      status: TicketStatus.issued,
      issuedAt: DateTime.utc(2026, 12, 22),
      expiresAt: DateTime.utc(2026, 12, 23),
      qrToken: 'token',
    );
    const passengers = [
      BookingPassengerResponse(id: 'p1', seatId: 's1', fullName: 'Ama'),
      BookingPassengerResponse(id: 'p2', seatId: 's2', fullName: 'Kofi'),
    ];

    test('by the ticket\'s passenger id, whatever the list order', () {
      expect(passengerFor(ticket('p2'), passengers)?.fullName, 'Kofi');
      expect(
        passengerFor(ticket('p2'), passengers.reversed.toList())?.fullName,
        'Kofi',
      );
    });

    test('nobody when the booking does not list them', () {
      expect(passengerFor(ticket('p9'), passengers), isNull);
    });
  });
}
