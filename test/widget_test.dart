import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:transconnect_customer_app/app/session/customer_session_controller.dart';
import 'helpers/memory_token_store.dart';
import 'package:transconnect_customer_app/app/customer_app.dart';

void main() {
  testWidgets('customer home and orders fit a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final data = {
      'accountGroup': 'Customer',
      'accessToken': 'a',
      'refreshToken': 'r',
      'fullName': 'Khách hàng',
      'email': 'customer@example.test',
      'emailVerified': true,
    };
    final api = CustomerSessionController(
      baseUrl: 'https://example.test',
      store: MemoryStore()..value = jsonEncode(data),
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'succeeded': true,
            'data': request.url.path.endsWith('/bookings/me')
                ? <Object?>[]
                : data,
          }),
          200,
        ),
      ),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(CustomerApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Hôm nay bạn muốn đi đâu?'), findsOneWidget);
    expect(find.text('Đặt vé xe khách'), findsOneWidget);
    expect(find.textContaining('chưa có chuyến nào sắp đi'), findsOneWidget);
    expect(find.text('Địa điểm'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Tài khoản'));
    await tester.pumpAndSettle();
    expect(find.text('Địa chỉ đã lưu'), findsOneWidget);
    expect(find.text('Tra cứu bến & điểm đón'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Vé của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Tìm chuyến xe khách'), findsOneWidget);
    expect(find.text('Bạn chưa có đặt chỗ nào.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('home shows travel stats and frequent routes on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final data = {
      'accountGroup': 'Customer',
      'accessToken': 'a',
      'refreshToken': 'r',
      'fullName': 'Khách hàng',
      'email': 'customer@example.test',
      'emailVerified': true,
    };
    Map<String, Object?> b(String id, String status, String day, String to) => {
      'id': id,
      'code': id,
      'tripId': 't-$id',
      'tripDepartureAt': '${day}T00:00:00Z',
      'channel': 'VieGo',
      'status': status,
      'fromName': 'Bến xe Mỹ Đình',
      'toName': to,
      'plannedPickupAt': '${day}T00:00:00Z',
      'plannedDropoffAt': '${day}T03:30:00Z',
      'createdAt': '2026-10-01T00:00:00Z',
    };
    final api = CustomerSessionController(
      baseUrl: 'https://example.test',
      store: MemoryStore()..value = jsonEncode(data),
      client: MockClient(
        (request) async => http.Response(
          jsonEncode({
            'succeeded': true,
            'data': request.url.path.endsWith('/bookings/me')
                ? [
                    b(
                      'b1',
                      'Completed',
                      '2026-10-01',
                      'Bến xe phía Bắc Thanh Hoá',
                    ),
                    b(
                      'b2',
                      'Completed',
                      '2026-10-08',
                      'Bến xe phía Bắc Thanh Hoá',
                    ),
                    b('b3', 'Cancelled', '2026-10-15', 'Bến xe Ninh Bình'),
                  ]
                : data,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      ),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(CustomerApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Hành trình của tôi'), findsOneWidget);
    expect(find.text('chuyến đã đi'), findsOneWidget);
    expect(find.text('7 giờ'), findsOneWidget);
    expect(find.text('Đặt lại tuyến quen'), findsOneWidget);
    expect(
      find.text('Bến xe Mỹ Đình → Bến xe phía Bắc Thanh Hoá'),
      findsOneWidget,
    );
    expect(find.text('Bến xe Mỹ Đình → Bến xe Ninh Bình'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('unauthenticated app presents customer registration', (
    tester,
  ) async {
    final api = CustomerSessionController(
      baseUrl: 'https://example.test',
      store: MemoryStore(),
      client: MockClient((_) async => http.Response('{}', 500)),
    );
    addTearDown(api.dispose);
    await tester.pumpWidget(CustomerApp(api: api));
    await tester.pumpAndSettle();
    expect(find.text('Chào mừng trở lại'), findsOneWidget);
    expect(find.text('Chưa có tài khoản? Đăng ký ngay'), findsOneWidget);
  });
}
