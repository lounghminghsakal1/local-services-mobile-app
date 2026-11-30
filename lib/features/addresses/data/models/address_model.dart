import '../../../../core/utils/formatters.dart';
import '../../domain/entities/address.dart';

abstract final class AddressModel {
  static Address fromJson(Map<String, dynamic> j) => Address(
    id: parseInt(j['id']),
    addressLine: (j['address_line'] ?? '').toString(),
    doorNo: (j['door_no'] ?? '').toString(),
    street: (j['street'] ?? '').toString(),
    city: (j['city'] ?? '').toString(),
    state: (j['state'] ?? '').toString(),
    country: (j['country'] ?? 'India').toString(),
    latitude: parseDouble(j['latitude']) ?? 0,
    longitude: parseDouble(j['longitude']) ?? 0,
    isDefault: j['is_default'] == true,
  );

  static Map<String, dynamic> toJson(AddressInput i) => {
    'address_line': i.addressLine.trim(),
    'door_no': i.doorNo.trim(),
    'street': i.street.trim(),
    'city': i.city.trim(),
    'state': i.state.trim(),
    'country': i.country.trim().isEmpty ? 'India' : i.country.trim(),
    // Six decimals is ~10 cm, plenty for a doorstep.
    'latitude': double.parse(i.latitude.toStringAsFixed(6)),
    'longitude': double.parse(i.longitude.toStringAsFixed(6)),
    'is_default': ?i.isDefault,
  };
}
