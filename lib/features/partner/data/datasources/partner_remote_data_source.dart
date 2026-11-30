import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

typedef Json = Map<String, dynamic>;

class PartnerRemoteDataSource {
  PartnerRemoteDataSource(this._api);
  final ApiClient _api;

  static const _base = '/partner';

  Future<Json> profile() async => _map(await _api.get('$_base/profile'));

  Future<Json> updateLocation(double lat, double lng) async =>
      _map(await _api.patch('$_base/location', data: {'current_lat': lat, 'current_long': lng}));

  Future<Json> setAvailability(String status) async =>
      _map(await _api.patch('$_base/availability', data: {'status': status}));

  Future<List<Json>> services() async => _list(await _api.get('$_base/services'));

  Future<Json> addService(Json service) async => _map(await _api.post('$_base/services', data: {'service': service}));

  Future<Json> updateService(int id, Json changes) async =>
      _map(await _api.patch('$_base/services/$id', data: {'service': changes}));

  Future<void> removeService(int id) => _api.delete('$_base/services/$id');

  Future<List<Json>> offers({String? response}) async =>
      _list(await _api.get('$_base/booking_offers', query: {'response': response}));

  Future<Json> offer(int id) async => _map(await _api.get('$_base/booking_offers/$id'));

  Future<Json> offerAction(int id, String action) async => _map(await _api.post('$_base/booking_offers/$id/$action'));

  Json _map(dynamic data) => (data as Map).cast<String, dynamic>();
  List<Json> _list(dynamic data) => (data as List? ?? const []).map((e) => (e as Map).cast<String, dynamic>()).toList();
}

final partnerRemoteDataSourceProvider = Provider<PartnerRemoteDataSource>(
  (ref) => PartnerRemoteDataSource(ref.watch(apiClientProvider)),
);
