import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:transconnect_customer_app/core/network/api_client.dart';
import 'package:transconnect_customer_app/core/session/session_client.dart';
import 'package:transconnect_customer_app/features/booking/data/route_places.dart';
import 'package:transconnect_customer_app/features/places/data/places_repository.dart';
import 'helpers/memory_token_store.dart';
import 'package:transconnect_customer_app/features/booking/models/booking_models.dart';
import 'package:transconnect_customer_app/features/booking/models/trip_insights.dart';

Booking trip(
  String status, {
  String from = 'A',
  String to = 'D',
  String day = '2026-12-01',
  int hours = 3,
  List<String> boarding = const [],
}) => Booking.fromJson({
  'id': 'b-$from-$to-$day-$status',
  'code': 'C',
  'tripId': 't',
  'tripDepartureAt': '${day}T00:00:00Z',
  'channel': 'VieGo',
  'status': status,
  'fromName': from,
  'toName': to,
  'plannedPickupAt': '${day}T00:00:00Z',
  'plannedDropoffAt': '${day}T0$hours:00:00Z',
  'createdAt': '2026-11-30T00:00:00Z',
  'tickets': [
    for (final (i, s) in boarding.indexed)
      {
        'seatLabel': 'A$i',
        'ticketCode': 'T$i',
        'qrPayload': 'q',
        'boardingStatus': s,
      },
  ],
});

void main() {
  final now = DateTime.utc(2026, 12, 4);

  test('only completed or past confirmed trips count as traveled', () {
    final stats = travelStats([
      trip('Completed', hours: 3),
      trip('Confirmed', to: 'E', day: '2026-12-02', hours: 2),
      trip('Confirmed', to: 'F', day: '2026-12-09'), // chưa đi
      trip('Cancelled', to: 'G'),
      trip('Requested', to: 'H'),
      trip('Confirmed', to: 'K', boarding: ['NoShow']), // vắng mặt
    ], now: now);
    expect(stats.trips, 2);
    expect(stats.onRoad, const Duration(hours: 5));
    expect(stats.destinations, 2);
  });

  test('no traveled trip gives empty stats', () {
    final stats = travelStats([trip('Requested')], now: now);
    expect(stats.isEmpty, isTrue);
    expect(stats.topRoute, isNull);
  });

  test('frequent routes rank by count then recency and skip rejected', () {
    final routes = frequentRoutes([
      trip('Completed', day: '2026-11-01'),
      trip('Cancelled', day: '2026-11-05'),
      trip('Confirmed', from: 'B', to: 'C', day: '2026-11-20'),
      trip('Completed', from: 'X', to: 'Y', day: '2026-11-10'),
      trip('Rejected', from: 'X', to: 'Y', day: '2026-11-11'),
      trip('Expired', from: 'X', to: 'Y', day: '2026-11-12'),
      trip('Completed', from: ' A ', to: 'D', day: '2026-11-03'),
    ]);
    expect(routes.map((r) => '${r.fromName}-${r.toName}:${r.count}'), [
      'A-D:3',
      'B-C:1',
      'X-Y:1',
    ]);
    expect(routes.first.lastAt, DateTime.utc(2026, 11, 5));
  });

  test('frequent routes respect limit', () {
    final routes = frequentRoutes([
      for (final to in ['B', 'C', 'D', 'E']) trip('Completed', to: to),
    ], limit: 3);
    expect(routes, hasLength(3));
  });

  test('duration text', () {
    expect(travelDuration(const Duration(minutes: 45)), '45 phút');
    expect(travelDuration(const Duration(hours: 3)), '3 giờ');
    expect(
      travelDuration(const Duration(hours: 17, minutes: 30)),
      '17 giờ 30 phút',
    );
  });

  test('rebook resolves a place only on exact (normalized) name', () async {
    final queries = <String>[];
    final client = SessionClient(
      transport: ApiClient(
        baseUrl: 'https://example.test',
        client: MockClient((request) async {
          queries.add(request.url.queryParameters['search'] ?? '');
          Map<String, Object?> place(String id, String name) => {
            'id': id,
            'name': name,
            'addressDetail': name,
            'type': 'BusStation',
            'version': 1,
          };
          return http.Response(
            jsonEncode({
              'succeeded': true,
              'data': {
                'items': [
                  place('p-1', 'Bến xe Mỹ Đình Mới'),
                  place('p-2', 'Bến xe  mỹ đình'),
                ],
                'pageNumber': 1,
                'pageSize': 20,
                'totalRecords': 2,
                'totalPages': 1,
              },
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }),
      ),
      store: MemoryStore()
        ..value = jsonEncode({
          'accountGroup': 'Customer',
          'accessToken': 'fixture',
          'refreshToken': 'fixture',
        }),
      accountGroup: 'Customer',
    );
    await client.restore();
    final places = PlacesRepository(client);
    expect((await findPlaceByName(places, ' Bến xe Mỹ Đình '))?.id, 'p-2');
    expect(queries.single, 'Bến xe Mỹ Đình');
    expect(await findPlaceByName(places, 'Bến xe Giáp Bát'), isNull);
    expect(await findPlaceByName(places, '  '), isNull);
    expect(queries, hasLength(2));
  });
}
