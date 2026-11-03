import '../../../core/network/json.dart';
import '../../../core/session/session_client.dart';
import '../models/customer_address.dart';
import '../models/place_candidate.dart';

class LocationsRepository {
  final SessionClient session;
  LocationsRepository(this.session);
  Future<List<PlaceCandidate>> searchPlaces(String query) => session.request(
    'GET',
    'locations/place-search?query=${Uri.encodeQueryComponent(query)}',
    decode: (value) => decodeList(value, PlaceCandidate.fromJson),
  );
  Future<List<AdministrativeUnit>> provinces() => session.request(
    'GET',
    'locations/provinces',
    decode: (v) => decodeList(v, AdministrativeUnit.fromJson),
  );
  Future<List<AdministrativeUnit>> wards(String province) => session.request(
    'GET',
    'locations/wards?provinceCode=${Uri.encodeQueryComponent(province)}',
    decode: (v) => decodeList(v, AdministrativeUnit.fromJson),
  );
  Future<List<CustomerAddress>> addresses() => session.request(
    'GET',
    'locations/my-addresses',
    decode: (v) => decodeList(v, CustomerAddress.fromJson),
  );
  Future<CustomerAddress> save(Json body, String? id) => session.request(
    id == null ? 'POST' : 'PUT',
    'locations/my-addresses${id == null ? '' : '/$id'}',
    body: body,
    decode: CustomerAddress.fromJson,
  );
  Future<void> archive(CustomerAddress address) => session.request(
    'DELETE',
    'locations/my-addresses/${address.id}?version=${address.version}',
    decode: (_) {},
  );
}
