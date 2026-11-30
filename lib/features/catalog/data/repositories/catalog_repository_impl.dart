import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/service_category.dart';
import '../../domain/repositories/catalog_repository.dart';

class CatalogRemoteDataSource {
  CatalogRemoteDataSource(this._api);
  final ApiClient _api;

  /// Public endpoint, no token needed.
  Future<List<Map<String, dynamic>>> categories() async {
    final data = await _api.get('/service_categories');
    return (data as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
  }
}

class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl(this._remote);
  final CatalogRemoteDataSource _remote;

  @override
  Future<List<ServiceCategory>> categories() async => (await _remote.categories())
      .map(
        (j) => ServiceCategory(
          id: parseInt(j['id']),
          name: (j['name'] ?? '').toString(),
          description: (j['description'] ?? '').toString(),
          minPrice: parseDouble(j['min_price']),
        ),
      )
      .toList();
}

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepositoryImpl(CatalogRemoteDataSource(ref.watch(apiClientProvider))),
);
