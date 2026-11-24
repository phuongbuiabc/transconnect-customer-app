import '../../../core/network/json.dart';
import '../../../core/session/session_client.dart';
import '../models/booking_models.dart';

/// API đặt vé phía khách (M4a). Mọi route cần đăng nhập nhóm Customer.
class BookingRepository {
  final SessionClient session;
  BookingRepository(this.session);

  Future<List<TripOffer>> search(String fromId, String toId, String date) =>
      session.request(
        'GET',
        'trips/search?fromLocationId=${Uri.encodeQueryComponent(fromId)}'
            '&toLocationId=${Uri.encodeQueryComponent(toId)}&date=$date',
        decode: (v) => decodeList(v, TripOffer.fromJson),
      );

  Future<TripOffer> offer(String tripId, int from, int to) => session.request(
    'GET',
    'trips/${Uri.encodeComponent(tripId)}/offer?from=$from&to=$to',
    decode: TripOffer.fromJson,
  );

  Future<SeatMap> seats(String tripId, int from, int to) => session.request(
    'GET',
    'trips/${Uri.encodeComponent(tripId)}/seats?from=$from&to=$to',
    decode: SeatMap.fromJson,
  );

  Future<Booking> create({
    required String tripId,
    required int from,
    required int to,
    required List<String> seats,
    int? passengerCount,
    required String contactName,
    required String contactPhone,
    String? note,
  }) => session.request(
    'POST',
    'bookings',
    body: {
      'tripId': tripId,
      'fromSequence': from,
      'toSequence': to,
      'seats': seats,
      if (passengerCount != null) 'passengerCount': passengerCount,
      'contactName': contactName,
      'contactPhone': contactPhone,
      if (note != null && note.isNotEmpty) 'note': note,
      'fromShareLink': false,
    },
    decode: Booking.fromJson,
  );

  Future<List<Booking>> mine() => session.request(
    'GET',
    'bookings/me',
    decode: (v) => decodeList(v, Booking.fromJson),
  );

  Future<Booking> get(String code) => session.request(
    'GET',
    'bookings/me/${Uri.encodeComponent(code)}',
    decode: Booking.fromJson,
  );

  Future<Booking> confirm(Booking b) => session.request(
    'POST',
    'bookings/me/${Uri.encodeComponent(b.code)}/confirm',
    body: {'version': b.version},
    decode: Booking.fromJson,
  );

  Future<Booking> cancel(Booking b, String reason) => session.request(
    'POST',
    'bookings/me/${Uri.encodeComponent(b.code)}/cancel',
    body: {'version': b.version, if (reason.isNotEmpty) 'reason': reason},
    decode: Booking.fromJson,
  );
}
