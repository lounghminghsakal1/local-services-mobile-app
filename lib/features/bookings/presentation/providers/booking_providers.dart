import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failure.dart';
import '../../data/repositories/booking_repository_impl.dart';
import '../../domain/entities/booking.dart';
import '../../domain/repositories/booking_repository.dart';

/// All bookings, newest scheduled first (the API gives no order guarantee).
class BookingsController extends AsyncNotifier<List<Booking>> {
  @override
  Future<List<Booking>> build() => _fetch();

  Future<List<Booking>> _fetch() async {
    final list = await ref.read(bookingRepositoryProvider).list();
    list.sort((a, b) {
      final byTime = b.scheduledAt.compareTo(a.scheduledAt);
      return byTime != 0 ? byTime : b.id.compareTo(a.id);
    });
    return list;
  }

  /// Pull-to-refresh: keeps showing the old list while loading.
  Future<void> refresh() async {
    final result = await AsyncValue.guard(_fetch);
    if (!ref.mounted) return;
    // Keep the previous list if a refresh fails; the screen shows a snackbar.
    if (result.hasError && state.hasValue) throw Failure.from(result.error!);
    state = result;
  }

  /// Put a fresh copy of one booking into the list without a full reload.
  void upsert(Booking booking) {
    final current = state.value;
    if (current == null) return;
    final i = current.indexWhere((b) => b.id == booking.id);
    final next = [...current];
    if (i == -1) {
      next.insert(0, booking);
    } else {
      next[i] = booking;
    }
    state = AsyncData(next);
  }
}

final bookingsProvider = AsyncNotifierProvider<BookingsController, List<Booking>>(BookingsController.new);

/// One booking, polled every [pollInterval] while its status is not final.
/// Polling stops when the screen closes (auto-dispose) or the status is final.
class BookingDetailController extends AsyncNotifier<Booking> {
  BookingDetailController(this.id);
  final int id;

  static const pollInterval = Duration(seconds: 7);
  Timer? _timer;

  @override
  Future<Booking> build() async {
    ref.onDispose(() => _timer?.cancel());
    final booking = await ref.read(bookingRepositoryProvider).get(id);
    _schedule(booking);
    return booking;
  }

  void _schedule(Booking b) {
    _timer?.cancel();
    if (b.status.isFinal) return;
    _timer = Timer(pollInterval, _poll);
  }

  Future<void> _poll() async {
    try {
      final b = await ref.read(bookingRepositoryProvider).get(id);
      if (!ref.mounted) return;
      _apply(b);
    } catch (e) {
      if (!ref.mounted) return;
      // Keep showing the last known state; try again on the next tick.
      final last = state.value;
      if (last != null) _schedule(last);
    }
  }

  /// Manual refresh (pull-to-refresh, countdown expiry, after a failed action).
  Future<void> refresh() async {
    try {
      final b = await ref.read(bookingRepositoryProvider).get(id);
      if (ref.mounted) _apply(b);
    } catch (e) {
      if (ref.mounted && !state.hasValue) state = AsyncError(e, StackTrace.current);
      rethrow;
    }
  }

  void _apply(Booking b) {
    state = AsyncData(b);
    ref.read(bookingsProvider.notifier).upsert(b);
    _schedule(b);
  }

  Future<void> cancel() => _act((r) => r.cancel(id));
  Future<void> waitForSearch(int minutes) => _act((r) => r.waitForSearch(id, minutes));
  Future<void> cancelSearch() => _act((r) => r.cancelSearch(id));
  Future<void> chooseOtherPartner() => _act((r) => r.chooseOtherPartner(id));
  Future<void> cancelPreferred() => _act((r) => r.cancelPreferred(id));

  /// Runs an action. On a 422 (wrong state, time over) re-fetches so the screen
  /// shows the booking's real status, then rethrows for the UI to show.
  Future<void> _act(Future<Booking> Function(BookingRepository repo) action) async {
    try {
      final b = await action(ref.read(bookingRepositoryProvider));
      if (ref.mounted) _apply(b);
    } catch (e) {
      final f = Failure.from(e);
      if (f.kind == FailureKind.validation || f.isNotFound) {
        try {
          await refresh();
        } catch (_) {}
      }
      throw f;
    }
  }
}

final bookingDetailProvider = AsyncNotifierProvider.autoDispose.family<BookingDetailController, Booking, int>(
  BookingDetailController.new,
);

/// Partners who completed a booking for this customer, optionally for one service.
final previousPartnersProvider = FutureProvider.autoDispose.family<List<PreviousPartner>, int?>(
  (ref, serviceCategoryId) =>
      ref.watch(bookingRepositoryProvider).previousPartners(serviceCategoryId: serviceCategoryId),
);
