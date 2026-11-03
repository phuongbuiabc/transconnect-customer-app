import 'package:flutter/foundation.dart';
import '../../data/locations_repository.dart';
import '../../models/place_candidate.dart';

class PlaceSearchController extends ChangeNotifier {
  final LocationsRepository repository;
  List<PlaceCandidate> items = [];
  bool loading = false, searched = false, _disposed = false;
  String? error;
  int _revision = 0;
  late final int _generation;
  PlaceSearchController(this.repository) {
    _generation = repository.session.generation;
    repository.session.addListener(_sessionChanged);
  }
  void _sessionChanged() {
    if (_generation != repository.session.generation) clear();
  }

  void clear() {
    _revision++;
    items = [];
    error = null;
    loading = false;
    searched = false;
    if (!_disposed) notifyListeners();
  }

  Future<void> search(String query) async {
    if (_generation != repository.session.generation) return;
    query = query.trim();
    clear();
    if (query.length < 3 || query.length > 200) {
      error = 'Nhập từ 3 đến 200 ký tự.';
      notifyListeners();
      return;
    }
    final revision = ++_revision;
    loading = true;
    notifyListeners();
    try {
      final result = await repository.searchPlaces(query);
      if (_disposed || revision != _revision) return;
      items = result;
      searched = true;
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
