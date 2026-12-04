import 'package:flutter/material.dart';
import 'package:transconnect_customer_app/shared/widgets/panel.dart';
import '../../../places/data/places_repository.dart';
import '../../../places/models/transport_place.dart';
import '../../models/booking_models.dart';
import '../screens/trip_search_screen.dart';

typedef FindTrips =
    void Function(TransportPlace? from, TransportPlace? to, DateTime day);

/// Ô tìm chuyến nhanh trên trang chủ; mở TripSearchScreen với giá trị đã chọn.
class QuickTripSearch extends StatefulWidget {
  final PlacesRepository places;
  final FindTrips onSearch;
  const QuickTripSearch({
    super.key,
    required this.places,
    required this.onSearch,
  });
  @override
  State<QuickTripSearch> createState() => _QuickTripSearchState();
}

class _QuickTripSearchState extends State<QuickTripSearch> {
  TransportPlace? from, to;
  late DateTime day = _today;

  static DateTime get _today {
    final t = toVietnam(DateTime.now().toUtc());
    return DateTime(t.year, t.month, t.day);
  }

  Future<void> pick(bool isFrom) async {
    final place = await pickTransportPlace(
      context,
      widget.places,
      isFrom ? 'Điểm đón' : 'Điểm xuống',
    );
    if (place == null || !mounted) return;
    setState(() => isFrom ? from = place : to = place);
  }

  Future<void> pickDate() async {
    final today = _today;
    final picked = await showDatePicker(
      context: context,
      initialDate: day,
      firstDate: today,
      // Màn tìm chuyến chỉ cho chọn 14 ngày tới.
      lastDate: today.add(const Duration(days: 13)),
    );
    if (picked != null && mounted) {
      setState(() => day = DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = _today;
    final tomorrow = today.add(const Duration(days: 1));
    final custom = day != today && day != tomorrow;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.directions_bus_outlined,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                'Đặt vé xe khách',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    _PlaceButton(
                      icon: Icons.trip_origin,
                      label: 'Điểm đón',
                      place: from,
                      onTap: () => pick(true),
                    ),
                    const SizedBox(height: 8),
                    _PlaceButton(
                      icon: Icons.place_outlined,
                      label: 'Điểm xuống',
                      place: to,
                      onTap: () => pick(false),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Đổi chiều',
                onPressed: from == null && to == null
                    ? null
                    : () => setState(() {
                        final t = from;
                        from = to;
                        to = t;
                      }),
                icon: const Icon(Icons.swap_vert),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Hôm nay'),
                selected: day == today,
                onSelected: (_) => setState(() => day = today),
              ),
              ChoiceChip(
                label: const Text('Ngày mai'),
                selected: day == tomorrow,
                onSelected: (_) => setState(() => day = tomorrow),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                label: Text(custom ? '${day.day}/${day.month}' : 'Chọn ngày'),
                selected: custom,
                onSelected: (_) => pickDate(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => widget.onSearch(from, to, day),
            icon: const Icon(Icons.search),
            label: const Text('Tìm chuyến'),
          ),
        ],
      ),
    );
  }
}

class _PlaceButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final TransportPlace? place;
  final VoidCallback onTap;
  const _PlaceButton({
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
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        isDense: true,
      ),
      child: Text(
        place?.name ?? 'Chọn bến hoặc điểm đón/trả',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: place == null
            ? TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant)
            : null,
      ),
    ),
  );
}
