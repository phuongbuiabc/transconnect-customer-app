import 'package:flutter/material.dart';
import '../../../../shared/widgets/notice.dart';
import '../../models/booking_models.dart';
import '../controllers/my_bookings_controller.dart';

/// Tab "Vé của tôi": chuyến sắp đi và lịch sử; nút tìm chuyến mới.
class MyBookingsScreen extends StatefulWidget {
  final MyBookingsController controller;
  final VoidCallback onFindTrips;
  final void Function(Booking booking) onOpen;
  const MyBookingsScreen({
    super.key,
    required this.controller,
    required this.onFindTrips,
    required this.onOpen,
  });
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  bool showPast = false;
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.controller.load();
    });
  }

  void changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final theme = Theme.of(context);
    final upcoming = c.upcoming, past = c.past;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Vé của tôi',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: widget.onFindTrips,
          icon: const Icon(Icons.directions_bus_outlined),
          label: const Text('Tìm chuyến xe khách'),
        ),
        const SizedBox(height: 20),
        if (c.loading) const LinearProgressIndicator(),
        if (c.error != null) ...[
          Notice(c.error!, failure: true),
          TextButton(onPressed: c.load, child: const Text('Thử lại')),
        ],
        if (c.items != null && c.items!.isEmpty)
          const Notice('Bạn chưa có đặt chỗ nào.'),
        if (upcoming.isNotEmpty) ...[
          Text('Sắp đi', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final b in upcoming)
            _BookingTile(booking: b, onTap: () => widget.onOpen(b)),
        ],
        if (past.isNotEmpty) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: () => setState(() => showPast = !showPast),
            icon: Icon(showPast ? Icons.expand_less : Icons.expand_more),
            label: Text('Đã qua / đã hủy (${past.length})'),
          ),
          if (showPast)
            for (final b in past)
              _BookingTile(booking: b, onTap: () => widget.onOpen(b)),
        ],
      ],
    );
  }
}

class _BookingTile extends StatelessWidget {
  final Booking booking;
  final VoidCallback onTap;
  const _BookingTile({required this.booking, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final b = booking;
    final theme = Theme.of(context);
    final attention = b.status == 'Held';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: Icon(
          b.status == 'Confirmed'
              ? Icons.confirmation_number_outlined
              : b.active
              ? Icons.hourglass_top
              : Icons.history,
          color: attention ? theme.colorScheme.primary : null,
        ),
        title: Text(
          '${vnDateTime(b.plannedPickupAt)} · ${b.fromName} → ${b.toName}',
        ),
        subtitle: Text(
          '${b.statusLabel} · ${b.seats.isEmpty ? '${b.passengerCount} khách' : 'ghế ${b.seats.join(', ')}'}'
          '${attention ? ' · cần xác nhận' : ''}',
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
