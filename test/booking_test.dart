import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:transconnect_customer_app/core/network/api_client.dart';
import 'package:transconnect_customer_app/core/session/session_client.dart';
import 'package:transconnect_customer_app/features/booking/data/booking_repository.dart';
import 'package:transconnect_customer_app/features/booking/models/booking_models.dart';
import 'package:transconnect_customer_app/features/booking/presentation/screens/trip_booking_screen.dart';
import 'package:transconnect_customer_app/shared/theme/app_theme.dart';
import 'helpers/memory_token_store.dart';

Map<String, Object?> stop(int seq, String name, bool pickup, bool drop) => {
  'sequence': seq,
  'locationId': 'loc-$name',
  'name': name,
  'addressDetail': '',
  'allowPickup': pickup,
  'allowDropoff': drop,
  'plannedAt': '2026-12-01T0${seq - 1}:00:00',
};

Map<String, Object?> offer({int from = 1, int to = 4, int price = 300000}) => {
  'tripId': 'trip-1',
  'organizationId': 'org-1',
  'organizationName': 'Nhà xe minh họa',
  'routeCode': 'R01',
  'routeName': 'A - D',
  'serviceDate': '2026-12-01',
  'departureAt': '2026-12-01T00:00:00Z',
  'delayMinutes': 0,
  'participationMode': 'InstantBooking',
  'fromSequence': from,
  'toSequence': to,
  'fromName': 'A',
  'toName': 'D',
  'plannedPickupAt': '2026-12-01T00:00:00Z',
  'plannedDropoffAt': '2026-12-01T03:00:00Z',
  'price': price,
  'vipPrice': price + 50000,
  'availableSeats': 2,
  'bookable': true,
  'unavailableReason': null,
  'stops': [
    stop(1, 'A', true, false),
    stop(2, 'B', true, true),
    stop(3, 'C', true, true),
    stop(4, 'D', false, true),
  ],
};

Map<String, Object?> seat(String label, String state, {bool vip = false}) => {
  'label': label,
  'isVip': vip,
  'isVieGo': true,
  'deckNo': 1,
  'row': 1,
  'col': int.parse(label.substring(1)),
  'state': state,
  'price': vip ? 350000 : 300000,
};

Map<String, Object?> booking(String status) => {
  'id': 'b-1',
  'code': 'ABC123',
  'tripId': 'trip-1',
  'organizationId': 'org-1',
  'organizationName': 'Nhà xe minh họa',
  'routeName': 'A - D',
  'tripDepartureAt': '2026-12-01T00:00:00Z',
  'channel': 'VieGo',
  'status': status,
  'fromSequence': 1,
  'toSequence': 4,
  'fromName': 'A',
  'toName': 'D',
  'plannedPickupAt': '2026-12-01T00:00:00Z',
  'plannedDropoffAt': '2026-12-01T03:00:00Z',
  'passengerCount': 1,
  'seats': ['A2'],
  'contactName': 'Khách',
  'contactPhone': '0912345678',
  'totalAmount': 350000,
  'paymentNote': 'Thanh toán cho nhà xe',
  'holdExpiresAt': '2026-11-30T10:15:00',
  'canCancel': true,
  'createdAt': '2026-11-30T10:00:00Z',
  'version': 1,
  'tickets': null,
  'events': null,
};

http.Response ok(Object? data) => http.Response(
  jsonEncode({'succeeded': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<SessionClient> session(
  Future<http.Response> Function(http.Request) respond,
) async {
  final value = SessionClient(
    transport: ApiClient(
      baseUrl: 'https://example.test',
      client: MockClient(respond),
    ),
    store: MemoryStore()
      ..value = jsonEncode({
        'accountGroup': 'Customer',
        'accessToken': 'fixture',
        'refreshToken': 'fixture',
      }),
    accountGroup: 'Customer',
  );
  await value.restore();
  return value;
}

void main() {
  test('server UTC times without suffix are shown in Vietnam time', () {
    expect(vnTime(parseUtc('2026-12-01T01:30:00')), '08:30');
    expect(vnDateTime(parseUtc('2026-11-30T17:05:00Z')), '01/12 00:05');
    expect(money(1250000), '1.250.000 đ');
    expect(
      remaining(const Duration(minutes: 14, seconds: 5)),
      '14 phút 05 giây',
    );
    expect(remaining(const Duration(seconds: -1)), 'hết giờ');
  });

  test('segment stops follow pickup/dropoff rules', () {
    final o = TripOffer.fromJson(offer());
    expect(pickupStops(o.stops).map((s) => s.name), ['A', 'B', 'C']);
    expect(dropoffStops(o.stops, 2).map((s) => s.name), ['C', 'D']);
    expect(adjustDropoff(o.stops, 3, 2), 4);
    expect(adjustDropoff(o.stops, 1, 3), 3);
  });

  test('phone rule mirrors backend', () {
    expect(validPhone('0912 345 678'), isTrue);
    expect(validPhone('+84912345678'), isTrue);
    expect(validPhone('1234'), isFalse);
  });

  test('booking parses tickets list and hold time', () {
    final b = Booking.fromJson({
      ...booking('Confirmed'),
      'tickets': [
        {
          'seatLabel': 'A2',
          'ticketCode': 'T1',
          'qrPayload': 'VG1.T1.abc',
          'boardingStatus': 'NotBoarded',
          'checkedAt': null,
        },
      ],
    });
    expect(b.tickets.single.qrPayload, 'VG1.T1.abc');
    expect(b.holdExpiresAt, DateTime.utc(2026, 11, 30, 10, 15));
    expect(b.statusLabel, 'Đã xác nhận');
  });

  testWidgets('picking seats sends them and SEAT_TAKEN reloads the map', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var taken = false;
    Map<String, dynamic>? sent;
    final api = await session((request) async {
      final path = request.url.path;
      if (path.endsWith('/offer')) return ok(offer());
      if (path.endsWith('/seats')) {
        return ok({
          'tripId': 'trip-1',
          'fromSequence': 1,
          'toSequence': 4,
          'participationMode': 'InstantBooking',
          'vehiclePlate': '51B-000.01',
          'seats': [
            seat('A1', taken ? 'Taken' : 'Available'),
            seat('A2', 'Available', vip: true),
            seat('A3', 'Taken'),
          ],
        });
      }
      if (path.endsWith('/bookings') && request.method == 'POST') {
        sent = jsonDecode(request.body) as Map<String, dynamic>;
        if (!taken) {
          taken = true;
          return http.Response(
            jsonEncode({
              'succeeded': false,
              'message': 'Ghế đã có người đặt.',
              'errorCode': 'SEAT_TAKEN',
            }),
            409,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return ok(booking('Held'));
      }
      return http.Response('{}', 404);
    });
    addTearDown(api.dispose);
    Booking? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<Booking>(
                  MaterialPageRoute(
                    builder: (_) => TripBookingScreen(
                      repository: BookingRepository(api),
                      offer: TripOffer.fromJson(offer()),
                      contactName: 'Khách',
                      contactPhone: '0912345678',
                    ),
                  ),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(RegExp('Ghế A3.*không chọn được')),
      findsOneWidget,
    );

    await tester.tap(find.text('A1'));
    await tester.pump();
    await tester.tap(find.textContaining('Giữ 1 ghế'));
    await tester.pumpAndSettle();
    expect(sent!['seats'], ['A1']);
    expect(
      find.text('Ghế vừa có người đặt. Vui lòng chọn ghế khác.'),
      findsOneWidget,
    );
    expect(find.textContaining('Giữ 0 ghế'), findsOneWidget);

    await tester.tap(find.text('A2'));
    await tester.pump();
    expect(find.textContaining('350.000 đ'), findsWidgets);
    await tester.tap(find.textContaining('Giữ 1 ghế'));
    await tester.pumpAndSettle();
    expect(sent!['seats'], ['A2']);
    expect(sent!['fromSequence'], 1);
    expect(sent!['toSequence'], 4);
    expect(result?.status, 'Held');
    expect(tester.takeException(), isNull);
  });
}
