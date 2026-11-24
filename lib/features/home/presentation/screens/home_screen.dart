import 'package:flutter/material.dart';
import 'package:transconnect_customer_app/shared/widgets/panel.dart';
import 'package:transconnect_customer_app/features/home/presentation/widgets/service_card.dart';
import 'package:transconnect_customer_app/features/auth/presentation/controllers/auth_controller.dart';

class HomeScreen extends StatelessWidget {
  final AuthController api;
  final VoidCallback onOpenAccount;
  final VoidCallback? onFindTrips;
  const HomeScreen({
    super.key,
    required this.api,
    required this.onOpenAccount,
    this.onFindTrips,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        'Xin chào, ' + (api.user?.fullName ?? 'bạn'),
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 16),
      const SizedBox(height: 8),
      const Text(
        'Khám phá dịch vụ',
        style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      const Text(
        'Đặt vé xe khách tuyến cố định đã mở. Các dịch vụ khác đang phát triển.',
        style: TextStyle(height: 1.5),
      ),
      const SizedBox(height: 16),
      ServiceCard(
        icon: Icons.directions_bus_outlined,
        title: 'Xe khách',
        description:
            'Tìm chuyến theo điểm đón, điểm xuống và đặt chỗ trên tuyến cố định.',
        status: 'Đã mở đặt vé',
        onTap: onFindTrips,
      ),
      const ServiceCard(
        icon: Icons.local_shipping_outlined,
        title: 'Xe tải chở hàng',
        description:
            'Định hướng vận chuyển hàng hóa theo chuyến hoặc ghép tải.',
      ),
      const ServiceCard(
        icon: Icons.airport_shuttle_outlined,
        title: 'Xe hợp đồng',
        description:
            'Định hướng thuê xe trọn chuyến cho gia đình, nhóm và doanh nghiệp.',
      ),
      if (!api.verified) ...[
        const SizedBox(height: 8),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Hoàn tất tài khoản',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              const Text('Xác thực email để hoàn tất thông tin đăng ký.'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onOpenAccount,
                child: const Text('Xác thực ngay'),
              ),
            ],
          ),
        ),
      ],
    ],
  );
}
