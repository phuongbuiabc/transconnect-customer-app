import 'dart:async';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/errors/api_exception.dart';
import '../../../../shared/widgets/notice.dart';
import '../../../../shared/widgets/panel.dart';
import '../../data/booking_repository.dart';
import '../../models/booking_models.dart';

/// Chi tiết một đặt chỗ: giữ chỗ còn bao lâu, xác nhận, hủy, vé QR từng ghế.
class BookingDetailScreen extends StatefulWidget {
  final BookingRepository repository;
  final String code;
  final Booking? initial;
  const BookingDetailScreen({
    super.key,
    required this.repository,
    required this.code,
    this.initial,
  });
  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking? booking = widget.initial;
  bool loading = false, busy = false;
  String? error;
  Timer? ticker;

  @override
  void initState() {
    super.initState();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && booking?.status == 'Held') setState(() {});
    });
    load();
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    setState(() => loading = true);
    try {
      final next = await widget.repository.get(widget.code);
      if (mounted) setState(() => booking = next);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> act(Future<Booking> Function(Booking b) action) async {
    final b = booking;
    if (b == null || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final next = await action(b);
      if (mounted) setState(() => booking = next);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(
        () => error = e.code == 'HOLD_EXPIRED'
            ? 'Đã hết thời gian giữ chỗ. Vui lòng đặt lại.'
            : e.toString(),
      );
      await load();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> cancel() async {
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hủy đặt chỗ?'),
        content: TextField(
          controller: reason,
          maxLength: 500,
          decoration: const InputDecoration(
            labelText: 'Lý do (không bắt buộc)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Giữ lại'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Hủy đặt chỗ'),
          ),
        ],
      ),
    );
    final text = reason.text.trim();
    reason.dispose();
    if (ok == true) await act((b) => widget.repository.cancel(b, text));
  }

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Scaffold(
      appBar: AppBar(
        title: Text('Đặt chỗ ${widget.code}'),
        actions: [
          IconButton(
            tooltip: 'Làm mới',
            onPressed: loading ? null : load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: RefreshIndicator(
              onRefresh: load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  if (loading) const LinearProgressIndicator(),
                  if (error != null) ...[
                    Notice(error!, failure: true),
                    const SizedBox(height: 12),
                  ],
                  if (b != null) ..._content(context, b),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, Booking b) {
    final theme = Theme.of(context);
    final muted = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    final now = DateTime.now().toUtc();
    final holdLeft = b.holdExpiresAt?.difference(now);
    return [
      Text(
        b.statusLabel,
        style: theme.textTheme.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          color: b.active ? null : theme.colorScheme.error,
        ),
      ),
      const SizedBox(height: 8),
      if (b.status == 'Held' && holdLeft != null) ...[
        Notice(
          holdLeft.isNegative
              ? 'Đã hết thời gian giữ chỗ.'
              : 'Ghế đang được giữ cho bạn. Xác nhận trong ${remaining(holdLeft)} nữa.',
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy || holdLeft.isNegative
              ? null
              : () => act(widget.repository.confirm),
          child: Text('Xác nhận đặt vé · ${money(b.totalAmount)}'),
        ),
        const SizedBox(height: 12),
      ],
      if (b.status == 'Requested') ...[
        Notice(
          'Đã gửi yêu cầu. Nhà xe sẽ xếp ghế và trả lời'
          '${b.decisionDueAt != null ? ' trước ${vnDateTime(b.decisionDueAt!)}' : ''}.',
        ),
        const SizedBox(height: 12),
      ],
      if (b.cancelReason != null) ...[
        Text('Lý do: ${b.cancelReason}'),
        const SizedBox(height: 12),
      ],
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${b.organizationName ?? ''}${b.routeName != null ? ' · ${b.routeName}' : ''}',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('Đón ${vnDateTime(b.plannedPickupAt)} tại ${b.fromName}'),
            Text('Xuống khoảng ${vnTime(b.plannedDropoffAt)} tại ${b.toName}'),
            const SizedBox(height: 8),
            Text(
              b.seats.isEmpty
                  ? '${b.passengerCount} khách · nhà xe sẽ xếp ghế'
                  : 'Ghế ${b.seats.join(', ')}',
            ),
            Text('Tổng ${money(b.totalAmount)}'),
            Text(b.paymentNote, style: muted),
            const SizedBox(height: 8),
            Text('Liên hệ: ${b.contactName} · ${b.contactPhone}', style: muted),
            if (b.note != null && b.note!.isNotEmpty)
              Text('Ghi chú: ${b.note}', style: muted),
          ],
        ),
      ),
      if (b.tickets.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Vé lên xe', style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text('Đưa mã QR cho tổ lái khi lên xe. Mỗi ghế một vé.', style: muted),
        const SizedBox(height: 12),
        for (final t in b.tickets) _TicketCard(ticket: t),
      ],
      const SizedBox(height: 20),
      if (b.status == 'Confirmed' && b.cancelDeadline != null)
        Text(
          b.canCancel
              ? 'Bạn có thể tự hủy trước ${vnDateTime(b.cancelDeadline!)}.'
              : 'Đã quá hạn tự hủy. Liên hệ nhà xe nếu cần đổi.',
          style: muted,
        ),
      if (b.canCancel || b.status == 'Requested' || b.status == 'Held')
        OutlinedButton(
          onPressed: busy ? null : cancel,
          child: const Text('Hủy đặt chỗ'),
        ),
    ];
  }
}

class _TicketCard extends StatelessWidget {
  final Ticket ticket;
  const _TicketCard({required this.ticket});
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(6),
            child: QrImageView(
              data: ticket.qrPayload,
              size: 140,
              backgroundColor: Colors.white,
              semanticsLabel: 'Mã QR vé ${ticket.ticketCode}',
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ghế ${ticket.seatLabel}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                SelectableText(
                  ticket.ticketCode,
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  boardingLabels[ticket.boardingStatus] ??
                      ticket.boardingStatus,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
