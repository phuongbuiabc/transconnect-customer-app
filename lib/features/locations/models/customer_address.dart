import '../../../core/network/json.dart';

class AdministrativeUnit {
  final String code, name, datasetId;
  AdministrativeUnit.fromJson(Object? value)
    : code = requiredString(decodeObject(value), 'code'),
      name = requiredString(decodeObject(value), 'name'),
      datasetId = requiredString(decodeObject(value), 'datasetId');
}

class CustomerAddress {
  final String id, datasetId, provinceCode, wardCode, addressDetail;
  final String? label, accessInstructions, confirmationMethod;
  final double? latitude, longitude;
  final int version;
  CustomerAddress.fromJson(Object? value)
    : id = requiredString(decodeObject(value), 'id'),
      datasetId = requiredString(decodeObject(value), 'datasetId'),
      provinceCode = requiredString(decodeObject(value), 'provinceCode'),
      wardCode = requiredString(decodeObject(value), 'wardCode'),
      addressDetail = requiredString(decodeObject(value), 'addressDetail'),
      label = decodeObject(value)['label'] as String?,
      accessInstructions = decodeObject(value)['accessInstructions'] as String?,
      confirmationMethod = decodeObject(value)['confirmationMethod'] as String?,
      latitude = (decodeObject(value)['latitude'] as num?)?.toDouble(),
      longitude = (decodeObject(value)['longitude'] as num?)?.toDouble(),
      version = decodeObject(value)['version'] as int;
}
