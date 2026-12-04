import 'package:flutter/material.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../places/data/places_repository.dart';
import '../../../places/models/transport_place.dart';
import '../../data/booking_repository.dart';
import '../../models/booking_models.dart';
import 'trip_booking_screen.dart';

/// Tìm chuyến xe khách theo điểm đón, điểm xuống và ngày đi (giờ Việt Nam).
class TripSearchScreen extends StatefulWidget {
  final BookingRepository repository;
  final PlacesRepository places;
  final String contactName;
  final String? contactPhone;
  final void Function(Booking booking) onBooked;

  /// Giá trị điền sẵn từ ô tìm nhanh ở trang chủ; đủ hai điểm thì tìm ngay.
  final TransportPlace? initialFrom, initialTo;
  final DateTime? initialDay;
  const TripSearchScreen({
    super.key,
    required this.repository,
    required this.places,
    required this.contactName,
    required this.contactPhone,
    required this.onBooked,
    this.initialFrom,
    this.initialTo,
    this.initialDay,
  });
  @override
  State<TripSearchScreen> createState() => _TripSearchScreenState();
}

class _TripSearchScreenState extends State<TripSearchScreen> {
  late TransportPlace? from = widget.initialFrom, to = widget.initialTo;
  late DateTime day = widget.initialDay ?? toVietnam(DateTime.now().toUtc());
  List<TripOffer>? results;
  String? error;
  bool loading = false;
  int _revision = 0;

  DateTime get today => toVietnam(DateTime.now().toUtc());

  @override
  void initState() {
    super.initState();
    if (from != null && to != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) search();
      });
    }
  }

  Future<void> pick(bool isFrom) async {
    final place = await pickTransportPlace(
      context,
      widget.places,
      isFrom ? 'Điểm đón' : 'Điểm xuống',
    );
    if (place == null || !mounted) return;
    setState(() {
      if (isFrom) {
        from = place;
      } else {
        to = place;
      }
      results = null;
    });
  }

  Future<void> search() async {
    if (from == null || to == null) return;
    if (from!.id == to!.id) {
      setState(() => error = 'Điểm đón và điểm xuống phải khác nhau.');
      return;
    }
    final revision = ++_revision;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final found = await widget.repository.search(
        from!.id,
        to!.id,
        isoDate(day),
      );
      if (!mounted || revision != _revision) return;
      setState(() => results = found);
    } catch (e) {
      if (mounted && revision == _revision) {
        setState(() {
          error = e.toString();
          results = null;
        });
      }
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  Future<void> open(TripOffer offer) async {
    final booking = await Navigator.of(context).push<Booking>(
      MaterialPageRoute(
        builder: (_) => TripBookingScreen(
          repository: widget.repository,
          offer: offer,
          contactName: widget.contactName,
          contactPhone: widget.contactPhone,
        ),
      ),
    );
    if (booking != null && mounted) {
      Navigator.of(context).pop();
      widget.onBooked(booking);
    } else if (mounted) {
      search();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dates = List.generate(14, (i) {
      final t = today.add(Duration(days: i));
      return DateTime(t.year, t.month, t.day);
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Tìm chuyến xe khách')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _PlaceField(
                  icon: Icons.trip_origin,
                  label: 'Điểm đón',
                  place: from,
                  onTap: () => pick(true),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Đổi chiều',
                    onPressed: from == null && to == null
                        ? null
                        : () => setState(() {
                            final t = from;
                            from = to;
                            to = t;
                            results = null;
                          }),
                    icon: const Icon(Icons.swap_vert),
                  ),
                ),
                _PlaceField(
                  icon: Icons.place_outlined,
                  label: 'Điểm xuống',
                  place: to,
                  onTap: () => pick(false),
                ),
                const SizedBox(height: 16),
                Text('Ngày đi', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                SizedBox(
                  height: 64,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: dates.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final d = dates[i];
                      final selected =
                          d.year == day.year &&
                          d.month == day.month &&
                          d.day == day.day;
                      return ChoiceChip(
                        selected: selected,
                        label: Text(
                          i == 0
                              ? 'Hôm nay\n${d.day}/${d.month}'
                              : '${_weekday(d)}\n${d.day}/${d.month}',
                          textAlign: TextAlign.center,
                        ),
                        onSelected: (_) {
                          setState(() => day = d);
                          if (from != null && to != null) search();
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: loading || from == null || to == null
                      ? null
                      : search,
                  icon: const Icon(Icons.search),
                  label: const Text('Tìm chuyến'),
                ),
                const SizedBox(height: 20),
                if (loading) const LinearProgressIndicator(),
                if (error != null) Notice(error!, failure: true),
                if (results != null && results!.isEmpty)
                  const Notice(
                    'Không có chuyến nào đi qua hai điểm này trong ngày đã chọn. Thử ngày khác hoặc điểm gần đó.',
                  ),
                ...?results?.map(
                  (o) => _OfferCard(offer: o, onTap: () => open(o)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _weekday(DateTime d) =>
    d.weekday == DateTime.sunday ? 'CN' : 'T${d.weekday + 1}';

class _PlaceField extends StatelessWidget {
  final IconData icon;
  final String label;
  final TransportPlace? place;
  final VoidCallback onTap;
  const _PlaceField({
    required this.icon,
    required this.label,
    required this.place,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: InputDecorator(
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      child: Text(
        place?.name ?? 'Chọn bến hoặc điểm đón/trả',
        style: place == null
            ? TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)
            : null,
      ),
    ),
  );
}

class _OfferCard extends StatelessWidget {
  final TripOffer offer;
  final VoidCallback onTap;
  const _OfferCard({required this.offer, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final d = offer.duration;
    final seatsText = offer.isRequest
        ? 'Nhà xe xác nhận chỗ'
        : offer.availableSeats == null
        ? ''
        : 'Còn ${offer.availableSeats} chỗ';
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: offer.bookable ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    vnTime(offer.plannedPickupAt),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '— ${d.inHours}h${(d.inMinutes % 60).toString().padLeft(2, '0')} —',
                      style: TextStyle(color: muted),
                    ),
                  ),
                  Text(
                    vnTime(offer.plannedDropoffAt),
                    style: theme.textTheme.titleLarge,
                  ),
                  const Spacer(),
                  if (offer.price != null)
                    Text(
                      money(offer.price!),
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text('${offer.fromName} → ${offer.toName}'),
              const SizedBox(height: 4),
              Text(
                '${offer.organizationName} · ${offer.routeName}',
                style: TextStyle(color: muted),
              ),
              if (offer.delayMinutes > 0)
                Text(
                  'Nhà xe báo trễ ${offer.delayMinutes} phút',
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              const SizedBox(height: 8),
              Text(
                offer.bookable
                    ? seatsText
                    : (offer.unavailableReason ?? 'Không bán vé online'),
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: offer.bookable ? null : muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mở bottom sheet chọn điểm VieGo; dùng chung cho màn tìm chuyến và trang chủ.
Future<TransportPlace?> pickTransportPlace(
  BuildContext context,
  PlacesRepository places,
  String title,
) => showModalBottomSheet<TransportPlace>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => _PlacePicker(places: places, title: title),
);

/// Chọn điểm VieGo (`/locations/shared`) theo tên hoặc địa chỉ.
class _PlacePicker extends StatefulWidget {
  final PlacesRepository places;
  final String title;
  const _PlacePicker({required this.places, required this.title});
  @override
  State<_PlacePicker> createState() => _PlacePickerState();
}

class _PlacePickerState extends State<_PlacePicker> {
  final query = TextEditingController();
  List<TransportPlace> items = [];
  bool loading = false;
  String? error;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    run('');
  }

  @override
  void dispose() {
    query.dispose();
    super.dispose();
  }

  Future<void> run(String value) async {
    final revision = ++_revision;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await widget.places.search(value.trim(), 1);
      if (!mounted || revision != _revision) return;
      setState(() => items = result.items);
    } catch (e) {
      if (mounted && revision == _revision) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted && revision == _revision) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(
      left: 20,
      right: 20,
      top: 20,
      bottom: MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SizedBox(
      height: MediaQuery.of(context).size.height * 0.7,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 12),
          TextField(
            controller: query,
            autofocus: true,
            maxLength: 100,
            textInputAction: TextInputAction.search,
            onSubmitted: run,
            onChanged: (v) {
              if (v.trim().length >= 2 || v.isEmpty) run(v);
            },
            decoration: const InputDecoration(
              hintText: 'Ví dụ: Bến xe Miền Đông',
              prefixIcon: Icon(Icons.search),
              counterText: '',
            ),
          ),
          if (loading) const LinearProgressIndicator(),
          if (error != null) Notice(error!, failure: true),
          Expanded(
            child: ListView(
              children: [
                for (final p in items)
                  ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: Text(p.name),
                    subtitle: Text(p.address),
                    onTap: () => Navigator.pop(context, p),
                  ),
                if (!loading && items.isEmpty && error == null)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Không tìm thấy điểm phù hợp.'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
