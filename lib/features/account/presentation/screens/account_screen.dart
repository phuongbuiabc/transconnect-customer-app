import 'package:flutter/material.dart';
import 'edit_account_screen.dart';
import 'package:transconnect_customer_app/shared/theme/app_theme.dart';
import 'package:transconnect_customer_app/shared/widgets/panel.dart';
import 'package:transconnect_customer_app/features/auth/presentation/screens/email_verification.dart';
import 'package:transconnect_customer_app/features/auth/presentation/controllers/auth_controller.dart';

/// Tab Tài khoản: hồ sơ + nhóm "Cá nhân". Địa chỉ đã lưu và tra cứu bến là
/// màn hình của feature khác, app truyền callback vào (không import chéo).
class AccountScreen extends StatelessWidget {
  final AuthController api;
  final VoidCallback onLogout;
  final VoidCallback? onOpenAddresses, onOpenPlaces;
  const AccountScreen({
    super.key,
    required this.api,
    required this.onLogout,
    this.onOpenAddresses,
    this.onOpenPlaces,
  });
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.account_circle_outlined, size: 52, color: red),
            const SizedBox(height: 16),
            Text(
              api.user?.fullName ?? '',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Text('Email', style: Theme.of(context).textTheme.labelLarge),
            SelectableText(api.user?.email ?? ''),
            const SizedBox(height: 16),
            Text(
              'Số điện thoại',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            Text(api.user?.phoneNumber ?? 'Chưa cung cấp'),
            const SizedBox(height: 16),
            Chip(
              avatar: Icon(
                api.verified ? Icons.verified_outlined : Icons.mail_outline,
              ),
              label: Text(
                api.verified ? 'Email đã xác thực' : 'Email chưa xác thực',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      if (!api.verified && api.user != null) ...[
        EmailVerification(api: api),
        const SizedBox(height: 20),
      ],
      Text('Cá nhân', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Card(
        margin: EdgeInsets.zero,
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Sửa thông tin / đổi mật khẩu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EditAccountScreen(api: api),
                ),
              ),
            ),
            if (onOpenAddresses != null)
              ListTile(
                leading: const Icon(Icons.bookmark_border),
                title: const Text('Địa chỉ đã lưu'),
                subtitle: const Text('Nhà, cơ quan và nơi hay đến'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenAddresses,
              ),
            if (onOpenPlaces != null)
              ListTile(
                leading: const Icon(Icons.travel_explore),
                title: const Text('Tra cứu bến & điểm đón'),
                subtitle: const Text('Địa chỉ, chỉ đường tới điểm VieGo'),
                trailing: const Icon(Icons.chevron_right),
                onTap: onOpenPlaces,
              ),
          ],
        ),
      ),
      const SizedBox(height: 20),
      OutlinedButton.icon(
        onPressed: onLogout,
        icon: const Icon(Icons.logout),
        label: const Text('Đăng xuất'),
      ),
    ],
  );
}
