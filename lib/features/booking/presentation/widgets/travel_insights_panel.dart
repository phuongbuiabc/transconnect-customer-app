import 'package:flutter/material.dart';
import '../../../places/data/places_repository.dart';
import '../../data/route_places.dart';
import '../../models/booking_models.dart';
import '../../models/trip_insights.dart';
import '../controllers/my_bookings_controller.dart';
import 'quick_trip_search.dart';

/// Trang chủ: "Hành trình của tôi" (thống kê từ vé đã đi) và "Đặt lại tuyến quen".
/// Ẩn khi khách chưa có booking nào.
class TravelInsightsPanel extends StatefulWidget {
  final MyBookingsController controller;
  final PlacesRepository places;
  final FindTrips onSearch;
  const TravelInsightsPanel({
    super.key,
    required this.controller,
    required this.places,
    required this.onSearch,
  });
  @override
  State<TravelInsightsPanel> createState() => _TravelInsightsPanelState();
}

class _TravelInsightsPanelState extends State<TravelInsightsPanel> {
  FrequentRoute? resolving;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(changed);
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(changed);
    super.dispose();
  }

  Future<void> rebook(FrequentRoute route) async {
    if (resolving != null) return;
    setState(() => resolving = route);
    try {
      final found = await Future.wait([
        findPlaceByName(widget.places, route.fromName),
        findPlaceByName(widget.places, route.toName),
      ]);
      if (!mounted) return;
      if (found.any((p) => p == null)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Một điểm của tuyến này không còn trong danh sách VieGo. Hãy chọn lại.',
            ),
          ),
        );
      }
      final t = toVietnam(DateTime.now().toUtc());
      widget.onSearch(found[0], found[1], DateTime(t.year, t.month, t.day));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => resolving = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.controller.items;
    if (items == null || items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final stats = travelStats(items);
    final routes = frequentRoutes(items);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Hành trình của tôi', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (stats.isEmpty)
          Text(
            'Sau chuyến đi đầu tiên, số chuyến, thời gian trên xe và nơi bạn đã đến sẽ hiện ở đây.',
            style: TextStyle(color: muted),
          )
        else ...[
          Row(
            children: [
              _StatTile(value: '${stats.trips}', label: 'chuyến đã đi'),
              const SizedBox(width: 8),
              _StatTile(value: travelDuration(stats.onRoad), label: 'trên xe'),
              const SizedBox(width: 8),
              _StatTile(value: '${stats.destinations}', label: 'nơi đã đến'),
            ],
          ),
          if (stats.topRoute != null) ...[
            const SizedBox(height: 8),
            Text(
              'Tuyến hay đi: ${stats.topRoute!.fromName} → ${stats.topRoute!.toName}'
              ' (${stats.topRoute!.count} lần)',
              style: TextStyle(color: muted),
            ),
          ],
        ],
        if (routes.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Đặt lại tuyến quen', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                for (final r in routes)
                  ListTile(
                    leading: const Icon(Icons.replay),
                    title: Text('${r.fromName} → ${r.toName}'),
                    subtitle: Text(
                      'Đã đặt ${r.count} lần · gần nhất ${vnDate(r.lastAt)}',
                    ),
                    trailing: identical(resolving, r)
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.search),
                    onTap: resolving == null ? () => rebook(r) : null,
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value, label;
  const _StatTile({required this.value, required this.label});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
