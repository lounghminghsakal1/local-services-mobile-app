import '../entities/service_category.dart';

abstract interface class CatalogRepository {
  Future<List<ServiceCategory>> categories();
}
