import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/address.dart';
import '../../domain/repositories/address_repository.dart';
import '../datasources/address_remote_data_source.dart';
import '../models/address_model.dart';

class AddressRepositoryImpl implements AddressRepository {
  AddressRepositoryImpl(this._remote);
  final AddressRemoteDataSource _remote;

  @override
  Future<List<Address>> list() async {
    final list = (await _remote.list()).map(AddressModel.fromJson).toList();
    // The server already puts the default first; keep that guarantee locally too.
    list.sort((a, b) => (b.isDefault ? 1 : 0) - (a.isDefault ? 1 : 0));
    return list;
  }

  @override
  Future<Address> create(AddressInput input) async =>
      AddressModel.fromJson(await _remote.create(AddressModel.toJson(input)));

  @override
  Future<Address> update(int id, AddressInput input) async {
    final json = AddressModel.toJson(input);
    // Sending is_default:false for the current default is rejected; only send `true`.
    if (input.isDefault != true) json.remove('is_default');
    return AddressModel.fromJson(await _remote.update(id, json));
  }

  @override
  Future<Address> setDefault(int id) async => AddressModel.fromJson(await _remote.update(id, {'is_default': true}));

  @override
  Future<void> delete(int id) => _remote.delete(id);
}

final addressRepositoryProvider = Provider<AddressRepository>(
  (ref) => AddressRepositoryImpl(ref.watch(addressRemoteDataSourceProvider)),
);
