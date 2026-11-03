import 'package:flutter/foundation.dart';
import '../../../../core/network/json.dart';
import '../../data/locations_repository.dart';
import '../../models/customer_address.dart';

class LocationsController extends ChangeNotifier {
  final LocationsRepository repository;
  List<CustomerAddress> addresses = [];
  List<AdministrativeUnit> provinces = [];
  String? error;
  bool loading = false, busy = false, _disposed = false;
  int _revision = 0;
  late int _sessionGeneration = repository.session.generation;
  LocationsController(this.repository) {
    repository.session.addListener(_sessionChanged);
  }
  void _sessionChanged() {
    if (_sessionGeneration == repository.session.generation) return;
    _sessionGeneration = repository.session.generation;
    _revision++;
    addresses = [];
    provinces = [];
    error = null;
    loading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final revision = ++_revision;
    loading = true;
    error = null;
    _notify();
    try {
      final units = await repository.provinces();
      final items = await repository.addresses();
      if (_disposed || revision != _revision) return;
      provinces = units;
      addresses = items;
    } catch (e) {
      if (!_disposed && revision == _revision) error = e.toString();
    } finally {
      if (!_disposed && revision == _revision) {
        loading = false;
        _notify();
      }
    }
  }

  Future<List<AdministrativeUnit>> wards(String province) =>
      repository.wards(province);
  Future<bool> save(Json body, String? id) =>
      _mutate(() => repository.save(body, id));
  Future<bool> archive(CustomerAddress item) =>
      _mutate(() => repository.archive(item));
  Future<bool> _mutate(Future<Object?> Function() action) async {
    if (busy) return false;
    final revision = _revision;
    busy = true;
    error = null;
    _notify();
    try {
      await action();
      if (_disposed || revision != _revision) return false;
      await load();
      return true;
    } catch (e) {
      if (!_disposed && revision == _revision) error = e.toString();
      return false;
    } finally {
      if (!_disposed) {
        busy = false;
        _notify();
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
