import '../../../core/network/json.dart';

// M4a — đặt vé theo chặng (contract Docs/05-api/endpoints/booking-endpoints.md).

const instantBooking = 'InstantBooking';
const requestConfirmation = 'RequestConfirmation';
const maxSeatsPerBooking = 6;

/// Giờ máy chủ là UTC; chuỗi thiếu hậu tố vùng giờ vẫn đọc là UTC.
DateTime parseUtc(Object? value) {
  final text = value as String;
  final hasZone = RegExp(r'(Z|[+-]\d\d:?\d\d)$').hasMatch(text);
  return DateTime.parse(hasZone ? text : '${text}Z').toUtc();
}

DateTime? parseUtcOrNull(Object? value) =>
    value == null ? null : parseUtc(value);

DateTime toVietnam(DateTime utc) => utc.toUtc().add(const Duration(hours: 7));

String _two(int v) => v.toString().padLeft(2, '0');

String vnTime(DateTime utc) {
  final t = toVietnam(utc);
  return '${_two(t.hour)}:${_two(t.minute)}';
}

String vnDate(DateTime utc) {
  final t = toVietnam(utc);
  return '${_two(t.day)}/${_two(t.month)}';
}

String vnDateTime(DateTime utc) => '${vnDate(utc)} ${vnTime(utc)}';

/// Ngày theo giờ VN dạng yyyy-MM-dd để gửi tham số `date`.
String isoDate(DateTime vietnamDay) =>
    '${vietnamDay.year}-${_two(vietnamDay.month)}-${_two(vietnamDay.day)}';

String money(int value) {
  final digits = value.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write('.');
    out.write(digits[i]);
  }
  return '${value < 0 ? '-' : ''}$out đ';
}

/// "1 giờ 05 phút" / "12 phút" cho thời gian giữ chỗ còn lại.
String remaining(Duration d) {
  if (d.isNegative || d == Duration.zero) return 'hết giờ';
  final h = d.inHours, m = d.inMinutes % 60, s = d.inSeconds % 60;
  if (h > 0) return '$h giờ ${_two(m)} phút';
  if (m > 0) return '$m phút ${_two(s)} giây';
  return '$s giây';
}

bool validPhone(String value) {
  final phone = value.replaceAll(RegExp(r'[\s.-]'), '');
  final digits = phone.startsWith('+') ? phone.substring(1) : phone;
  return RegExp(r'^\d+$').hasMatch(digits) &&
      phone.length >= 9 &&
      phone.length <= 15;
}

class StopOption {
  final int sequence;
  final String locationId, name, addressDetail;
  final bool allowPickup, allowDropoff;
  final DateTime plannedAt;
  StopOption.fromJson(Object? value)
    : sequence = decodeObject(value)['sequence'] as int,
      locationId = requiredString(decodeObject(value), 'locationId'),
      name = requiredString(decodeObject(value), 'name'),
      addressDetail = decodeObject(value)['addressDetail'] as String? ?? '',
      allowPickup = decodeObject(value)['allowPickup'] == true,
      allowDropoff = decodeObject(value)['allowDropoff'] == true,
      plannedAt = parseUtc(decodeObject(value)['plannedAt']);
}

/// Điểm đón hợp lệ: cho đón và còn ít nhất một điểm trả phía sau.
List<StopOption> pickupStops(List<StopOption> stops) => stops
    .where(
      (s) =>
          s.allowPickup &&
          stops.any((t) => t.allowDropoff && t.sequence > s.sequence),
    )
    .toList();

List<StopOption> dropoffStops(List<StopOption> stops, int from) =>
    stops.where((s) => s.allowDropoff && s.sequence > from).toList();

/// Giữ điểm xuống khi còn hợp lệ, nếu không lấy điểm trả cuối cùng.
int adjustDropoff(List<StopOption> stops, int from, int to) {
  final drops = dropoffStops(stops, from);
  if (drops.any((s) => s.sequence == to)) return to;
  return drops.isEmpty ? to : drops.last.sequence;
}

class TripOffer {
  final String tripId, organizationId, organizationName, routeCode, routeName;
  final String participationMode, fromName, toName;
  final String? unavailableReason;
  final DateTime departureAt, plannedPickupAt, plannedDropoffAt;
  final int delayMinutes, fromSequence, toSequence;
  final int? price, vipPrice, availableSeats;
  final bool bookable;
  final List<StopOption> stops;
  TripOffer.fromJson(Object? value)
    : tripId = requiredString(decodeObject(value), 'tripId'),
      organizationId = requiredString(decodeObject(value), 'organizationId'),
      organizationName =
          decodeObject(value)['organizationName'] as String? ?? '',
      routeCode = decodeObject(value)['routeCode'] as String? ?? '',
      routeName = decodeObject(value)['routeName'] as String? ?? '',
      participationMode = requiredString(
        decodeObject(value),
        'participationMode',
      ),
      fromName = requiredString(decodeObject(value), 'fromName'),
      toName = requiredString(decodeObject(value), 'toName'),
      unavailableReason = decodeObject(value)['unavailableReason'] as String?,
      departureAt = parseUtc(decodeObject(value)['departureAt']),
      plannedPickupAt = parseUtc(decodeObject(value)['plannedPickupAt']),
      plannedDropoffAt = parseUtc(decodeObject(value)['plannedDropoffAt']),
      delayMinutes = decodeObject(value)['delayMinutes'] as int? ?? 0,
      fromSequence = decodeObject(value)['fromSequence'] as int,
      toSequence = decodeObject(value)['toSequence'] as int,
      price = decodeObject(value)['price'] as int?,
      vipPrice = decodeObject(value)['vipPrice'] as int?,
      availableSeats = decodeObject(value)['availableSeats'] as int?,
      bookable = decodeObject(value)['bookable'] == true,
      stops = decodeList(
        decodeObject(value)['stops'] ?? const [],
        StopOption.fromJson,
      );
  bool get isInstant => participationMode == instantBooking;
  bool get isRequest => participationMode == requestConfirmation;
  Duration get duration => plannedDropoffAt.difference(plannedPickupAt);
}

class SeatState {
  final String label, state;
  final bool isVip, isVieGo;
  final int deckNo, row, col, price;
  SeatState.fromJson(Object? value)
    : label = requiredString(decodeObject(value), 'label'),
      state = requiredString(decodeObject(value), 'state'),
      isVip = decodeObject(value)['isVip'] == true,
      isVieGo = decodeObject(value)['isVieGo'] == true,
      deckNo = decodeObject(value)['deckNo'] as int,
      row = decodeObject(value)['row'] as int,
      col = decodeObject(value)['col'] as int,
      price = decodeObject(value)['price'] as int? ?? 0;
  bool get available => state == 'Available';
}

class SeatMap {
  final String? vehiclePlate;
  final List<SeatState> seats;
  SeatMap.fromJson(Object? value)
    : vehiclePlate = decodeObject(value)['vehiclePlate'] as String?,
      seats = decodeList(
        decodeObject(value)['seats'] ?? const [],
        SeatState.fromJson,
      );
  List<int> get decks => seats.map((s) => s.deckNo).toSet().toList()..sort();
}

int pickedTotal(List<SeatState> seats, Iterable<String> picked) => seats
    .where((s) => picked.contains(s.label))
    .fold(0, (sum, s) => sum + s.price);

class Ticket {
  final String seatLabel, ticketCode, qrPayload, boardingStatus;
  Ticket.fromJson(Object? value)
    : seatLabel = requiredString(decodeObject(value), 'seatLabel'),
      ticketCode = requiredString(decodeObject(value), 'ticketCode'),
      qrPayload = requiredString(decodeObject(value), 'qrPayload'),
      boardingStatus = requiredString(decodeObject(value), 'boardingStatus');
}

const bookingStatusLabels = {
  'Requested': 'Chờ nhà xe duyệt',
  'Held': 'Đang giữ chỗ',
  'Confirmed': 'Đã xác nhận',
  'Rejected': 'Nhà xe từ chối',
  'Expired': 'Hết hạn',
  'Cancelled': 'Đã hủy',
  'Completed': 'Hoàn thành',
};

const boardingLabels = {
  'NotBoarded': 'Chưa lên xe',
  'Boarded': 'Đã lên xe',
  'Alighted': 'Đã xuống xe',
  'NoShow': 'Vắng mặt',
};

class Booking {
  final String id, code, tripId, status, channel, fromName, toName;
  final String contactName, contactPhone, paymentNote;
  final String? organizationName, routeName, note, cancelReason;
  final DateTime tripDepartureAt, plannedPickupAt, plannedDropoffAt, createdAt;
  final DateTime? holdExpiresAt, decisionDueAt, cancelDeadline;
  final int passengerCount, totalAmount, version;
  final bool canCancel;
  final List<String> seats;
  final List<Ticket> tickets;
  Booking.fromJson(Object? value)
    : id = requiredString(decodeObject(value), 'id'),
      code = requiredString(decodeObject(value), 'code'),
      tripId = requiredString(decodeObject(value), 'tripId'),
      status = requiredString(decodeObject(value), 'status'),
      channel = requiredString(decodeObject(value), 'channel'),
      fromName = requiredString(decodeObject(value), 'fromName'),
      toName = requiredString(decodeObject(value), 'toName'),
      contactName = decodeObject(value)['contactName'] as String? ?? '',
      contactPhone = decodeObject(value)['contactPhone'] as String? ?? '',
      paymentNote = decodeObject(value)['paymentNote'] as String? ?? '',
      organizationName = decodeObject(value)['organizationName'] as String?,
      routeName = decodeObject(value)['routeName'] as String?,
      note = decodeObject(value)['note'] as String?,
      cancelReason = decodeObject(value)['cancelReason'] as String?,
      tripDepartureAt = parseUtc(decodeObject(value)['tripDepartureAt']),
      plannedPickupAt = parseUtc(decodeObject(value)['plannedPickupAt']),
      plannedDropoffAt = parseUtc(decodeObject(value)['plannedDropoffAt']),
      createdAt = parseUtc(decodeObject(value)['createdAt']),
      holdExpiresAt = parseUtcOrNull(decodeObject(value)['holdExpiresAt']),
      decisionDueAt = parseUtcOrNull(decodeObject(value)['decisionDueAt']),
      cancelDeadline = parseUtcOrNull(decodeObject(value)['cancelDeadline']),
      passengerCount = decodeObject(value)['passengerCount'] as int? ?? 0,
      totalAmount = decodeObject(value)['totalAmount'] as int? ?? 0,
      version = decodeObject(value)['version'] as int? ?? 0,
      canCancel = decodeObject(value)['canCancel'] == true,
      seats = List.unmodifiable(
        (decodeObject(value)['seats'] as List? ?? const []).cast<String>(),
      ),
      tickets = decodeList(
        decodeObject(value)['tickets'] ?? const [],
        Ticket.fromJson,
      );
  String get statusLabel => bookingStatusLabels[status] ?? status;
  bool get active =>
      status == 'Requested' || status == 'Held' || status == 'Confirmed';
  bool get upcoming =>
      active && tripDepartureAt.isAfter(DateTime.now().toUtc());
}
