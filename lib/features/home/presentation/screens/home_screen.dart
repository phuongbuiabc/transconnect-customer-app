import 'package:flutter/material.dart';
import 'package:transconnect_customer_app/features/auth/presentation/controllers/auth_controller.dart';

/// Trang chủ: lời chào, nhắc xác thực, ô tìm chuyến, chuyến sắp tới, hành trình.
/// Hai khối nghiệp vụ do app (CustomerShell) compose từ feature booking.
class HomeScreen extends StatelessWidget {
  final AuthController api;
  final VoidCallback onOpenAccount;
  final Widget search, upcoming;

  /// Thống kê hành trình + tuyến quen; tự ẩn khi chưa có dữ liệu.
  final Widget? insights;
  const HomeScreen({
    super.key,
    required this.api,
    required this.onOpenAccount,
    required this.search,
    required this.upcoming,
    this.insights,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = api.user?.fullName.trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          name.isEmpty ? 'Xin chào!' : 'Xin chào, $name',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text('Hôm nay bạn muốn đi đâu?', style: theme.textTheme.bodyLarge),
        if (!api.verified) ...[
          const SizedBox(height: 12),
          _VerifyBanner(onTap: onOpenAccount),
        ],
        const SizedBox(height: 20),
        search,
        const SizedBox(height: 24),
        upcoming,
        if (insights != null) ...[const SizedBox(height: 24), insights!],
        const SizedBox(height: 24),
        Text('Dịch vụ khác', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _ComingSoon(Icons.local_shipping_outlined, 'Xe tải chở hàng'),
            _ComingSoon(Icons.airport_shuttle_outlined, 'Xe hợp đồng'),
          ],
        ),
      ],
    );
  }
}

class _VerifyBanner extends StatelessWidget {
  final VoidCallback onTap;
  const _VerifyBanner({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.secondaryContainer,
    borderRadius: BorderRadius.circular(12),
    child: ListTile(
      leading: const Icon(Icons.mark_email_unread_outlined),
      title: const Text('Email chưa xác thực'),
      trailing: TextButton(onPressed: onTap, child: const Text('Xác thực')),
    ),
  );
}

class _ComingSoon extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ComingSoon(this.icon, this.label);
  @override
  Widget build(BuildContext context) =>
      Chip(avatar: Icon(icon, size: 18), label: Text('$label · sắp ra mắt'));
}
