import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

class AddressRemoteDataSource {
  AddressRemoteDataSource(this._api);
  final ApiClient _api;

  static const _base = '/customer/addresses';

  Future<List<Map<String, dynamic>>> list() async {
    final data = await _api.get(_base);
    return (data as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> address) async {
    final data = await _api.post(_base, data: {'address': address});
    return (data as Map).cast<String, dynamic>();
  }

  Future<Map<String, dynamic>> update(int id, Map<String, dynamic> changes) async {
    final data = await _api.patch('$_base/$id', data: {'address': changes});
    return (data as Map).cast<String, dynamic>();
  }

  Future<void> delete(int id) => _api.delete('$_base/$id');
}

final addressRemoteDataSourceProvider = Provider<AddressRemoteDataSource>(
  (ref) => AddressRemoteDataSource(ref.watch(apiClientProvider)),
);
