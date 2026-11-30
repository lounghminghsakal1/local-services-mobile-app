import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/utils/location_service.dart';
import '../../data/repositories/partner_repository_impl.dart';
import '../../domain/entities/partner_entities.dart';
import '../../domain/repositories/partner_repository.dart';

/// The partner's profile: online switch, working flag, last location, services.
class PartnerProfileController extends AsyncNotifier<PartnerProfile> {
  @override
  Future<PartnerProfile> build() => ref.read(partnerRepositoryProvider).profile();

  Future<void> refresh() async {
    final result = await AsyncValue.guard(() => ref.read(partnerRepositoryProvider).profile());
    if (!ref.mounted) return;
    if (result.hasError && state.hasValue) return; // keep showing the last profile
    state = result;
  }

  Future<void> setOnline(bool online) async {
    final p = await ref.read(partnerRepositoryProvider).setOnline(online);
    if (ref.mounted) state = AsyncData(p);
  }

  /// Sends the device location. Throws [LocationException] when it can't be read.
  Future<void> syncDeviceLocation() async {
    final pos = await LocationService.current();
    await updateLocation(pos.latitude, pos.longitude);
  }

  Future<void> updateLocation(double lat, double lng) async {
    final p = await ref.read(partnerRepositoryProvider).updateLocation(lat, lng);
    if (ref.mounted) state = AsyncData(p);
  }
}

final partnerProfileProvider = AsyncNotifierProvider<PartnerProfileController, PartnerProfile>(
  PartnerProfileController.new,
);

/// "My services". Each change re-reads the list and the profile.
class PartnerServicesController extends AsyncNotifier<List<PartnerService>> {
  PartnerRepository get _repo => ref.read(partnerRepositoryProvider);

  @override
  Future<List<PartnerService>> build() => _repo.services();

  Future<void> add(int serviceCategoryId, {String? experience}) async {
    await _repo.addService(serviceCategoryId: serviceCategoryId, experience: experience);
    await _reload();
  }

  Future<void> edit(int id, {String? experience, bool? isActive}) async {
    await _repo.updateService(id, experience: experience, isActive: isActive);
    await _reload();
  }

  Future<void> remove(int id) async {
    await _repo.removeService(id);
    await _reload();
  }

  Future<void> _reload() async {
    final list = await _repo.services();
    if (!ref.mounted) return;
    state = AsyncData(list);
    ref.read(partnerProfileProvider.notifier).refresh().ignore();
  }
}

final partnerServicesProvider = AsyncNotifierProvider<PartnerServicesController, List<PartnerService>>(
  PartnerServicesController.new,
);

/// New offers, polled every [interval] while anything watches it (there is no push channel).
class PendingOffersController extends AsyncNotifier<List<BookingOffer>> {
  static const interval = Duration(seconds: 12);
  Timer? _timer;

  @override
  Future<List<BookingOffer>> build() async {
    ref.onDispose(() => _timer?.cancel());
    final list = await _fetch();
    _schedule();
    return list;
  }

  Future<List<BookingOffer>> _fetch() async {
    final list = await ref.read(partnerRepositoryProvider).offers(response: OfferResponse.pending);
    // Hide offers whose time ran out; the server expires them a moment later.
    return list.where((o) => !o.isExpiredByTime).toList();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(interval, _poll);
  }

  Future<void> _poll() async {
    try {
      final list = await _fetch();
      if (ref.mounted) state = AsyncData(list);
    } catch (_) {
      // Keep the last list; try again next tick.
    }
    if (ref.mounted) _schedule();
  }

  Future<void> refresh() async {
    final list = await _fetch();
    if (ref.mounted) {
      state = AsyncData(list);
      _schedule();
    }
  }
}

final pendingOffersProvider = AsyncNotifierProvider.autoDispose<PendingOffersController, List<BookingOffer>>(
  PendingOffersController.new,
);

/// All offers (for "My jobs" and "History"); refreshed on open and pull-to-refresh.
final allOffersProvider = FutureProvider.autoDispose<List<BookingOffer>>(
  (ref) => ref.watch(partnerRepositoryProvider).offers(),
);

/// One offer, re-read every few seconds while something can still change.
class OfferDetailController extends AsyncNotifier<BookingOffer> {
  OfferDetailController(this.id);
  final int id;

  static const pollInterval = Duration(seconds: 10);
  Timer? _timer;

  PartnerRepository get _repo => ref.read(partnerRepositoryProvider);

  @override
  Future<BookingOffer> build() async {
    ref.onDispose(() => _timer?.cancel());
    final o = await _repo.offer(id);
    _schedule(o);
    return o;
  }

  void _schedule(BookingOffer o) {
    _timer?.cancel();
    final live = o.response == OfferResponse.pending || o.isActiveJob;
    if (live) _timer = Timer(pollInterval, () => refresh().catchError((_) {}));
  }

  Future<void> refresh() async {
    try {
      final o = await _repo.offer(id);
      if (!ref.mounted) return;
      state = AsyncData(o);
      _schedule(o);
    } catch (e) {
      if (ref.mounted && !state.hasValue) state = AsyncError(e, StackTrace.current);
      final last = state.value;
      if (ref.mounted && last != null) _schedule(last);
      rethrow;
    }
  }

  Future<void> accept() => _act(() => _repo.accept(id));
  Future<void> reject() => _act(() => _repo.reject(id));
  Future<void> start() => _act(() async {
    await _repo.startJob(id);
    return _repo.offer(id);
  });
  Future<void> complete() => _act(() async {
    await _repo.completeJob(id);
    return _repo.offer(id);
  });

  /// After any 422 the offer's real state is re-read ("Already taken", "Expired"...).
  Future<void> _act(Future<BookingOffer> Function() action) async {
    try {
      final o = await action();
      if (!ref.mounted) return;
      state = AsyncData(o);
      _schedule(o);
    } catch (e) {
      final f = Failure.from(e);
      if (f.kind == FailureKind.validation || f.isNotFound || f.kind == FailureKind.forbidden) {
        try {
          await refresh();
        } catch (_) {}
      }
      throw f;
    } finally {
      if (ref.mounted) {
        ref.invalidate(pendingOffersProvider);
        ref.invalidate(allOffersProvider);
        ref.read(partnerProfileProvider.notifier).refresh().ignore();
      }
    }
  }
}

final offerDetailProvider = AsyncNotifierProvider.autoDispose.family<OfferDetailController, BookingOffer, int>(
  OfferDetailController.new,
);
