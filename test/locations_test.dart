import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:transconnect_customer_app/app/session/customer_session_controller.dart';
import 'package:transconnect_customer_app/features/locations/data/locations_repository.dart';
import 'package:transconnect_customer_app/features/locations/presentation/controllers/locations_controller.dart';
import 'package:transconnect_customer_app/features/locations/presentation/screens/addresses_screen.dart';
import 'package:transconnect_customer_app/features/locations/presentation/controllers/place_search_controller.dart';
import 'package:transconnect_customer_app/features/locations/presentation/widgets/place_search.dart';
import 'helpers/memory_token_store.dart';

final account = {
  'accessToken': 'test',
  'refreshToken': 'test-refresh',
  'accountGroup': 'Customer',
  'emailVerified': true,
  'email': 'customer@example.test',
  'fullName': 'Khách hàng',
};
final address = {
  'id': 'address-1',
  'datasetId': 'dataset-1',
  'provinceCode': '01',
  'wardCode': '00001',
  'addressDetail': 'Cổng chính',
  'version': 1,
};
http.Response success(Object? data) => http.Response(
  jsonEncode({'succeeded': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  test(
    'public POI result survives token rotation within the same account',
    () async {
      final api = CustomerSessionController(
        baseUrl: 'https://example.test',
        store: MemoryStore()..value = jsonEncode(account),
        client: MockClient((request) async {
          if (request.url.path == '/auth/me') return success(account);
          if (request.url.path == '/auth/refresh') {
            return success({...account, 'accessToken': 'rotated'});
          }
          if (request.headers['Authorization'] == 'Bearer test') {
            return http.Response(
              jsonEncode({'succeeded': false, 'message': 'Expired'}),
              401,
            );
          }
          return success([
            {
              'name': 'Bến xe mẫu',
              'displayName': 'Địa điểm công cộng mẫu',
              'latitude': 10.8791234,
              'longitude': 106.8145678,
            },
          ]);
        }),
      );
      addTearDown(api.dispose);
      await api.restore();
      final controller = PlaceSearchController(
        LocationsRepository(api.session),
      );
      addTearDown(controller.dispose);
      await controller.search('Bến xe mẫu');
      expect(controller.items.single.latitude, 10.8791234);
      expect(controller.error, isNull);
      expect(controller.loading, isFalse);
    },
  );
  testWidgets(
    'public POI search sends only an explicit query and selecting returns coordinates',
    (tester) async {
      final requests = <http.Request>[];
      final api = CustomerSessionController(
        baseUrl: 'https://example.test',
        store: MemoryStore()..value = jsonEncode(account),
        client: MockClient((request) async {
          if (request.url.path == '/auth/me') return success(account);
          requests.add(request);
          return success([
            {
              'name': 'Bến xe mẫu',
              'displayName': 'Địa điểm công cộng mẫu',
              'latitude': 10.8791234,
              'longitude': 106.8145678,
            },
          ]);
        }),
      );
      addTearDown(api.dispose);
      await api.restore();
      final controller = PlaceSearchController(
        LocationsRepository(api.session),
      );
      addTearDown(controller.dispose);
      double? selectedLatitude;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlaceSearch(
                controller: controller,
                onSelected: (candidate) =>
                    selectedLatitude = candidate.latitude,
              ),
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Bến xe mẫu');
      await tester.pumpAndSettle();
      expect(requests, isEmpty);
      await tester.tap(find.text('Tìm trên OpenStreetMap'));
      await tester.pumpAndSettle();
      expect(requests.single.url.path, '/locations/place-search');
      expect(requests.single.url.queryParameters, {'query': 'Bến xe mẫu'});
      expect(requests.single.body, isEmpty);
      await tester.tap(find.widgetWithText(ListTile, 'Bến xe mẫu'));
      await tester.pumpAndSettle();
      expect(selectedLatitude, 10.8791234);
      expect(controller.items, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
  test(
    'archive sends concurrency version in query and never sends customer identity',
    () async {
      http.Request? deletion;
      var archived = false;
      final api = CustomerSessionController(
        baseUrl: 'https://example.test',
        store: MemoryStore()..value = jsonEncode(account),
        client: MockClient((request) async {
          if (request.url.path == '/auth/me') return success(account);
          if (request.method == 'DELETE') {
            deletion = request;
            archived = true;
            return success(null);
          }
          if (request.url.path.endsWith('provinces')) {
            return success([
              {'code': '01', 'name': 'Tỉnh mẫu', 'datasetId': 'dataset-1'},
            ]);
          }
          return success(archived ? [] : [address]);
        }),
      );
      addTearDown(api.dispose);
      await api.restore();
      final state = LocationsController(LocationsRepository(api.session));
      addTearDown(state.dispose);
      await state.load();
      expect(await state.archive(state.addresses.single), isTrue);
      expect(deletion!.url.queryParameters, {'version': '1'});
      expect(deletion!.body, isEmpty);
      expect(state.addresses, isEmpty);
    },
  );

  test(
    'logout invalidates an in-flight address load and clears private data',
    () async {
      final pending = Completer<http.Response>();
      final requested = Completer<void>();
      final api = CustomerSessionController(
        baseUrl: 'https://example.test',
        store: MemoryStore()..value = jsonEncode(account),
        client: MockClient((request) async {
          if (request.url.path == '/auth/me') return success(account);
          if (request.url.path.endsWith('provinces')) return success([]);
          requested.complete();
          return pending.future;
        }),
      );
      addTearDown(api.dispose);
      await api.restore();
      final state = LocationsController(LocationsRepository(api.session));
      addTearDown(state.dispose);
      final load = state.load();
      await requested.future;
      await api.session.clear();
      pending.complete(success([address]));
      await load;
      expect(state.addresses, isEmpty);
      expect(state.loading, isFalse);
    },
  );

  testWidgets(
    'address list fits a small phone and shows missing confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = CustomerSessionController(
        baseUrl: 'https://example.test',
        store: MemoryStore()..value = jsonEncode(account),
        client: MockClient((request) async {
          if (request.url.path == '/auth/me') return success(account);
          return success(
            request.url.path.endsWith('provinces') ? [] : [address],
          );
        }),
      );
      addTearDown(api.dispose);
      await api.restore();
      final state = LocationsController(LocationsRepository(api.session));
      addTearDown(state.dispose);
      await tester.pumpWidget(
        MaterialApp(home: AddressesScreen(controller: state)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cổng chính'), findsOneWidget);
      expect(find.text('Chưa xác nhận vị trí chính xác'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
