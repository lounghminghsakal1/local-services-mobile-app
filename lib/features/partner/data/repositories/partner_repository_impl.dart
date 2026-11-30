import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/partner_entities.dart';
import '../../domain/repositories/partner_repository.dart';
import '../datasources/partner_remote_data_source.dart';
import '../models/partner_models.dart';

class PartnerRepositoryImpl implements PartnerRepository {
  PartnerRepositoryImpl(this._remote);
  final PartnerRemoteDataSource _remote;

  double _six(double v) => double.parse(v.toStringAsFixed(6));

  @override
  Future<PartnerProfile> profile() async => PartnerModels.profile(await _remote.profile());

  @override
  Future<PartnerProfile> updateLocation(double lat, double lng) async =>
      PartnerModels.profile(await _remote.updateLocation(_six(lat), _six(lng)));

  @override
  Future<PartnerProfile> setOnline(bool online) async =>
      PartnerModels.profile(await _remote.setAvailability(online ? 'active' : 'inactive'));

  @override
  Future<List<PartnerService>> services() async => (await _remote.services()).map(PartnerModels.service).toList();

  @override
  Future<PartnerService> addService({required int serviceCategoryId, String? experience}) async =>
      PartnerModels.service(
        await _remote.addService({
          'service_category_id': serviceCategoryId,
          if (experience != null && experience.trim().isNotEmpty) 'experience': experience.trim(),
          'is_active': true,
        }),
      );

  @override
  Future<PartnerService> updateService(int id, {String? experience, bool? isActive}) async => PartnerModels.service(
    await _remote.updateService(id, {'experience': ?experience?.trim(), 'is_active': ?isActive}),
  );

  @override
  Future<void> removeService(int id) => _remote.removeService(id);

  @override
  Future<List<BookingOffer>> offers({OfferResponse? response}) async =>
      (await _remote.offers(response: response?.wire)).map(PartnerModels.offer).toList();

  @override
  Future<BookingOffer> offer(int id) async => PartnerModels.offer(await _remote.offer(id));

  @override
  Future<BookingOffer> accept(int id) async => PartnerModels.offer(await _remote.offerAction(id, 'accept'));

  @override
  Future<BookingOffer> reject(int id) async => PartnerModels.offer(await _remote.offerAction(id, 'reject'));

  @override
  Future<void> startJob(int id) => _remote.offerAction(id, 'in_progress');

  @override
  Future<void> completeJob(int id) => _remote.offerAction(id, 'complete');
}

final partnerRepositoryProvider = Provider<PartnerRepository>(
  (ref) => PartnerRepositoryImpl(ref.watch(partnerRemoteDataSourceProvider)),
);
