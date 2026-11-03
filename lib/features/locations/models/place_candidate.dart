import '../../../core/network/json.dart';

class PlaceCandidate {
  final String name, displayName;
  final double latitude, longitude;
  PlaceCandidate.fromJson(Object? value)
    : name = requiredString(decodeObject(value), 'name'),
      displayName = requiredString(decodeObject(value), 'displayName'),
      latitude = (decodeObject(value)['latitude'] as num).toDouble(),
      longitude = (decodeObject(value)['longitude'] as num).toDouble();
}
