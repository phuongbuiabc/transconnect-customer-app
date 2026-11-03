import 'package:flutter/material.dart';
import '../../models/place_candidate.dart';
import '../controllers/place_search_controller.dart';

class PlaceSearch extends StatefulWidget {
  final PlaceSearchController controller;
  final ValueChanged<PlaceCandidate> onSelected;
  const PlaceSearch({
    super.key,
    required this.controller,
    required this.onSelected,
  });
  @override
  State<PlaceSearch> createState() => _PlaceSearchState();
}

class _PlaceSearchState extends State<PlaceSearch> {
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      final state = widget.controller;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          Text(
            'Tìm địa điểm công cộng',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text(
            'Chỉ tìm tên địa điểm công cộng; không nhập địa chỉ riêng hoặc thông tin cá nhân. Kết quả từ OpenStreetMap, cần kiểm tra lại vị trí.',
          ),
          const SizedBox(height: 12),
          TextField(
            controller: input,
            maxLength: 200,
            textInputAction: TextInputAction.search,
            onChanged: (_) => state.clear(),
            onSubmitted: state.loading ? null : state.search,
            decoration: const InputDecoration(
              labelText: 'Tên địa điểm công cộng',
              hintText: 'Ví dụ: Bến xe Miền Đông mới',
            ),
          ),
          OutlinedButton.icon(
            onPressed: state.loading
                ? null
                : () {
                    FocusScope.of(context).unfocus();
                    state.search(input.text);
                  },
            icon: const Icon(Icons.search),
            label: const Text('Tìm trên OpenStreetMap'),
          ),
          if (state.loading) const LinearProgressIndicator(),
          if (state.error != null)
            Text(
              state.error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (state.searched && state.items.isEmpty)
            const Text('Không tìm thấy địa điểm. Thử tên hoặc khu vực khác.'),
          for (final item in state.items)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(item.name),
              subtitle: Text(item.displayName),
              trailing: const Icon(Icons.add_location_alt_outlined),
              onTap: () {
                widget.onSelected(item);
                state.clear();
              },
            ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              '© OpenStreetMap contributors · openstreetmap.org/copyright',
            ),
          ),
        ],
      );
    },
  );
}
