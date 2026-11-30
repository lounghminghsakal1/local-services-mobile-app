import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/booking.dart';
import '../../domain/repositories/booking_repository.dart';
import '../datasources/booking_remote_data_source.dart';
import '../models/booking_model.dart';

class BookingRepositoryImpl implements BookingRepository {
  BookingRepositoryImpl(this._remote);
  final BookingRemoteDataSource _remote;

  @override
  Future<List<Booking>> list() async => (await _remote.list()).map(BookingModel.fromJson).toList();

  @override
  Future<Booking> get(int id) async => BookingModel.fromJson(await _remote.get(id));

  @override
  Future<Booking> create(BookingDraft draft) async =>
      BookingModel.fromJson(await _remote.create(BookingModel.draftToJson(draft)));

  @override
  Future<Booking> cancel(int id) async => BookingModel.fromJson(await _remote.cancel(id));

  @override
  Future<Booking> waitForSearch(int id, int waitMinutes) async =>
      BookingModel.fromJson(await _remote.searchDecision(id, {'decision': 'wait', 'wait_minutes': waitMinutes}));

  @override
  Future<Booking> cancelSearch(int id) async =>
      BookingModel.fromJson(await _remote.searchDecision(id, {'decision': 'cancel'}));

  @override
  Future<Booking> chooseOtherPartner(int id) async =>
      BookingModel.fromJson(await _remote.preferredPartnerDecision(id, {'decision': 'other_partner'}));

  @override
  Future<Booking> cancelPreferred(int id) async =>
      BookingModel.fromJson(await _remote.preferredPartnerDecision(id, {'decision': 'cancel'}));

  @override
  Future<List<PreviousPartner>> previousPartners({int? serviceCategoryId}) async =>
      (await _remote.previousPartners(serviceCategoryId: serviceCategoryId)).map(BookingModel.partnerFromJson).toList();
}

final bookingRepositoryProvider = Provider<BookingRepository>(
  (ref) => BookingRepositoryImpl(ref.watch(bookingRemoteDataSourceProvider)),
);
