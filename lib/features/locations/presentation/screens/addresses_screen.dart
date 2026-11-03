import 'package:flutter/material.dart';
import '../../models/customer_address.dart';
import '../controllers/locations_controller.dart';
import 'address_form_screen.dart';
import '../../../../shared/widgets/map_actions.dart';

class AddressesScreen extends StatefulWidget {
  final LocationsController controller;
  const AddressesScreen({super.key, required this.controller});
  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  @override
  void initState() {
    super.initState();
    widget.controller.load();
  }

  Future<void> edit([CustomerAddress? address]) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            AddressFormScreen(controller: widget.controller, initial: address),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final state = widget.controller;
      return Scaffold(
        appBar: AppBar(title: const Text('Địa chỉ đã lưu')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Địa chỉ này chỉ dành cho tài khoản của bạn.'),
                FilledButton(
                  onPressed: state.busy || state.loading ? null : edit,
                  child: const Text('Thêm địa chỉ'),
                ),
                if (state.loading) const LinearProgressIndicator(),
                if (state.error != null) ...[
                  Text(state.error!, style: const TextStyle(color: Colors.red)),
                  TextButton(
                    onPressed: state.load,
                    child: const Text('Thử lại'),
                  ),
                ],
                if (!state.loading &&
                    state.error == null &&
                    state.addresses.isEmpty)
                  const Text('Bạn chưa lưu địa chỉ nào.'),
                for (final item in state.addresses)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label?.isNotEmpty == true
                                ? item.label!
                                : 'Địa chỉ',
                          ),
                          Text(item.addressDetail),
                          if (MapLinks.valid(item.latitude, item.longitude))
                            MapActions(
                              latitude: item.latitude,
                              longitude: item.longitude,
                            ),
                          Text(
                            item.confirmationMethod == null
                                ? 'Chưa xác nhận vị trí chính xác'
                                : 'Đã xác nhận: ${item.latitude}, ${item.longitude}',
                          ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed: state.busy ? null : () => edit(item),
                                child: const Text('Xem / sửa'),
                              ),
                              TextButton(
                                onPressed: state.busy
                                    ? null
                                    : () async {
                                        final approved = await showDialog<bool>(
                                          context: context,
                                          builder: (context) => AlertDialog(
                                            title: const Text(
                                              'Ngừng dùng địa chỉ?',
                                            ),
                                            content: const Text(
                                              'Địa chỉ sẽ được gỡ khỏi sổ địa chỉ của bạn.',
                                            ),
                                            actions: [
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  false,
                                                ),
                                                child: const Text('Giữ lại'),
                                              ),
                                              TextButton(
                                                onPressed: () => Navigator.pop(
                                                  context,
                                                  true,
                                                ),
                                                child: const Text('Ngừng dùng'),
                                              ),
                                            ],
                                          ),
                                        );
                                        if (approved == true) {
                                          await state.archive(item);
                                        }
                                      },
                                child: const Text('Ngừng dùng'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
