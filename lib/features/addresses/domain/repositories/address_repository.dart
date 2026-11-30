import '../entities/address.dart';

abstract interface class AddressRepository {
  /// Default address first. Can be empty.
  Future<List<Address>> list();
  Future<Address> create(AddressInput input);
  Future<Address> update(int id, AddressInput input);
  Future<Address> setDefault(int id);
  Future<void> delete(int id);
}
