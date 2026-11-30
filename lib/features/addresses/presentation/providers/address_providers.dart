import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repositories/address_repository_impl.dart';
import '../../domain/entities/address.dart';

/// The customer's address book. Every change re-fetches the list because
/// setting a default or deleting can change other rows too.
class AddressesController extends AsyncNotifier<List<Address>> {
  @override
  Future<List<Address>> build() => ref.read(addressRepositoryProvider).list();

  Future<void> refresh() async {
    state = await AsyncValue.guard(() => ref.read(addressRepositoryProvider).list());
  }

  Future<Address> add(AddressInput input) async {
    final created = await ref.read(addressRepositoryProvider).create(input);
    await _reload();
    return created;
  }

  Future<Address> edit(int id, AddressInput input) async {
    final updated = await ref.read(addressRepositoryProvider).update(id, input);
    await _reload();
    return updated;
  }

  Future<void> makeDefault(int id) async {
    await ref.read(addressRepositoryProvider).setDefault(id);
    await _reload();
  }

  Future<void> remove(int id) async {
    await ref.read(addressRepositoryProvider).delete(id);
    await _reload();
  }

  Future<void> _reload() async {
    final list = await ref.read(addressRepositoryProvider).list();
    if (ref.mounted) state = AsyncData(list);
  }
}

final addressesProvider = AsyncNotifierProvider<AddressesController, List<Address>>(AddressesController.new);
