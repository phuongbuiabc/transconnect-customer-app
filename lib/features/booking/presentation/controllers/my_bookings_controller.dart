import 'package:flutter/foundation.dart';
import '../../data/booking_repository.dart';
import '../../models/booking_models.dart';

/// Danh sách đặt chỗ của khách; xóa khi đổi tài khoản/đăng xuất.
class MyBookingsController extends ChangeNotifier {
  final BookingRepository repository;
  List<Booking>? items;
  String? error;
  bool loading = false, _disposed = false;
  int _revision = 0;
  late int _generation;
  MyBookingsController(this.repository) {
    _generation = repository.session.generation;
    repository.session.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (_generation == repository.session.generation) return;
    _generation = repository.session.generation;
    _revision++;
    items = null;
    error = null;
    loading = false;
    if (!_disposed) notifyListeners();
  }

  List<Booking> get upcoming =>
      (items ?? const []).where((b) => b.upcoming).toList()
        ..sort((a, b) => a.tripDepartureAt.compareTo(b.tripDepartureAt));

  List<Booking> get past =>
      (items ?? const []).where((b) => !b.upcoming).toList();

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final result = await repository.mine();
      if (_disposed || revision != _revision) return;
      items = result;
    } catch (failure) {
      if (!_disposed && revision == _revision) error = failure.toString();
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    repository.session.removeListener(_sessionChanged);
    super.dispose();
  }
}
