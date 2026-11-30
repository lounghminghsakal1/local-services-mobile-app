import '../entities/partner_entities.dart';

abstract interface class PartnerRepository {
  Future<PartnerProfile> profile();
  Future<PartnerProfile> updateLocation(double lat, double lng);
  Future<PartnerProfile> setOnline(bool online);

  Future<List<PartnerService>> services();
  Future<PartnerService> addService({required int serviceCategoryId, String? experience});
  Future<PartnerService> updateService(int id, {String? experience, bool? isActive});
  Future<void> removeService(int id);

  /// Newest first. [response] null = all.
  Future<List<BookingOffer>> offers({OfferResponse? response});
  Future<BookingOffer> offer(int id);
  Future<BookingOffer> accept(int id);
  Future<BookingOffer> reject(int id);

  /// These return a Booking on the server; we re-read the offer instead.
  Future<void> startJob(int id);
  Future<void> completeJob(int id);
}
