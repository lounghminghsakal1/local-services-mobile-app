import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/common.dart';
import '../../domain/entities/booking.dart';
import '../providers/booking_providers.dart';
import '../widgets/booking_card.dart';

class BookingsScreen extends ConsumerStatefulWidget {
  const BookingsScreen({super.key});

  @override
  ConsumerState<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends ConsumerState<BookingsScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Refresh whenever the tab is opened (the list is cheap).
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh(silent: true));
  }

  Future<void> _refresh({bool silent = false}) async {
    try {
      await ref.read(bookingsProvider.notifier).refresh();
    } catch (e) {
      if (!silent && mounted) showSnack(context, Failure.from(e).message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookings = ref.watch(bookingsProvider);
    final list = bookings.value ?? const <Booking>[];
    final active = list.where((b) => !b.status.isFinal).toList()
      ..sort((a, b) {
        final action = (b.status.needsCustomerAction ? 1 : 0) - (a.status.needsCustomerAction ? 1 : 0);
        return action != 0 ? action : a.scheduledAt.compareTo(b.scheduledAt);
      });
    final past = list.where((b) => b.status.isFinal).toList();
    final shown = _tab == 0 ? active : past;

    return Scaffold(
      appBar: TopBar(
        title: 'My bookings',
        showBack: false,
        trailing: SquareIconButton(
          icon: Icons.add_rounded,
          tooltip: 'New booking',
          onTap: () => context.push(Routes.newBooking),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: SegmentedTabs(
              labels: [active.isEmpty ? 'Active' : 'Active · ${active.length}', 'Past'],
              index: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
          ),
          Expanded(
            child: bookings.when(
              skipLoadingOnRefresh: true,
              loading: () => const LoadingView.cards(),
              error: (e, _) => ErrorView(error: e, onRetry: () => ref.invalidate(bookingsProvider)),
              data: (_) => RefreshIndicator(
                onRefresh: _refresh,
                child: shown.isEmpty
                    ? ListView(
                        children: [
                          const SizedBox(height: 40),
                          EmptyState(
                            icon: _tab == 0 ? Icons.event_note_outlined : Icons.history_rounded,
                            title: _tab == 0 ? 'No active bookings' : 'Nothing here yet',
                            message: _tab == 0
                                ? 'Book a cook, maid, electrician, plumber or painter in a few taps.'
                                : 'Completed and cancelled bookings show up here.',
                            action: _tab == 0
                                ? SizedBox(
                                    width: 200,
                                    child: PrimaryButton(
                                      label: 'Book a service',
                                      height: 48,
                                      onPressed: () => context.push(Routes.newBooking),
                                    ),
                                  )
                                : null,
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                        itemCount: shown.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, i) =>
                            BookingCard(booking: shown[i], onTap: () => context.push(Routes.booking(shown[i].id))),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
