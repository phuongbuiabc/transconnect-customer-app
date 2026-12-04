import 'package:flutter/material.dart';
import '../../models/booking_models.dart';
import '../controllers/my_bookings_controller.dart';

/// Chuyến gần nhất chưa chạy (Requested/Held/Confirmed) cho trang chủ.
class UpcomingTripPanel extends StatefulWidget {
  final MyBookingsController controller;
  final VoidCallback onOpenAll;
  final void Function(Booking booking) onOpen;
  const UpcomingTripPanel({
    super.key,
    required this.controller,
    required this.onOpenAll,
    required this.onOpen,
  });
  @override
  State<UpcomingTripPanel> createState() => _UpcomingTripPanelState();
}

class _UpcomingTripPanelState extends State<UpcomingTripPanel> {
  @override
  void initState() {
    super.initState();
    widget.controller.addListener(changed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.controller.items == null) widget.controller.load();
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
    final theme = Theme.of(context);
    final c = widget.controller;
    final upcoming = c.upcoming;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text('Chuyến sắp tới', style: theme.textTheme.titleMedium),
            const Spacer(),
            if (upcoming.length > 1)
              TextButton(
                onPressed: widget.onOpenAll,
                child: Text('Xem tất cả (${upcoming.length})'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (c.loading && c.items == null)
          const LinearProgressIndicator()
        else if (c.error != null && c.items == null)
          TextButton.icon(
            onPressed: c.load,
            icon: const Icon(Icons.refresh),
            label: const Text('Chưa tải được vé. Thử lại'),
          )
        else if (upcoming.isEmpty)
          Text(
            'Bạn chưa có chuyến nào sắp đi. Chọn điểm đón, điểm xuống ở trên để đặt vé.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
          )
        else
          _NextTripCard(
            booking: upcoming.first,
            onTap: () => widget.onOpen(upcoming.first),
          ),
      ],
    );
  }
}

class _NextTripCard extends StatelessWidget {
  final Booking booking;
  final VoidCallback onTap;
  const _NextTripCard({required this.booking, required this.onTap});

  String? _hint() {
    final b = booking;
    if (b.status == 'Held' && b.holdExpiresAt != null) {
      return 'Giữ chỗ đến ${vnDateTime(b.holdExpiresAt!)} — cần xác nhận';
    }
    if (b.status == 'Requested' && b.decisionDueAt != null) {
      return 'Nhà xe phản hồi trước ${vnDateTime(b.decisionDueAt!)}';
    }
    if (b.status == 'Confirmed' && b.tickets.isNotEmpty) {
      return 'Mở vé để xem mã QR lên xe';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final b = booking;
    final muted = theme.colorScheme.onSurfaceVariant;
    final hint = _hint();
    final attention = b.status != 'Confirmed';
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    vnTime(b.plannedPickupAt),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    vnDate(b.plannedPickupAt),
                    style: TextStyle(color: muted),
                  ),
                  const Spacer(),
                  Chip(
                    label: Text(b.statusLabel),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${b.fromName} → ${b.toName}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                [
                  if (b.organizationName != null) b.organizationName!,
                  b.seats.isEmpty
                      ? '${b.passengerCount} khách'
                      : 'Ghế ${b.seats.join(', ')}',
                ].join(' · '),
                style: TextStyle(color: muted),
              ),
              if (hint != null) ...[
                const SizedBox(height: 8),
                Text(
                  hint,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: attention ? theme.colorScheme.primary : null,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
