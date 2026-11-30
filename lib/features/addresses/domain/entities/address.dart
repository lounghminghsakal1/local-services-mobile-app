class Address {
  const Address({
    required this.id,
    required this.addressLine,
    required this.doorNo,
    required this.street,
    required this.city,
    required this.state,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.isDefault,
  });

  final int id;
  final String addressLine;
  final String doorNo;
  final String street;
  final String city;
  final String state;
  final String country;
  final double latitude;
  final double longitude;
  final bool isDefault;

  /// "100, Banjara Hills Main Road"
  String get firstLine => [doorNo, street].where((s) => s.trim().isNotEmpty).join(', ');

  /// "Hyderabad, Telangana"
  String get secondLine => [city, state].where((s) => s.trim().isNotEmpty).join(', ');
}

/// Fields sent when creating or editing an address.
class AddressInput {
  const AddressInput({
    required this.addressLine,
    required this.doorNo,
    required this.street,
    required this.city,
    required this.state,
    required this.country,
    required this.latitude,
    required this.longitude,
    this.isDefault,
  });

  final String addressLine;
  final String doorNo;
  final String street;
  final String city;
  final String state;
  final String country;
  final double latitude;
  final double longitude;
  final bool? isDefault;
}
