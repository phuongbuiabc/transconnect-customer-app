import 'booking_models.dart';

/// Thống kê "Hành trình của tôi", tính hoàn toàn từ `/bookings/me` (không thêm API).
class TravelStats {
  final int trips;
  final Duration onRoad;
  final int destinations;
  final FrequentRoute? topRoute;
  const TravelStats({
    required this.trips,
    required this.onRoad,
    required this.destinations,
    required this.topRoute,
  });
  bool get isEmpty => trips == 0;
}

/// Một chặng khách hay đặt; ghép theo tên điểm đón/xuống (booking chưa trả id điểm).
class FrequentRoute {
  final String fromName, toName;
  final int count;
  final DateTime lastAt;
  const FrequentRoute(this.fromName, this.toName, this.count, this.lastAt);
}

/// Chuyến được tính là "đã đi": Hoàn thành, hoặc Đã xác nhận và đã qua giờ xuống,
/// trừ khi mọi vé đều bị đánh dấu vắng mặt.
bool traveled(Booking b, DateTime nowUtc) {
  final allNoShow =
      b.tickets.isNotEmpty &&
      b.tickets.every((t) => t.boardingStatus == 'NoShow');
  if (allNoShow) return false;
  return b.status == 'Completed' ||
      (b.status == 'Confirmed' && b.plannedDropoffAt.isBefore(nowUtc));
}

TravelStats travelStats(Iterable<Booking> bookings, {DateTime? now}) {
  final nowUtc = (now ?? DateTime.now()).toUtc();
  final done = bookings.where((b) => traveled(b, nowUtc)).toList();
  var onRoad = Duration.zero;
  for (final b in done) {
    final d = b.plannedDropoffAt.difference(b.plannedPickupAt);
    if (!d.isNegative) onRoad += d;
  }
  final routes = frequentRoutes(done, limit: 1, minCount: 1);
  return TravelStats(
    trips: done.length,
    onRoad: onRoad,
    destinations: done.map((b) => b.toName.trim()).toSet().length,
    topRoute: routes.isEmpty ? null : routes.first,
  );
}

/// Tuyến quen: gom booking (trừ bị từ chối/hết hạn) theo chặng, nhiều lần nhất trước,
/// bằng nhau thì gần đây nhất trước.
List<FrequentRoute> frequentRoutes(
  Iterable<Booking> bookings, {
  int limit = 3,
  int minCount = 1,
}) {
  final groups = <String, List<Booking>>{};
  for (final b in bookings) {
    if (b.status == 'Rejected' || b.status == 'Expired') continue;
    final from = b.fromName.trim(), to = b.toName.trim();
    if (from.isEmpty || to.isEmpty || from == to) continue;
    groups.putIfAbsent('$from\u0000$to', () => []).add(b);
  }
  final routes =
      [
        for (final g in groups.values)
          if (g.length >= minCount)
            FrequentRoute(
              g.first.fromName.trim(),
              g.first.toName.trim(),
              g.length,
              g
                  .map((b) => b.tripDepartureAt)
                  .reduce((a, b) => a.isAfter(b) ? a : b),
            ),
      ]..sort((a, b) {
        final byCount = b.count.compareTo(a.count);
        return byCount != 0 ? byCount : b.lastAt.compareTo(a.lastAt);
      });
  return routes.take(limit).toList();
}

/// "3 giờ 30 phút" / "45 phút".
String travelDuration(Duration d) {
  final h = d.inHours, m = d.inMinutes % 60;
  if (h == 0) return '$m phút';
  return m == 0 ? '$h giờ' : '$h giờ $m phút';
}
