import 'package:flutter/material.dart';
import '../../../../core/errors/api_exception.dart';
import '../../../../shared/theme/app_theme.dart';
import '../../../../shared/widgets/notice.dart';
import '../../data/booking_repository.dart';
import '../../models/booking_models.dart';

/// Chọn điểm đón/xuống trên chuyến, chọn ghế (đặt ngay) hoặc số khách (nhà xe duyệt),
/// nhập liên hệ rồi gửi. Trả về đặt chỗ vừa tạo qua `Navigator.pop`.
class TripBookingScreen extends StatefulWidget {
  final BookingRepository repository;
  final TripOffer offer;
  final String contactName;
  final String? contactPhone;
  const TripBookingScreen({
    super.key,
    required this.repository,
    required this.offer,
    required this.contactName,
    required this.contactPhone,
  });
  @override
  State<TripBookingScreen> createState() => _TripBookingScreenState();
}

class _TripBookingScreenState extends State<TripBookingScreen> {
  late TripOffer offer = widget.offer;
  late int from = widget.offer.fromSequence, to = widget.offer.toSequence;
  SeatMap? map;
  final picked = <String>{};
  int passengers = 1;
  bool loading = false, sending = false;
  String? error;
  int _revision = 0;
  late final name = TextEditingController(text: widget.contactName);
  late final phone = TextEditingController(text: widget.contactPhone ?? '');
  final note = TextEditingController();

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    note.dispose();
    super.dispose();
  }

  Future<void> load({String? message}) async {
    final revision = ++_revision;
    setState(() {
      loading = true;
      error = message;
    });
    try {
      final next = await widget.repository.offer(offer.tripId, from, to);
      final seats = next.isInstant
          ? await widget.repository.seats(offer.tripId, from, to)
          : null;
      if (!mounted || revision != _revision) return;
      setState(() {
        offer = next;
        map = seats;
        picked.removeWhere(
          (l) =>
              seats == null ||
              !seats.seats.any((s) => s.label == l && s.available),
        );
      });
    } catch (e) {
      if (mounted && revision == _revision) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  void changeSegment(int nextFrom, int nextTo) {
    from = nextFrom;
    to = adjustDropoff(offer.stops, nextFrom, nextTo);
    picked.clear();
    load();
  }

  bool get contactValid =>
      name.text.trim().isNotEmpty && validPhone(phone.text.trim());

  bool get ready =>
      offer.bookable &&
      contactValid &&
      (offer.isInstant ? picked.isNotEmpty : passengers > 0);

  int get total => offer.isInstant
      ? pickedTotal(map?.seats ?? const [], picked)
      : (offer.price ?? 0) * passengers;

  Future<void> submit() async {
    if (!ready || sending) return;
    setState(() {
      sending = true;
      error = null;
    });
    try {
      final booking = await widget.repository.create(
        tripId: offer.tripId,
        from: from,
        to: to,
        seats: offer.isInstant ? picked.toList() : const [],
        passengerCount: offer.isInstant ? null : passengers,
        contactName: name.text.trim(),
        contactPhone: phone.text.trim(),
        note: note.text.trim(),
      );
      if (mounted) Navigator.of(context).pop(booking);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => sending = false);
      if (e.code == 'SEAT_TAKEN') {
        picked.clear();
        await load(message: 'Ghế vừa có người đặt. Vui lòng chọn ghế khác.');
      } else {
        setState(() => error = e.toString());
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          sending = false;
          error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final pickups = pickupStops(offer.stops);
    final drops = dropoffStops(offer.stops, from);
    return Scaffold(
      appBar: AppBar(
        title: Text('${offer.routeCode} · ${vnDateTime(offer.departureAt)}'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  offer.organizationName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(offer.routeName),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  initialValue: pickups.any((s) => s.sequence == from)
                      ? from
                      : null,
                  decoration: const InputDecoration(labelText: 'Điểm đón'),
                  isExpanded: true,
                  items: [
                    for (final s in pickups)
                      DropdownMenuItem(
                        value: s.sequence,
                        child: Text('${vnTime(s.plannedAt)} · ${s.name}'),
                      ),
                  ],
                  onChanged: loading ? null : (v) => changeSegment(v!, to),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey('to-$from'),
                  initialValue: drops.any((s) => s.sequence == to) ? to : null,
                  decoration: const InputDecoration(labelText: 'Điểm xuống'),
                  isExpanded: true,
                  items: [
                    for (final s in drops)
                      DropdownMenuItem(
                        value: s.sequence,
                        child: Text('${vnTime(s.plannedAt)} · ${s.name}'),
                      ),
                  ],
                  onChanged: loading ? null : (v) => changeSegment(from, v!),
                ),
                const SizedBox(height: 8),
                if (offer.price != null)
                  Text(
                    'Giá ${money(offer.price!)}/ghế'
                    '${offer.vipPrice != null && offer.vipPrice != offer.price ? ' · VIP ${money(offer.vipPrice!)}' : ''}',
                    style: theme.textTheme.titleMedium,
                  ),
                const SizedBox(height: 16),
                if (loading) const LinearProgressIndicator(),
                if (error != null) ...[
                  Notice(error!, failure: true),
                  const SizedBox(height: 12),
                ],
                if (!offer.bookable)
                  Notice(
                    offer.unavailableReason ?? 'Chuyến không bán vé online.',
                  )
                else if (offer.isInstant)
                  _seatPicker(theme)
                else
                  _passengerPicker(theme),
                const SizedBox(height: 20),
                Text('Người liên hệ', style: theme.textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Nhà xe thấy tên và số điện thoại này để liên hệ khi cần.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: name,
                  maxLength: 200,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Họ tên',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  maxLength: 20,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Số điện thoại',
                    counterText: '',
                    errorText:
                        phone.text.isNotEmpty && !validPhone(phone.text.trim())
                        ? 'Số điện thoại 9–15 chữ số'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: note,
                  maxLength: 500,
                  decoration: const InputDecoration(
                    labelText: 'Ghi chú cho nhà xe (không bắt buộc)',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: ready && !sending && !loading ? submit : null,
                  child: Text(
                    sending
                        ? 'Đang gửi…'
                        : offer.isInstant
                        ? 'Giữ ${picked.length} ghế · ${money(total)}'
                        : 'Gửi yêu cầu $passengers khách · ~${money(total)}',
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  offer.isInstant
                      ? 'Ghế được giữ trong ít phút để bạn xác nhận. Thanh toán cho nhà xe khi lên xe hoặc tại quầy.'
                      : 'Nhà xe xếp ghế và trả lời trong vài giờ. Giá chốt khi nhà xe xếp ghế.',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _passengerPicker(ThemeData theme) => Row(
    children: [
      Text('Số khách', style: theme.textTheme.titleMedium),
      const Spacer(),
      IconButton.outlined(
        tooltip: 'Bớt một khách',
        onPressed: passengers > 1 ? () => setState(() => passengers--) : null,
        icon: const Icon(Icons.remove),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text('$passengers', style: theme.textTheme.titleLarge),
      ),
      IconButton.outlined(
        tooltip: 'Thêm một khách',
        onPressed: passengers < maxSeatsPerBooking
            ? () => setState(() => passengers++)
            : null,
        icon: const Icon(Icons.add),
      ),
    ],
  );

  Widget _seatPicker(ThemeData theme) {
    final seats = map?.seats ?? const <SeatState>[];
    if (map == null) return const SizedBox.shrink();
    if (seats.isEmpty) return const Notice('Chuyến chưa có ghế bán online.');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chọn ghế (tối đa $maxSeatsPerBooking)',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            _Legend(color: Colors.white, label: 'Trống'),
            _Legend(color: red, label: 'Đang chọn'),
            _Legend(color: Color(0xFFE1E4EA), label: 'Đã có khách / không bán'),
            _Legend(color: Color(0xFFFFF8E1), label: 'VIP', border: gold),
          ],
        ),
        const SizedBox(height: 12),
        for (final deck in map!.decks) ...[
          if (map!.decks.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(deck == 1 ? 'Tầng dưới' : 'Tầng trên'),
            ),
          _DeckGrid(
            seats: seats.where((s) => s.deckNo == deck).toList(),
            picked: picked,
            onTap: (s) => setState(() {
              if (picked.contains(s.label)) {
                picked.remove(s.label);
              } else if (picked.length < maxSeatsPerBooking) {
                picked.add(s.label);
              }
            }),
          ),
          const SizedBox(height: 12),
        ],
        Text(
          picked.isEmpty
              ? 'Chưa chọn ghế'
              : 'Ghế ${(picked.toList()..sort()).join(', ')} · ${money(total)}',
          style: theme.textTheme.titleSmall,
        ),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final Color? border;
  final String label;
  const _Legend({required this.color, required this.label, this.border});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: border ?? const Color(0xFFB9C3D1)),
        ),
      ),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(fontSize: 12)),
    ],
  );
}

class _DeckGrid extends StatelessWidget {
  final List<SeatState> seats;
  final Set<String> picked;
  final void Function(SeatState seat) onTap;
  const _DeckGrid({
    required this.seats,
    required this.picked,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    if (seats.isEmpty) return const SizedBox.shrink();
    final rows = seats.map((s) => s.row).reduce((a, b) => a > b ? a : b);
    final cols = seats.map((s) => s.col).reduce((a, b) => a > b ? a : b);
    SeatState? at(int r, int c) {
      for (final s in seats) {
        if (s.row == r && s.col == c) return s;
      }
      return null;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
          bottom: Radius.circular(10),
        ),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var r = 1; r <= rows; r++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  for (var c = 1; c <= cols; c++)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: _SeatTile(
                          seat: at(r, c),
                          picked: picked,
                          onTap: onTap,
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SeatTile extends StatelessWidget {
  final SeatState? seat;
  final Set<String> picked;
  final void Function(SeatState seat) onTap;
  const _SeatTile({
    required this.seat,
    required this.picked,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final s = seat;
    if (s == null) return const SizedBox(height: 44);
    final isPicked = picked.contains(s.label);
    final background = isPicked
        ? red
        : !s.available
        ? const Color(0xFFE1E4EA)
        : s.isVip
        ? const Color(0xFFFFF8E1)
        : Colors.white;
    final foreground = isPicked
        ? Colors.white
        : s.available
        ? const Color(0xFF202329)
        : const Color(0xFF7A808C);
    final status = isPicked
        ? 'đang chọn'
        : s.available
        ? 'trống'
        : 'không chọn được';
    return Semantics(
      button: s.available,
      selected: isPicked,
      label:
          'Ghế ${s.label}${s.isVip ? ' VIP' : ''}, $status, ${money(s.price)}',
      excludeSemantics: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: s.available ? () => onTap(s) : null,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isPicked
                    ? red
                    : s.isVip
                    ? gold
                    : const Color(0xFFB9C3D1),
              ),
            ),
            child: Text(
              s.label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: foreground,
                decoration: s.available ? null : TextDecoration.lineThrough,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
