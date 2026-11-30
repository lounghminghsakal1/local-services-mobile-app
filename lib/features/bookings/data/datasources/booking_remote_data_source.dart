import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

typedef Json = Map<String, dynamic>;

class BookingRemoteDataSource {
  BookingRemoteDataSource(this._api);
  final ApiClient _api;

  static const _base = '/customer/bookings';

  Future<List<Json>> list() async => _list(await _api.get(_base));

  Future<Json> get(int id) async => _map(await _api.get('$_base/$id'));

  Future<Json> create(Json booking) async => _map(await _api.post(_base, data: {'booking': booking}));

  Future<Json> cancel(int id) async => _map(await _api.post('$_base/$id/cancel'));

  Future<Json> searchDecision(int id, Json body) async =>
      _map(await _api.post('$_base/$id/search_decision', data: body));

  Future<Json> preferredPartnerDecision(int id, Json body) async =>
      _map(await _api.post('$_base/$id/preferred_partner_decision', data: body));

  Future<List<Json>> previousPartners({int? serviceCategoryId}) async =>
      _list(await _api.get('/customer/previous_partners', query: {'service_category_id': serviceCategoryId}));

  Json _map(dynamic data) => (data as Map).cast<String, dynamic>();
  List<Json> _list(dynamic data) => (data as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
}

final bookingRemoteDataSourceProvider = Provider<BookingRemoteDataSource>(
  (ref) => BookingRemoteDataSource(ref.watch(apiClientProvider)),
);
