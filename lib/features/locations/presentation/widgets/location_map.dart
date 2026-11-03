import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationMap extends StatefulWidget {
  final double? latitude, longitude;
  final void Function(double latitude, double longitude) onPick;
  const LocationMap({
    super.key,
    this.latitude,
    this.longitude,
    required this.onPick,
  });
  @override
  State<LocationMap> createState() => _LocationMapState();
}

class _LocationMapState extends State<LocationMap> {
  final controller = MapController();
  final mapArea = GlobalKey();
  bool failed = false, ready = false;
  @override
  void didUpdateWidget(covariant LocationMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (ready &&
        widget.latitude != null &&
        widget.longitude != null &&
        (oldWidget.latitude != widget.latitude ||
            oldWidget.longitude != widget.longitude)) {
      controller.move(
        LatLng(widget.latitude!, widget.longitude!),
        oldWidget.latitude == null ? 14 : controller.camera.zoom,
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final point = widget.latitude != null && widget.longitude != null
        ? LatLng(widget.latitude!, widget.longitude!)
        : null;
    return Column(
      children: [
        SizedBox(
          key: mapArea,
          height: 280,
          child: FlutterMap(
            mapController: controller,
            options: MapOptions(
              initialCenter: point ?? const LatLng(16.1, 107.8),
              initialZoom: point == null ? 5 : 14,
              maxZoom: 19,
              onMapReady: () {
                ready = true;
              },
              onTap: (_, position) =>
                  widget.onPick(position.latitude, position.longitude),
            ),
            children: [
              TileLayer(
                urlTemplate: const String.fromEnvironment(
                  'MAP_TILE_URL',
                  defaultValue:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                ),
                userAgentPackageName:
                    'com.transconnect.transconnect_customer_app',
                maxZoom: 19,
                errorTileCallback: (_, _, _) {
                  if (!failed && mounted) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) setState(() => failed = true);
                    });
                  }
                },
              ),
              if (point != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 40,
                      height: 40,
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        onPanUpdate: (event) {
                          final box =
                              mapArea.currentContext?.findRenderObject()
                                  as RenderBox?;
                          if (box == null) return;
                          final position = controller.camera
                              .screenOffsetToLatLng(
                                box.globalToLocal(event.globalPosition),
                              );
                          widget.onPick(position.latitude, position.longitude);
                        },
                        child: const Icon(
                          Icons.location_pin,
                          size: 40,
                          color: Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
              Align(
                alignment: Alignment.bottomRight,
                child: ColoredBox(
                  color: Colors.white,
                  child: InkWell(
                    onTap: () async {
                      final uri = Uri.parse(
                        const String.fromEnvironment(
                          'MAP_ATTRIBUTION_URL',
                          defaultValue:
                              'https://www.openstreetmap.org/copyright',
                        ),
                      );
                      try {
                        await launchUrl(uri);
                      } catch (_) {
                        /* Attribution remains visible when a browser is unavailable. */
                      }
                    },
                    child: const Padding(
                      padding: EdgeInsets.all(4),
                      child: Text(
                        String.fromEnvironment(
                          'MAP_ATTRIBUTION',
                          defaultValue: '© OpenStreetMap contributors',
                        ),
                        style: TextStyle(fontSize: 11, color: Colors.black),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () {
            final center = controller.camera.center;
            widget.onPick(center.latitude, center.longitude);
          },
          child: const Text('Chọn tâm bản đồ làm vị trí'),
        ),
        if (failed)
          const Text(
            'Không tải được bản đồ. Bạn vẫn có thể nhập và xác nhận tọa độ thủ công.',
          ),
        const Text(
          'Chạm bản đồ để đặt ghim hoặc kéo bản đồ rồi chọn tâm. Sau đó xác nhận địa chỉ và vị trí.',
        ),
      ],
    );
  }
}
