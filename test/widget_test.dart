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
    expect(find.text('Bạn muốn đến đâu?'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Vé của tôi'));
    await tester.pumpAndSettle();
    expect(find.text('Tìm chuyến xe khách'), findsOneWidget);
    expect(find.text('Bạn chưa có đặt chỗ nào.'), findsOneWidget);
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
