import '../entities/booking.dart';

abstract interface class BookingRepository {
  Future<List<Booking>> list();
  Future<Booking> get(int id);
  Future<Booking> create(BookingDraft draft);
  Future<Booking> cancel(int id);

  /// "No partner found": wait [waitMinutes] (10–120) more, or cancel.
  Future<Booking> waitForSearch(int id, int waitMinutes);
  Future<Booking> cancelSearch(int id);

  /// "Your partner is not available": choose another, or cancel.
  Future<Booking> chooseOtherPartner(int id);
  Future<Booking> cancelPreferred(int id);

  Future<List<PreviousPartner>> previousPartners({int? serviceCategoryId});
}
