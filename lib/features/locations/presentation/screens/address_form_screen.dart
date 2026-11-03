import 'package:flutter/material.dart';
import '../../models/customer_address.dart';
import '../controllers/locations_controller.dart';
import '../widgets/location_map.dart';
import '../widgets/place_search.dart';
import '../controllers/place_search_controller.dart';

class AddressFormScreen extends StatefulWidget {
  final LocationsController controller;
  final CustomerAddress? initial;
  const AddressFormScreen({super.key, required this.controller, this.initial});
  @override
  State<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends State<AddressFormScreen> {
  late final placeSearch = PlaceSearchController(widget.controller.repository);
  final form = GlobalKey<FormState>();
  late final label = TextEditingController(text: widget.initial?.label);
  late final detail = TextEditingController(
    text: widget.initial?.addressDetail,
  );
  late final instructions = TextEditingController(
    text: widget.initial?.accessInstructions,
  );
  late final latitude = TextEditingController(
    text: widget.initial?.latitude?.toString(),
  );
  late final longitude = TextEditingController(
    text: widget.initial?.longitude?.toString(),
  );
  late String? province = widget.initial?.provinceCode,
      ward = widget.initial?.wardCode;
  List<AdministrativeUnit> wards = [];
  bool confirmed = false, loadingWards = false;
  String method = 'ManualCoordinates';
  String? error;
  int wardRevision = 0;
  late final sessionGeneration =
      widget.controller.repository.session.generation;

  @override
  void initState() {
    super.initState();
    if (province != null) loadWards(province!);
  }

  Future<void> loadWards(String code) async {
    final revision = ++wardRevision;
    setState(() {
      loadingWards = true;
      error = null;
    });
    try {
      final result = await widget.controller.wards(code);
      if (mounted && revision == wardRevision) setState(() => wards = result);
    } catch (e) {
      if (mounted && revision == wardRevision) {
        setState(() => error = e.toString());
      }
    } finally {
      if (mounted && revision == wardRevision) {
        setState(() => loadingWards = false);
      }
    }
  }

  double? coordinate(TextEditingController input, double bound) {
    final value = double.tryParse(input.text);
    return value != null && value.isFinite && value.abs() <= bound
        ? value
        : null;
  }

  Future<void> save() async {
    if (!form.currentState!.validate()) return;
    final lat = coordinate(latitude, 90), lon = coordinate(longitude, 180);
    if ((latitude.text.trim().isNotEmpty || longitude.text.trim().isNotEmpty) &&
        (lat == null || lon == null)) {
      setState(
        () => error = 'Cần nhập đủ vĩ độ [-90, 90] và kinh độ [-180, 180].',
      );
      return;
    }
    final unit = wards.where((item) => item.code == ward).firstOrNull;
    if (unit == null) {
      setState(
        () =>
            error = 'Vui lòng chọn tỉnh và xã/phường trong danh mục hiện hành.',
      );
      return;
    }
    final ok = await widget.controller.save({
      'datasetId': unit.datasetId,
      'provinceCode': province,
      'wardCode': ward,
      'addressDetail': detail.text,
      'label': label.text,
      'accessInstructions': instructions.text,
      'latitude': lat,
      'longitude': lon,
      'confirmationMethod': confirmed ? method : null,
      'version': widget.initial?.version ?? 0,
    }, widget.initial?.id);
    if (mounted && ok) Navigator.pop(context);
  }

  @override
  void dispose() {
    placeSearch.dispose();
    for (final input in [label, detail, instructions, latitude, longitude]) {
      input.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.controller,
    builder: (context, _) {
      if (!widget.controller.repository.session.signedIn ||
          widget.controller.repository.session.generation !=
              sessionGeneration) {
        return Scaffold(
          appBar: AppBar(title: const Text('Phiên đã thay đổi')),
          body: TextButton(
            onPressed: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Quay lại đăng nhập'),
          ),
        );
      }
      final provinces = widget.controller.provinces;
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.initial == null ? 'Thêm địa chỉ' : 'Sửa địa chỉ'),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (error ?? widget.controller.error
                      case final String message)
                    Text(message, style: const TextStyle(color: Colors.red)),
                  if (provinces.isEmpty)
                    const Text(
                      'Chưa có danh mục địa giới. Vui lòng thử tải lại từ sổ địa chỉ.',
                    ),
                  TextFormField(
                    controller: label,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Nhãn địa chỉ (tùy chọn)',
                    ),
                  ),
                  DropdownButtonFormField<String>(
                    initialValue: provinces.any((p) => p.code == province)
                        ? province
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Tỉnh/thành'),
                    items: provinces
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.code,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    validator: (value) =>
                        value == null ? 'Chọn tỉnh/thành' : null,
                    onChanged: (value) {
                      setState(() {
                        province = value;
                        ward = null;
                        wards = [];
                        confirmed = false;
                      });
                      if (value != null) loadWards(value);
                    },
                  ),
                  if (loadingWards) const LinearProgressIndicator(),
                  DropdownButtonFormField<String>(
                    key: ValueKey('$province:$ward:${wards.length}'),
                    initialValue: wards.any((w) => w.code == ward)
                        ? ward
                        : null,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Xã/phường/đặc khu',
                    ),
                    items: wards
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.code,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    validator: (value) =>
                        value == null ? 'Chọn xã/phường' : null,
                    onChanged: loadingWards
                        ? null
                        : (value) => setState(() {
                            ward = value;
                            confirmed = false;
                          }),
                  ),
                  TextFormField(
                    controller: detail,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      labelText: 'Địa chỉ chi tiết',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nhập địa chỉ chi tiết'
                        : null,
                    onChanged: (_) => setState(() => confirmed = false),
                  ),
                  TextFormField(
                    controller: instructions,
                    maxLength: 1000,
                    decoration: const InputDecoration(
                      labelText: 'Chỉ dẫn (tùy chọn)',
                    ),
                    onChanged: (_) => setState(() => confirmed = false),
                  ),
                  PlaceSearch(
                    controller: placeSearch,
                    onSelected: (candidate) {
                      setState(() {
                        latitude.text = candidate.latitude.toStringAsFixed(7);
                        longitude.text = candidate.longitude.toStringAsFixed(7);
                        detail.text = candidate.displayName.length > 500
                            ? candidate.displayName.substring(0, 500)
                            : candidate.displayName;
                        method = 'MapPin';
                        confirmed = false;
                      });
                    },
                  ),
                  LocationMap(
                    latitude: coordinate(latitude, 90),
                    longitude: coordinate(longitude, 180),
                    onPick: (lat, lon) {
                      setState(() {
                        latitude.text = lat.toStringAsFixed(7);
                        longitude.text = lon.toStringAsFixed(7);
                        method = 'MapPin';
                        confirmed = false;
                      });
                    },
                  ),
                  TextFormField(
                    controller: latitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Vĩ độ (tùy chọn khi lưu)',
                    ),
                    onChanged: (_) => setState(() {
                      method = 'ManualCoordinates';
                      confirmed = false;
                    }),
                  ),
                  TextFormField(
                    controller: longitude,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Kinh độ (tùy chọn khi lưu)',
                    ),
                    onChanged: (_) => setState(() {
                      method = 'ManualCoordinates';
                      confirmed = false;
                    }),
                  ),
                  TextButton(
                    onPressed:
                        coordinate(latitude, 90) == null ||
                            coordinate(longitude, 180) == null
                        ? null
                        : () {
                            if (form.currentState!.validate()) {
                              setState(() => confirmed = true);
                            }
                          },
                    child: Text(
                      confirmed
                          ? 'Đã xác nhận vị trí và địa chỉ'
                          : 'Xác nhận vị trí và địa chỉ',
                    ),
                  ),
                  const Text(
                    'Bạn có thể lưu địa chỉ chưa có tọa độ. Cần xác nhận vị trí trước khi dùng cho điểm đón hoặc giao nhận chính xác.',
                  ),
                  FilledButton(
                    onPressed: widget.controller.busy || loadingWards
                        ? null
                        : save,
                    child: const Text('Lưu địa chỉ'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
