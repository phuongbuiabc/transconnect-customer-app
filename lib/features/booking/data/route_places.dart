import '../../places/data/places_repository.dart';
import '../../places/models/transport_place.dart';

/// Booking chỉ trả tên điểm đón/xuống. Tìm lại điểm VieGo theo đúng tên (không phân
/// biệt hoa thường, bỏ khoảng trắng thừa); không khớp chính xác thì trả null để
/// khách tự chọn — không đoán theo kết quả gần đúng.
Future<TransportPlace?> findPlaceByName(
  PlacesRepository places,
  String name,
) async {
  final key = _normalize(name);
  if (key.isEmpty) return null;
  final result = await places.search(name.trim(), 1);
  for (final p in result.items) {
    if (_normalize(p.name) == key) return p;
  }
  return null;
}

String _normalize(String value) =>
    value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
